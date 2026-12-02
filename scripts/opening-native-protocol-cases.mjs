import assert from 'node:assert/strict';
import {randomUUID} from 'node:crypto';
const quote=s=>"'"+s.replaceAll("'","''")+"'";
export async function beforeInstall(c){
 const {ok,scalar,owner,event,employee}=c;const phone='972500000001';
 async function report(text,prepare=true,who=employee){
  await scalar(`select receive_whatsapp_attendance('${randomUUID()}','${phone}','native',${quote(text)},now())`);
  const q=await scalar('select claim_whatsapp_attendance(false)');
  const payload=`jsonb_build_array(jsonb_build_object('employee_id','${who}','work_start','2026-11-12T14:00:00Z','work_end','2026-11-13T00:00:00Z','minutes',600,'note','legacy'))`;
  const p=await scalar(`select register_ai_attendance('${owner}','owner','${event}',${payload},ai_attendance_snapshot('${event}',array['${who}']::uuid[]),'${randomUUID()}',true)`);
  if(prepare)await finish(c,q,p.id,who,false);
  return {q,p:p.id};
 }
 const normal=await report('synthetic 16:00-02:00');
 const inflight=await report('synthetic פתיחה 16:00-02:00',false);
 const other='66666666-6666-4666-8666-666666666666';await ok(`insert into employees values('${other}','synthetic legacy',true,50)`);
 const legacy=await report('synthetic legacy פתיחה 16:00-02:00',true,other);
 return {normal,inflight,legacy};
}
async function finish(c,q,p,who,opening){
 const preview={proposalId:p,eventId:c.event,confirmationPolicy:'buttons_attendance_v2',openingProtocol:opening?'opening_v1':undefined,issues:[],rows:[{employeeId:who,operation:'create',needs_auto_assignment:true,issues:[],...(opening?{opening:true,openingRate:55}:{})}]};
 await c.scalar(`select bind_whatsapp_attendance_proposal('${c.owner}','${q.id}','${p}')`);
 assert.equal(await c.scalar(`select complete_whatsapp_attendance_analysis('${q.id}','${q.lease_token}','{}'::jsonb,${quote(JSON.stringify(preview))}::jsonb,'["synthetic summary"]'::jsonb)`),true);
}
export async function run(c,s){
 const {ok,query,scalar,wait,owner,employee,prepare,results}=c;
 assert.equal(await scalar('select opening_enabled()'),false);
 const rejected=await query(`select bind_whatsapp_attendance_proposal('${owner}','${s.inflight.q.id}','${s.inflight.p}')`);assert.match(rejected.stderr,/OPENING_WORKER_REQUIRED/);
 results.push({case:'old_worker_already_claimed_and_registered_before_035_fenced',status:'PASS'});
 for(const old of [s.normal,s.legacy]){
  const r=await scalar('select claim_whatsapp_attendance(true)');assert.equal(r.inbox_id,old.q.id);assert.notEqual(r.message_payload?.requires_payroll_access,true);
  assert.equal(await scalar(`select ack_whatsapp_attendance_receipt('${r.id}','${r.lease_token}','${randomUUID()}',true,1)`),true);
  const token=await scalar(`select confirmation_token from whatsapp_attendance_inbox where id='${old.q.id}'`);
  await scalar(`select receive_whatsapp_attendance_button('${randomUUID()}','972500000001','native','${old.q.id}','${token}','confirm',now(),null)`);
  const d=await scalar('select claim_whatsapp_attendance_decision()');assert.ok(d);assert.equal((await scalar(`select execute_whatsapp_attendance_decision('${d.id}','${d.lease_token}')`)).status,'succeeded');
  // Drain only safe ordinary result receipts so the next old summary is visible.
  await ok("update whatsapp_attendance_receipts set status='sent' where kind='result'");
 }
 assert.equal(await scalar(`select hourly_rate from event_assignments where employee_id='${employee}'`),50);
 results.push({case:'old_normal_and_grandfathered_approvals_work_with_feature_OFF',status:'PASS'});
 await scalar(`select set_whatsapp_opening_control('${owner}',true)`);
 const p=await prepare('protected');await finish(c,s.inflight.q,p,employee,true);
 assert.equal(await scalar('select claim_whatsapp_attendance(true)'),null);
 const a=query("begin;select json_build_object('pid',pg_backend_pid(),'job',claim_whatsapp_opening_receipt());select pg_sleep(1);commit;",'receipt_A');await wait('receipt_A','sleep');
 const b=await query("select json_build_object('pid',pg_backend_pid(),'job',claim_whatsapp_opening_receipt())",'receipt_B');assert.equal(b.json[0].job,null);
 const ra=await a;const r=ra.json[0].job;assert.ok(r);assert.notEqual(ra.json[0].pid,b.json[0].pid);
 results.push({case:'protected_receipt_two_real_connections_single_lease',status:'PASS',pids:[ra.json[0].pid,b.json[0].pid]});
 assert.equal(await scalar(`select authorize_whatsapp_opening_receipt('${r.id}','${r.lease_token}')`),true);
 await ok(`update whatsapp_attendance_inbox set preview='{}'::jsonb where id='${r.inbox_id}'`);
 const immutable=await query(`update whatsapp_attendance_receipts set message_payload=message_payload-'requires_payroll_access' where id='${r.id}'`);assert.match(immutable.stderr,/IMMUTABLE/);
 for(const mutation of ["update profiles set role='manager'","update auth.users set banned_until=now()+interval '1 day'","update auth.users set deleted_at=now()","update whatsapp_attendance_senders set enabled=false"]){
  const revoke=query('begin;'+mutation+';select pg_sleep(0.5);commit;','auth_A');await wait('auth_A','sleep');await revoke;
  assert.equal(await scalar(`select authorize_whatsapp_opening_receipt('${r.id}','${r.lease_token}')`),false);
  await ok("update profiles set role='owner';update auth.users set banned_until=null,deleted_at=null;update whatsapp_attendance_senders set enabled=true");
 }
 results.push({case:'immutable_metadata_plus_independent_Auth_sender_role_revocations',status:'PASS'});
 const token=await scalar(`select confirmation_token from whatsapp_attendance_inbox where id='${r.inbox_id}'`);
 await scalar(`select receive_whatsapp_attendance_button('${randomUUID()}','972500000001','native','${r.inbox_id}','${token}','confirm',now(),null)`);
 assert.equal(await scalar('select claim_whatsapp_attendance_decision()'),null);
 const da=query("begin;select json_build_object('pid',pg_backend_pid(),'job',claim_whatsapp_opening_decision());select pg_sleep(1);commit;",'decision_A');await wait('decision_A','sleep');
 const db=await query("select json_build_object('pid',pg_backend_pid(),'job',claim_whatsapp_opening_decision())",'decision_B');assert.equal(db.json[0].job,null);
 const d=(await da).json[0].job;
 assert.equal((await scalar(`select execute_whatsapp_opening_decision('${d.id}','${d.lease_token}')`)).status,'awaiting_delivery');
 assert.equal(await scalar(`select hourly_rate from event_assignments where employee_id='${employee}'`),50);
 // The preview was replaced: the stored protocol and token, not display data,
 // still protect authorization. Restore valid display facts for the legacy save.
 await ok(`update whatsapp_attendance_inbox set preview=${quote(JSON.stringify({confirmationPolicy:'buttons_attendance_v2',issues:[],rows:[{employeeId:employee,issues:[]}]}))}::jsonb where id='${r.inbox_id}'`);
 assert.equal(await scalar(`select ack_whatsapp_opening_receipt('${r.id}','${r.lease_token}','late-native-ACK',true,1)`),true);
 await ok("update whatsapp_attendance_decisions set lease_until=now()-interval '1 second' where status='opening_pending'");
 const ready=await scalar('select claim_whatsapp_opening_decision()');assert.equal((await scalar(`select execute_whatsapp_opening_decision('${ready.id}','${ready.lease_token}')`)).status,'succeeded');
 assert.equal(await scalar(`select hourly_rate from event_assignments where employee_id='${employee}'`),55);
 results.push({case:'protected_decision_two_connections_fast_click_late_ACK_exact_pay',status:'PASS'});
 await scalar(`select set_whatsapp_opening_control('${owner}',false)`);
 const blocked=await query(c.registerSql('after-off'));assert.notEqual(blocked.code,0);
 assert.equal(await scalar(`select hourly_rate from event_assignments where employee_id='${employee}'`),55);
 results.push({case:'disable_preserves_approved_pay_and_blocks_new_opening',status:'PASS'});
}
