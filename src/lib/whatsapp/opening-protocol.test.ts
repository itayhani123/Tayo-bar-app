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
const raw='עובד בדיקה פתיחה 16:00-02:00';
const extracted={venue:'אולם בדיקה',day:1,month:1,year:2026,weekday:null,entries:attendanceRangeEntries(raw)!};
async function fixture(){
 const f=await aiFixture(true,false,'production');await f.pg.exec("grant select on employees,profiles to service_role;grant select,insert,update on event_assignments to service_role;grant insert on ai_action_audit to service_role;");await f.pg.exec(sql);await f.pg.exec('delete from event_assignments');
 const enable=(enabled=true)=>f.rpc('set_whatsapp_opening_control',{p_actor:f.owner,p_enabled:enabled});
 const prepare=async()=>{
  await f.rpc('receive_whatsapp_attendance',{p_message_id:crypto.randomUUID(),p_phone:f.phone,p_phone_id:f.phoneId,p_text:raw,p_at:new Date().toISOString()});
  const job=await f.rpc('claim_whatsapp_attendance',{p_receipt:false}) as {id:string;lease_token:string};
  const input=openingEntries(raw,extracted);
  const p=await previewWhatsAppAttendance(f.db,f.owner,'owner',input,undefined,new AbortController().signal,undefined,job.id);
  await f.rpc('complete_whatsapp_attendance_analysis',{p_inbox:job.id,p_lease:job.lease_token,p_extracted:{...input,entries:input.entries.map(({name,direction,time,note})=>({name,direction,time,note}))},p_preview:p,p_parts:attendanceSummary(p)});
  const q=(await f.pg.query<{confirmation_token:string;proposal_id:string}>("select confirmation_token,proposal_id from whatsapp_attendance_inbox where id=$1",[job.id])).rows[0];
  return {...job,...q};
 };
 const claim=()=>f.rpc('claim_whatsapp_opening_receipt') as Promise<{id:string;lease_token:string;message_payload:{parts:string[];requires_payroll_access:boolean}}|null>;
 const access=(r:{id:string;lease_token:string})=>f.rpc('authorize_whatsapp_opening_receipt',{p_id:r.id,p_lease:r.lease_token});
 const ack=(r:{id:string;lease_token:string},provider='synthetic-provider')=>f.rpc('ack_whatsapp_opening_receipt',{p_receipt:r.id,p_lease:r.lease_token,p_provider:provider,p_final:true,p_next_index:1});
 const click=(q:{id:string;confirmation_token:string},decision='confirm',message=crypto.randomUUID())=>f.rpc('receive_whatsapp_attendance_button',{p_message_id:message,p_phone:f.phone,p_phone_id:f.phoneId,p_inbox:q.id,p_token:q.confirmation_token,p_decision:decision,p_at:new Date().toISOString(),p_reply_to:null});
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
