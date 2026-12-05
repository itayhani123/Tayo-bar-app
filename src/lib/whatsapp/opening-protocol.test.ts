import assert from "node:assert/strict";
import test from "node:test";
import {readFileSync} from "node:fs";
import {aiFixture} from "./ai-db-fixture";
import {previewWhatsAppAttendance} from "@/features/ai-assistant/attendance-service";
import {openingEntries} from "@/features/ai-assistant/opening-shift";
import {attendanceRangeEntries} from "@/features/ai-assistant/attendance-input";
import {attendanceSummary} from "./attendance-messages";
import {processAttendanceReceipt} from "./attendance-worker";
import type {SupabaseClient} from "@supabase/supabase-js";
const sql=readFileSync('supabase/migrations/035_whatsapp_opening_shift_pay.sql','utf8');
const managerMigration=readFileSync('supabase/migrations/036_whatsapp_opening_manager.sql','utf8');
const managerRollback=readFileSync('docs/sql/036-opening-manager-rollback.sql','utf8');
const raw='עובד בדיקה פתיחה 16:00-02:00';
const extracted={venue:'אולם בדיקה',day:1,month:1,year:2026,weekday:null,entries:attendanceRangeEntries(raw)!};
async function fixture(managerSupport=false, productionRegister=false){
 const f=await aiFixture(true,false,'production');await f.pg.exec("grant select on employees,profiles to service_role;grant select,insert,update on event_assignments to service_role;grant insert on ai_action_audit to service_role;");
 if(productionRegister){
  await f.pg.exec(readFileSync('src/lib/whatsapp/fixtures/opening-register-production.sql','utf8'));
  await f.pg.exec(readFileSync('src/lib/whatsapp/fixtures/opening-decision-production-upgrade.sql','utf8'));
 }
 await f.pg.exec(sql);
 await f.pg.exec('delete from event_assignments');
 if(managerSupport)await f.pg.exec(productionRegister?managerMigration.replaceAll('\n','\r\n'):managerMigration);
 const enable=(enabled=true)=>f.rpc('set_whatsapp_opening_control',{p_actor:f.owner,p_enabled:enabled});
 const prepare=async(role:'owner'|'manager'='owner', message=raw)=>{
  const actor=role==='owner'?f.owner:f.manager;
  const from=role==='owner'?f.phone:f.managerPhone;
  await f.rpc('receive_whatsapp_attendance',{p_message_id:crypto.randomUUID(),p_phone:from,p_phone_id:f.phoneId,p_text:message,p_at:new Date().toISOString()});
  const job=await f.rpc('claim_whatsapp_attendance',{p_receipt:false}) as {id:string;lease_token:string};
  const input=openingEntries(message,{...extracted,entries:attendanceRangeEntries(message)!});
  const p=await previewWhatsAppAttendance(f.db,actor,role,input,undefined,new AbortController().signal,undefined,job.id);
  await f.rpc('complete_whatsapp_attendance_analysis',{p_inbox:job.id,p_lease:job.lease_token,p_extracted:{...input,entries:input.entries.map(({name,direction,time,note})=>({name,direction,time,note}))},p_preview:p,p_parts:attendanceSummary(p)});
  const q=(await f.pg.query<{confirmation_token:string;proposal_id:string}>("select confirmation_token,proposal_id from whatsapp_attendance_inbox where id=$1",[job.id])).rows[0];
  return {...job,...q,from,preview:p};
 };
 const claim=()=>f.rpc('claim_whatsapp_opening_receipt') as Promise<{id:string;lease_token:string;message_payload:{parts:string[];requires_payroll_access:boolean}}|null>;
 const access=(r:{id:string;lease_token:string})=>f.rpc('authorize_whatsapp_opening_receipt',{p_id:r.id,p_lease:r.lease_token});
 const ack=(r:{id:string;lease_token:string},provider='synthetic-provider')=>f.rpc('ack_whatsapp_opening_receipt',{p_receipt:r.id,p_lease:r.lease_token,p_provider:provider,p_final:true,p_next_index:1});
 const click=(q:{id:string;confirmation_token:string;from?:string},decision='confirm',message=crypto.randomUUID())=>f.rpc('receive_whatsapp_attendance_button',{p_message_id:message,p_phone:q.from??f.phone,p_phone_id:f.phoneId,p_inbox:q.id,p_token:q.confirmation_token,p_decision:decision,p_at:new Date().toISOString(),p_reply_to:null});
 const claimDecision=()=>f.rpc('claim_whatsapp_opening_decision') as Promise<{id:string;lease_token:string}|null>;
 const execute=(d:{id:string;lease_token:string})=>f.rpc('execute_whatsapp_opening_decision',{p_id:d.id,p_lease:d.lease_token}) as Promise<{status:string;replayed?:boolean}>;
 return {...f,enable,prepare,claim,access,ack,click,claimDecision,execute};
}
function serviceDB(f:Awaited<ReturnType<typeof fixture>>):SupabaseClient{
 return {rpc:f.db.rpc.bind(f.db),from(table:string){
  assert.ok(['profiles','whatsapp_attendance_inbox','whatsapp_attendance_senders','whatsapp_attendance_receipts'].includes(table));
  let values:Record<string,unknown>|null=null;const filters:[string,unknown][]=[];
  const run=async()=>{
   const args:unknown[]=[];const set=values?Object.entries(values).map(([key,v])=>{assert.match(key,/^[a-z_]+$/);args.push(v);return `${key}=$${args.length}`;}).join(','):'';
   const where=filters.map(([key,v])=>{assert.match(key,/^[a-z_]+$/);args.push(v);return `${key}=$${args.length}`;}).join(' and ');
   const query=values?`update public.${table} set ${set} where ${where} returning *`:`select * from public.${table} where ${where}`;
   return {data:(await f.pg.query(query,args)).rows[0],error:null};
  };
  const chain={select:()=>chain,eq:(key:string,v:unknown)=>{filters.push([key,v]);return chain;},update:(v:Record<string,unknown>)=>{values=v;return chain;},single:run,then:(resolve:(v:unknown)=>void,reject:(e:unknown)=>void)=>run().then(resolve,reject)};
  return chain;
 }} as unknown as SupabaseClient;
}
test('opening defaults OFF, disabled reports cannot be approved at ordinary pay, ordinary reports remain ordinary',async()=>{
 const f=await fixture();try{
  assert.equal(await f.rpc('opening_enabled'),false);
  const q=await f.prepare();assert.equal(q.proposal_id,null);
  assert.equal((await f.pg.query<{n:number}>('select count(*)::int n from event_assignments')).rows[0].n,0);
  const r=await f.rpc('claim_whatsapp_attendance',{p_receipt:true}) as {message_payload:{parts:string[]}};
  assert.ok(r.message_payload.parts.some(p=>p.includes('הושהו')||p.includes('הופעלו')));
 }finally{await f.pg.close();}
});
test('protected queues: old worker cannot claim; fast click waits for ACK; late ACK, duplicate click and replay are atomic',async()=>{
 const f=await fixture();try{
  await f.enable();const q=await f.prepare();
  assert.equal(await f.rpc('claim_whatsapp_attendance',{p_receipt:true}),null);
  const r=(await f.claim())!;assert.equal(r.message_payload.requires_payroll_access,true);assert.equal(await f.access(r),true);
  await assert.rejects(f.rpc('approve_whatsapp_attendance',{p_actor:f.owner,p_inbox:q.id,p_proposal:q.proposal_id,p_automatic:false}),/OPENING_BUTTON_REQUIRED/);
  assert.equal(await f.claim(),null);await f.click(q);assert.equal(await f.rpc('claim_whatsapp_attendance_decision'),null);
  const d=(await f.claimDecision())!;assert.equal(await f.claimDecision(),null);
  assert.equal((await f.execute(d)).status,'awaiting_delivery');
  assert.equal((await f.pg.query<{n:number}>('select count(*)::int n from event_assignments')).rows[0].n,0);
  assert.equal(await f.ack(r),true);
  await f.pg.exec("update whatsapp_attendance_decisions set lease_until=now()-interval '1 second' where status='opening_pending'");
  const ready=(await f.claimDecision())!;assert.equal((await f.execute(ready)).status,'succeeded');assert.equal((await f.execute(ready)).status,'succeeded');
  const message=crypto.randomUUID();await f.click(q,'confirm',message);await f.click(q,'confirm',message);
  assert.equal((await f.execute((await f.claimDecision())!)).replayed,true);
  assert.equal((await f.pg.query<{n:number}>('select count(*)::int n from ai_attendance_audit')).rows[0].n,1);
 }finally{await f.pg.close();}
});
test('Auth helper exposes only active boolean to service_role without granting Auth-table reads; public roles cannot execute it',async()=>{
 const f=await fixture();try{
  assert.equal((await f.pg.query<{v:boolean}>("select has_table_privilege('service_role','auth.users','SELECT') v")).rows[0].v,false);
  await f.pg.exec('grant usage on schema public to service_role;grant select on profiles to service_role;set role service_role');
  assert.equal(await f.rpc('opening_actor_active',{p_actor:f.owner,p_phone:f.phone,p_owner:true}),true);
  await f.pg.exec('reset role;set role authenticated');
  await assert.rejects(f.rpc('opening_auth_active',{p_actor:f.owner,p_lock:false}),/permission denied/);
  await f.pg.exec('reset role');
 }finally{await f.pg.close();}
});
test('immutable payroll permission survives preview replacement; Auth ban/delete, sender disable, role revocation fail closed; ACK after send survives revocation',async()=>{
 const f=await fixture();try{
  await f.enable();const q=await f.prepare();const r=(await f.claim())!;
  await f.pg.query("update whatsapp_attendance_inbox set preview='{}'::jsonb where id=$1",[q.id]);
  assert.equal(await f.access(r),true);
  await assert.rejects(f.pg.query("update whatsapp_attendance_receipts set message_payload=message_payload-'requires_payroll_access' where id=$1",[r.id]),/IMMUTABLE/);
  for(const change of ["update profiles set role='manager'","update auth.users set banned_until=now()+interval '1 day'","update auth.users set deleted_at=now()","update whatsapp_attendance_senders set enabled=false"]){
   await f.pg.exec(change);assert.equal(await f.access(r),false);
   await f.pg.exec("update profiles set role='owner';update auth.users set banned_until=null,deleted_at=null;update whatsapp_attendance_senders set enabled=true");
  }
  await f.pg.exec("update profiles set role='manager'");
  assert.equal(await f.ack(r,'already-sent-id'),true);
  assert.equal((await f.pg.query<{provider_message_id:string}>('select provider_message_id from whatsapp_attendance_receipts where id=$1',[r.id])).rows[0].provider_message_id,'already-sent-id');
 }finally{await f.pg.close();}
});
test('lease transfer prevents stale ACK; transient retry stays protected; exhaustion provides an ordinary safe recovery message',async()=>{
 const f=await fixture();try{
  await f.enable();await f.prepare();const old=(await f.claim())!;
  await f.pg.query("update whatsapp_attendance_receipts set lease_until=now()-interval '1 second' where id=$1",[old.id]);
  const current=(await f.claim())!;assert.notEqual(current.lease_token,old.lease_token);assert.equal(await f.ack(old),false);
  await f.pg.query("update whatsapp_attendance_receipts set status='pending',lease_until=null where id=$1",[current.id]);
  assert.equal(await f.rpc('claim_whatsapp_attendance',{p_receipt:true}),null);
  const retry=(await f.claim())!;
  await f.pg.query("update whatsapp_attendance_receipts set attempts=5,lease_until=now()-interval '1 second' where id=$1",[retry.id]);
  assert.equal(await f.claim(),null);
  const safe=await f.rpc('claim_whatsapp_attendance',{p_receipt:true}) as {body:string};assert.ok(safe);assert.doesNotMatch(safe.body,/65|₪|שכר שעתי/);
  assert.equal((await f.pg.query<{status:string}>('select status from whatsapp_attendance_inbox')).rows[0].status,'failed');
 }finally{await f.pg.close();}
});
test('disable with pending approval prevents confirmation, keeps clicks durable, permits cancel and requires a fresh report after re-enable',async()=>{
 const f=await fixture();try{
  await f.enable();const q=await f.prepare();const r=(await f.claim())!;await f.ack(r);
  await f.click(q);await f.enable(false);const d=(await f.claimDecision())!;assert.equal((await f.execute(d)).status,'opening_disabled');
  assert.equal((await f.pg.query<{n:number}>('select count(*)::int n from event_assignments')).rows[0].n,0);
  await f.enable();await f.click(q);assert.notEqual((await f.execute((await f.claimDecision())!)).status,'succeeded');
  const fresh=await f.prepare();const next=(await f.claim())!;await f.ack(next);await f.click(fresh,'cancel');assert.equal((await f.execute((await f.claimDecision())!)).status,'cancelled');
 }finally{await f.pg.close();}
});
test('ordinary outbox and protected outbox both progress; transport ACK survives an authorization change after Meta request started',async()=>{
 const f=await fixture();try{
  await f.enable();const q=await f.prepare();
  await f.pg.query("insert into whatsapp_attendance_receipts(inbox_id,phone,message_at,kind,dedupe_key,body) values($1,$2,now(),'feedback','ordinary-fairness','ordinary feedback')",[q.id,f.phone]);
  const db=serviceDB(f),sent:string[]=[];
  await processAttendanceReceipt(db,async(_p,body)=>{sent.push(body);return 'ordinary-id';},new AbortController().signal,false);
  assert.equal(sent[0],'ordinary feedback');
  await processAttendanceReceipt(db,async(_p,body)=>{sent.push(body);await f.pg.exec("update profiles set role='manager'");return 'already-issued';},new AbortController().signal,false);
  assert.match(sent[1],/65\.00/);
  assert.equal((await f.pg.query<{provider_message_id:string}>("select provider_message_id from whatsapp_attendance_receipts where kind='summary'")).rows[0].provider_message_id,'already-issued');
 }finally{await f.pg.close();}
});
test('authorization lookup errors never send salary or log private values; retry remains invisible to old claimers',async()=>{
 const f=await fixture();const errors:unknown[]=[];const old=console.error;console.error=(...args:unknown[])=>{errors.push(args);};
 try{
  await f.enable();await f.prepare();const base=serviceDB(f);
  const db={...base,rpc(name:string,args:Record<string,unknown>){if(name==='authorize_whatsapp_opening_receipt')return{abortSignal:async()=>({data:null,error:{code:'TEST',message:'sk-secret-private-rate-65.00'}})};return base.rpc(name,args);}} as unknown as SupabaseClient;
  await processAttendanceReceipt(db,async()=>{assert.fail('must not send');},new AbortController().signal,false);
  assert.doesNotMatch(JSON.stringify(errors),/sk-secret|65\.00|₪/);
  assert.equal((await f.pg.query<{status:string}>('select status from whatsapp_attendance_receipts')).rows[0].status,'opening_pending');
  assert.equal(await f.rpc('claim_whatsapp_attendance',{p_receipt:true}),null);
 }finally{console.error=old;await f.pg.close();}
});
test('exhausted protected decisions have a durable safe reply and can be reanalyzed through the existing retry action',async()=>{
 const f=await fixture();try{
  await f.enable();const q=await f.prepare();const r=(await f.claim())!;await f.ack(r);await f.click(q);const d=(await f.claimDecision())!;
  await f.pg.query("update whatsapp_attendance_decisions set attempts=5,lease_until=now()-interval '1 second' where id=$1",[d.id]);
  assert.equal(await f.claimDecision(),null);
  assert.equal((await f.pg.query<{status:string}>('select status from whatsapp_attendance_inbox')).rows[0].status,'failed');
  assert.equal(await f.rpc('review_whatsapp_attendance',{p_actor:f.owner,p_inbox:q.id,p_action:'retry'}),true);
  assert.equal((await f.pg.query<{status:string}>('select status from whatsapp_attendance_inbox')).rows[0].status,'pending');
 }finally{await f.pg.close();}
});

const payrollFields = /₪|65\.00|80\.00|שכר|תעריף|עלות|openingRate|opening_rate|default_hourly_rate/;

test('036 Manager summary and WhatsApp approval apply a single premium to the marked shift',async()=>{
 const f=await fixture(true);
 try{
  await f.enable();
  const other=crypto.randomUUID();
  await f.pg.query("insert into employees values($1,'עובד נוסף',true,60)",[other]);
  const report=await f.prepare('manager',raw+'\nעובד נוסף 17:00-01:00');
  assert.doesNotMatch(JSON.stringify(report.preview),payrollFields);
  assert.equal(await f.rpc('claim_whatsapp_attendance',{p_receipt:true}),null);
  const sent:string[]=[];
  await processAttendanceReceipt(serviceDB(f),async(phone,body,_outside,buttons)=>{
   assert.equal(phone,f.managerPhone);
   assert.ok(buttons?.some(button=>button.id.startsWith('attendance:confirm:')));
   sent.push(body);
   return 'manager-summary';
  },new AbortController().signal,false);
  assert.equal(sent.length,1);
  assert.match(sent[0],/משמרת פתיחה/);
  assert.doesNotMatch(sent[0],payrollFields);
  assert.equal((await f.pg.query('select id from event_assignments')).rows.length,0);
  await assert.rejects(f.rpc('approve_whatsapp_attendance',{p_actor:f.manager,p_inbox:report.id,p_proposal:report.proposal_id,p_automatic:false}),/OPENING_BUTTON_REQUIRED/);
  await f.click(report);
  assert.equal(await f.rpc('claim_whatsapp_attendance_decision'),null);
  const decision=(await f.claimDecision())!;
  assert.equal((await f.execute(decision)).status,'succeeded');
  assert.equal((await f.execute(decision)).status,'succeeded');
  await f.click(report);
  assert.equal((await f.execute((await f.claimDecision())!)).replayed,true);
  assert.deepEqual((await f.pg.query('select employee_id,hourly_rate::int rate from event_assignments order by rate')).rows,
   [{employee_id:other,rate:60},{employee_id:f.employee,rate:65}]);
  assert.equal((await f.pg.query('select id from employees where default_hourly_rate=60')).rows.length,2);
  assert.equal((await f.pg.query("select id from ai_attendance_audit where after_values->>'opening_policy'='opening_v1'")).rows.length,1);
  const again=await f.prepare('manager',raw+'\nעובד נוסף 17:00-01:00');
  assert.ok(again.proposal_id);
  assert.equal(await f.ack((await f.claim())!),true);
  await f.click(again);
  assert.equal((await f.execute((await f.claimDecision())!)).status,'succeeded');
  assert.deepEqual((await f.pg.query('select hourly_rate::int rate from event_assignments order by rate')).rows,[{rate:60},{rate:65}]);
  assert.equal((await f.pg.query("select id from ai_attendance_audit where after_values->>'opening_policy'='opening_v1'")).rows.length,1);
  const replies=await f.pg.query("select body from whatsapp_attendance_receipts where phone=$1",[f.managerPhone]);
  assert.doesNotMatch(JSON.stringify(replies.rows),payrollFields);
 }finally{await f.pg.close();}
});

test('036 rechecks Manager authorization on pending approvals and protects pending Owner rates',async()=>{
 const f=await fixture(true,true);
 try{
  await f.enable();
  for(const [change,restore] of [
   ["update profiles set role='owner' where id=$1","update profiles set role='manager' where id=$1"],
   ["update auth.users set banned_until=now()+interval '1 day' where id=$1","update auth.users set banned_until=null where id=$1"],
  ]){
   const report=await f.prepare('manager');
   const receipt=(await f.claim())!;
   assert.equal(await f.access(receipt),true);
   assert.equal(await f.ack(receipt),true);
   await f.click(report);
   const decision=(await f.claimDecision())!;
   await f.pg.query(change,[f.manager]);
   assert.equal((await f.execute(decision)).status,'forbidden');
   await f.pg.query(restore,[f.manager]);
  }
  const ownerReport=await f.prepare();
  const receipt=(await f.claim())!;
  assert.match(receipt.message_payload.parts.join(' '),/65\.00 ₪/);
  assert.equal(await f.access(receipt),true);
  await f.pg.query("update profiles set role='manager' where id=$1",[f.owner]);
  assert.equal(await f.access(receipt),false);
  assert.equal((await f.pg.query('select id from ai_attendance_audit')).rows.length,0);
  assert.equal((await f.pg.query('select id from event_assignments')).rows.length,0);
  const replies=await f.pg.query("select body from whatsapp_attendance_receipts where phone=$1",[f.managerPhone]);
  assert.doesNotMatch(JSON.stringify(replies.rows),payrollFields);
  await f.pg.query("update profiles set role='owner' where id=$1",[f.owner]);
  await f.pg.exec(managerRollback.replaceAll('\n','\r\n'));
  assert.equal(await f.access(receipt),true);
  assert.equal(await f.ack(receipt),true);
  await f.click(ownerReport);
  assert.equal((await f.execute((await f.claimDecision())!)).status,'succeeded');
  await f.pg.exec(managerMigration);
 }finally{await f.pg.close();}
});

test('036 Manager can cancel and sees a generic message for exceptional pay',async()=>{
 const f=await fixture(true);
 try{
  await f.enable();
  const report=await f.prepare('manager');
  assert.equal(await f.ack((await f.claim())!),true);
  await f.click(report,'cancel');
  assert.equal((await f.execute((await f.claimDecision())!)).status,'cancelled');
  assert.equal((await f.pg.query('select id from event_assignments')).rows.length,0);
  await f.pg.query("insert into event_assignments(event_id,employee_id,role,event_role,pay_type,hourly_rate) values($1,$2,'bartender','bartender','hourly',80)",[f.event,f.employee]);
  const blocked=await f.prepare('manager');
  assert.equal(blocked.proposal_id,null);
  assert.doesNotMatch(JSON.stringify(blocked.preview),payrollFields);
  assert.match(attendanceSummary(blocked.preview).join(' '),/פנו לבעלים לבדיקה/);
  const replies=await f.pg.query("select body from whatsapp_attendance_receipts where phone=$1",[f.managerPhone]);
  assert.doesNotMatch(JSON.stringify(replies.rows),payrollFields);
  assert.deepEqual((await f.pg.query('select hourly_rate::int rate from event_assignments')).rows,[{rate:80}]);
 }finally{await f.pg.close();}
});
