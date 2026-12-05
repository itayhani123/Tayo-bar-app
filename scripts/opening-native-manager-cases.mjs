import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {randomUUID} from 'node:crypto';
import {previewAttendance,previewWhatsAppAttendance} from '../src/features/ai-assistant/attendance-service.ts';
import {attendanceSummary} from '../src/lib/whatsapp/attendance-messages.ts';

const read=file=>readFileSync(file,'utf8');
const quote=value=>"'"+value.replaceAll("'","''")+"'";
const pay=/₪|55\.00|openingRate|opening_rate|שכר|תעריף|עלות/u;
const signal=new AbortController().signal;

export async function run(c){
 const {ok,query,scalar,owner,employee,event,results,wait}=c;
 const note=caseName=>results.push({case:caseName,status:'PASS'});
 const manager=randomUUID(), ownerPhone='972500000001', managerPhone='972500000002';
 await ok(`insert into auth.users(id) values('${manager}');insert into profiles values('${manager}','manager');
 select configure_whatsapp_attendance_sender('${owner}','${managerPhone}','${manager}',true,false);`);
 const rpc=(name,args={})=>{
  const pairs=Object.entries(args).map(([key,value])=>{
   const literal=Array.isArray(value)&&key==='p_employees'
    ? `array[${value.map(quote).join(',')}]::uuid[]`
    : typeof value==='object'&&value!==null?quote(JSON.stringify(value))+'::jsonb'
    : typeof value==='string'?quote(value):String(value);
   return key+'=>'+literal;
  });
  return scalar(`select public.${name}(${pairs.join(',')})`);
 };
 const db={rpc(name,args){return{abortSignal:async()=>{
  try{return{data:await rpc(name,args),error:null};}
  catch{return{data:null,error:{code:'TEST'}};}
 }}}};
 const extracted=opening=>({venue:'synthetic',day:12,month:11,year:2026,weekday:null,entries:[
  {name:'synthetic',direction:'in',time:'16:00',note:null,opening},
  {name:'synthetic',direction:'out',time:'02:00',note:null,opening}
 ]});
 async function report(role,opening=true,legacy=false){
  const actor=role==='owner'?owner:manager, phone=role==='owner'?ownerPhone:managerPhone;
  await rpc('receive_whatsapp_attendance',{p_message_id:randomUUID(),p_phone:phone,p_phone_id:'native',p_text:opening?'synthetic פתיחה 16:00-02:00':'synthetic 16:00-02:00',p_at:new Date().toISOString()});
  const job=await rpc('claim_whatsapp_attendance',{p_receipt:false});
  const input=extracted(opening);
  const preview=legacy
   ? await previewAttendance(db,actor,role,input,undefined,true,signal,true)
   : await previewWhatsAppAttendance(db,actor,role,input,undefined,signal,undefined,job.id);
  if(legacy&&preview.proposalId)await rpc('bind_whatsapp_attendance_proposal',{p_actor:actor,p_inbox:job.id,p_proposal:preview.proposalId});
  const workerPreview={...preview,confirmationPolicy:'buttons_attendance_v2'};
  for(const row of workerPreview.rows)if(legacy&&row.operation==='create')row.needs_auto_assignment=true;
  assert.equal(await rpc('complete_whatsapp_attendance_analysis',{p_inbox:job.id,p_lease:job.lease_token,p_extracted:input,p_preview:workerPreview,p_parts:attendanceSummary(preview)}),true);
  const token=await scalar(`select confirmation_token from whatsapp_attendance_inbox where id='${job.id}'`);
  return {id:job.id,token,phone,preview};
 }
 const click=(q,decision='confirm')=>rpc('receive_whatsapp_attendance_button',{p_message_id:randomUUID(),p_phone:q.phone,p_phone_id:'native',p_inbox:q.id,p_token:q.token,p_decision:decision,p_at:new Date().toISOString(),p_reply_to:null});
 const access=r=>rpc('authorize_whatsapp_opening_receipt',{p_id:r.id,p_lease:r.lease_token});
 const ack=(r,opening=true)=>rpc(opening?'ack_whatsapp_opening_receipt':'ack_whatsapp_attendance_receipt',{p_receipt:r.id,p_lease:r.lease_token,p_provider:randomUUID(),p_final:true,p_next_index:1});
 const claim=()=>rpc('claim_whatsapp_opening_receipt');
 const claimDecision=()=>rpc('claim_whatsapp_opening_decision');
 const runDecision=d=>rpc('execute_whatsapp_opening_decision',{p_id:d.id,p_lease:d.lease_token});
 const rate=()=>scalar(`select hourly_rate from event_assignments where event_id='${event}' and employee_id='${employee}'`);
 const audit=()=>scalar('select count(*) from ai_attendance_audit');
 const preflight=read('docs/sql/036-opening-manager-preflight.sql');
 const verify=read('docs/sql/036-opening-manager-verify.sql');
 const migration=read('supabase/migrations/036_whatsapp_opening_manager.sql');
 const rollback=read('docs/sql/036-opening-manager-rollback.sql');
 async function checkOutput(sql){
  const r=await ok('begin read only;'+sql+'commit;');
  assert.ok(r.stdout.includes('|PASS|'));
  assert.doesNotMatch(r.stdout,/\|FAIL\|/);
  return r.stdout;
 }

 const check=async sql=>(await checkOutput(sql)).split(/\r?\n/).filter(line=>line.includes('|PASS|')).length;
 const pendingOwner=await report('owner',true,true);
 const receipt=await claim();
 assert.equal(receipt.inbox_id,pendingOwner.id);
 assert.match(receipt.body,/55\.00 ₪/);
 await click(pendingOwner);
 const lease=await claimDecision();
 assert.equal(await rate(),null);
 results.push({case:'036_preflight_read_only_on_active_035',status:'PASS',checks:await check(preflight)});
 // Keep the Owner decision in flight while DDL acquires the exclusive upgrade lock.
 const holder=query("begin;select pg_advisory_xact_lock_shared(hashtextextended('tayo.opening.upgrade',0));select pg_sleep(1);commit;",'opening036_owner');
 await wait('opening036_owner','sleep');
 const install=query(migration,'opening036_install');
 await wait('opening036_install','lock');
 await holder;
 assert.equal((await install).code,0);
 assert.equal(await scalar('select opening_enabled()'),true);
 results.push({case:'036_verify_read_only_after_upgrade',status:'PASS',checks:await check(verify)});
 assert.equal((await runDecision(lease)).status,'awaiting_delivery');
 assert.equal(await access(receipt),true);
 assert.equal(await ack(receipt),true);
 await ok("update whatsapp_attendance_decisions set lease_until=now()-interval '1 second' where status='opening_pending'");
 assert.equal((await runDecision(await claimDecision())).status,'succeeded');
 assert.equal(await rate(),55);
 note('active_feature_upgrade_waits_and_preserves_pending_owner_receipt_and_decision');

 const oldManager=await report('manager',true,true);
 assert.equal(oldManager.preview.proposalId,undefined);
 const ordinary=await rpc('claim_whatsapp_attendance',{p_receipt:true});
 // First queued ordinary receipt is the Owner result. The next is old Manager feedback.
 assert.equal(await ack(ordinary,false),true);
 const oldSummary=await rpc('claim_whatsapp_attendance',{p_receipt:true});
 assert.equal(oldSummary.inbox_id,oldManager.id);
 assert.doesNotMatch(oldSummary.body,/₪|55\.00|openingRate|opening_rate/u);
 assert.equal(await ack(oldSummary,false),true);
 note('035_application_preview_contract_on_036_keeps_manager_salary_private');

 const regular=await report('manager',false,true);
 const regularReceipt=await rpc('claim_whatsapp_attendance',{p_receipt:true});
 assert.equal(regularReceipt.inbox_id,regular.id);
 assert.equal(await ack(regularReceipt,false),true);
 await click(regular);
 const regularDecision=await rpc('claim_whatsapp_attendance_decision');
 assert.equal((await rpc('execute_whatsapp_attendance_decision',{p_id:regularDecision.id,p_lease:regularDecision.lease_token})).status,'succeeded');
 assert.equal(await rate(),55);
 note('legacy_claim_ack_execute_continue_to_handle_ordinary_attendance');

 // The minimal native bootstrap omits the column required by the existing settings trigger.
 await ok('alter table business_settings add column if not exists updated_at timestamptz default now()');
 const setting=enabled=>ok(`update business_settings set numeric_value=${enabled?1:0} where key='whatsapp_attendance_owner_approval_required'`);
 await setting(true);
 const blocked=await report('manager');
 const blockedReceipt=await claim();
 assert.equal(await access(blockedReceipt),true);
 assert.doesNotMatch(blockedReceipt.body,pay);
 assert.ok(blockedReceipt.message_payload.buttons.every(b=>!b.id.includes(':confirm:')));
 assert.equal(await ack(blockedReceipt),true);
 const before=await audit();
 await click(blocked);
 assert.equal((await runDecision(await claimDecision())).status,'forbidden');
 assert.equal(await audit(),before);
 await click(blocked,'cancel');
 assert.equal((await runDecision(await claimDecision())).status,'cancelled');
 note('owner_only_business_setting_denies_manager_with_no_salary_disclosure');

 await setting(false);
 const ready=await report('manager');
 const summary=await claim();
 assert.equal(await access(summary),true);
 assert.match(summary.body,/משמרת פתיחה/);
 assert.doesNotMatch(summary.body,pay);
 assert.doesNotMatch(JSON.stringify(ready.preview),pay);
 assert.ok(summary.message_payload.buttons.some(b=>b.id.includes(':confirm:')));
 assert.equal(await ack(summary),true);
 await click(ready);
 assert.equal(await rpc('claim_whatsapp_attendance_decision'),null);
 assert.equal((await runDecision(await claimDecision())).status,'succeeded');
 assert.equal(await rate(),55);
 assert.equal(await audit(),before+1);
 note('manager_approval_obeys_business_setting_and_writes_absolute_premium');

 const revoked=await report('manager');
 assert.equal(await ack(await claim()),true);
 await click(revoked);
 const revokedDecision=await claimDecision();
 await ok(`update profiles set role='owner' where id='${manager}'`);
 assert.equal((await runDecision(revokedDecision)).status,'forbidden');
 assert.equal(await audit(),before+1);
 await ok(`update profiles set role='manager' where id='${manager}'`);
 const cancelled=await report('manager');
 assert.equal(await ack(await claim()),true);
 await click(cancelled,'cancel');
 assert.equal((await runDecision(await claimDecision())).status,'cancelled');
 note('pending_manager_click_rechecks_role');

 assert.match(await checkOutput(verify),/pending.manager_reviews\|INFO\|0/);
 await ok(rollback);
 assert.equal(await scalar('select opening_enabled()'),true);
 assert.equal(await rate(),55);
 assert.equal(await audit(),before+1);
 assert.equal(await check(preflight)>0,true);
 const ownerAfter=await report('owner',true,true);
 assert.equal(await ack(await claim()),true);
 await click(ownerAfter);
 assert.equal((await runDecision(await claimDecision())).status,'succeeded');
 assert.equal(await rate(),55);
 note('036_rollback_restores_035_and_retains_hours_premium_audit_and_owner_approval');
}
