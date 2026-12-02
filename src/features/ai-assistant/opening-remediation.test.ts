import assert from "node:assert/strict";
import test from "node:test";
import {readFileSync} from "node:fs";
import {openingEntries} from "./opening-shift";
import {attendanceRangeEntries} from "./attendance-input";
import {buildAttendanceRows,cleanAttendanceName} from "./attendance";
import {previewWhatsAppAttendance} from "./attendance-service";
import {attendanceSummary} from "@/lib/whatsapp/attendance-messages";
import {processAttendanceReceipt} from "@/lib/whatsapp/attendance-worker";
import {aiFixture} from "@/lib/whatsapp/ai-db-fixture";
import type {SupabaseClient} from "@supabase/supabase-js";

const sql=readFileSync("supabase/migrations/035_whatsapp_opening_shift_pay.sql","utf8");
const raw="עובד בדיקה פתיחה 16:00-02:00";
const input={venue:"אולם בדיקה",day:1,month:1,year:2026,weekday:null,entries:attendanceRangeEntries(raw)!};
test("P2 whole-word negation never mistakes employee names for 'לא'",()=>{
 for(const name of ["אילאי","מלאכי","ניקולאי","לאופר","בן־לאופר"]){
  for(const label of [" פתיחה","־פתיחה","-פתיחה",", (פתיחה)","  פתיחה  "]){
   const text=`${name}${label} 16:00-02:00`;
   const e=openingEntries(text,{...input,entries:attendanceRangeEntries(text)!});
   assert.equal(buildAttendanceRows(e,[{id:"synthetic",full_name:name}],[],"2026-01-01")[0].employeeId,"synthetic");
  }
 }
 for(const phrase of ["לא פתיחה","לא־פתיחה","בלי-פתיחה","(לא פתיחה)","אולי פתיחה","ללא פתיחה"]){
  const text=`אילאי ${phrase} 16:00-02:00`;assert.throws(()=>openingEntries(text,{...input,entries:attendanceRangeEntries(text)!}));
 }
});
test("P2 closing/manager cleanup remains byte-equivalent to the 790f528 behavior",()=>{
 for(const name of ["דניאלאחמש","דניאלסגירה","דניאל אחמ״ש","רועי-סגירה"]){
  const notes:string[]=[];const legacy=name.replace(/פתיחה|סגירה|אחמ[״"׳']?ש/g,word=>{notes.push(word);return " ";});
  assert.equal(cleanAttendanceName(name).name,cleanAttendanceName(legacy).name);
 }
});
test("P1 immutable queued payroll flag survives preview replacement and revocation",async()=>{
 let sends=0;
 const job={id:"receipt",inbox_id:"report",lease_token:"lease",attempts:1,kind:"summary",phone:"test",message_payload:{requires_payroll_access:true,policy:"buttons_attendance_v2",parts:["private salary"],buttons:[{id:"b",title:"confirm"}]}};
 const db={rpc(name:string){return{abortSignal:async()=>({data:name.includes("authorize")?false:name.includes("claim")?job:name.includes("window")?new Date().toISOString():true,error:null})};},from(table:string){const q={select:()=>q,eq:()=>q,update:()=>q,single:async()=>({data:table==="profiles"?{role:"manager"}:table==="whatsapp_attendance_senders"?{user_id:"actor",enabled:true}:{actor_id:"actor",status:"review",report_type:"attendance",preview:{rows:[]}},error:null}),then:(resolve:(v:unknown)=>void)=>resolve({error:null})};return q;}} as unknown as SupabaseClient;
 await processAttendanceReceipt(db,async()=>{sends++;return "fake";},new AbortController().signal,false);
 assert.equal(sends,0);
});
test("P1 old-format opening proposal is fenced before it can be bound to a new report",async()=>{
 const f=await aiFixture(false,false);await f.pg.exec("grant select on employees,profiles to service_role;grant select,insert,update on event_assignments to service_role;grant insert on ai_action_audit to service_role;");try{
  await f.pg.exec(sql);await f.rpc("set_whatsapp_opening_control",{p_actor:f.owner,p_enabled:true});await f.pg.exec("update business_settings set numeric_value=1 where key='whatsapp_opening_enabled';delete from event_assignments");
  await f.rpc("receive_whatsapp_attendance",{p_message_id:crypto.randomUUID(),p_phone:f.phone,p_phone_id:f.phoneId,p_text:raw,p_at:new Date().toISOString()});
  const job=await f.rpc("claim_whatsapp_attendance",{p_receipt:false}) as {id:string};
  const legacy=await previewWhatsAppAttendance(f.db,f.owner,"owner",input,undefined,new AbortController().signal);
  await assert.rejects(f.rpc("bind_whatsapp_attendance_proposal",{p_actor:f.owner,p_inbox:job.id,p_proposal:legacy.proposalId}),/OPENING_WORKER_REQUIRED/);
 }finally{await f.pg.close();}
});
test("P2 expired cancelled opening proposals do not prevent SQL rollback",async()=>{
 const f=await aiFixture(false,false);await f.pg.exec("grant select on employees,profiles to service_role;grant select,insert,update on event_assignments to service_role;grant insert on ai_action_audit to service_role;");try{
  await f.pg.exec(sql);await f.rpc("set_whatsapp_opening_control",{p_actor:f.owner,p_enabled:true});await f.pg.exec("update business_settings set numeric_value=1 where key='whatsapp_opening_enabled';delete from event_assignments");
  await f.rpc("receive_whatsapp_attendance",{p_message_id:crypto.randomUUID(),p_phone:f.phone,p_phone_id:f.phoneId,p_text:raw,p_at:new Date().toISOString()});
  const job=await f.rpc("claim_whatsapp_attendance",{p_receipt:false}) as {id:string;lease_token:string};
  const e=openingEntries(raw,input);const p=await previewWhatsAppAttendance(f.db,f.owner,"owner",e,undefined,new AbortController().signal,undefined,job.id);
  await f.rpc("complete_whatsapp_attendance_analysis",{p_inbox:job.id,p_lease:job.lease_token,p_extracted:e,p_preview:p,p_parts:attendanceSummary(p)});
  await f.rpc("review_whatsapp_attendance",{p_actor:f.owner,p_inbox:job.id,p_action:"reject"});
  await assert.doesNotReject(f.pg.exec(readFileSync("docs/sql/035-opening-rollback.sql","utf8")));
  await f.pg.exec(sql);await f.rpc("set_whatsapp_opening_control",{p_actor:f.owner,p_enabled:true});
  await f.pg.exec("update ai_attendance_imports set expires_at=now()-interval '1 hour'");
  await assert.doesNotReject(f.pg.exec(readFileSync("docs/sql/035-opening-rollback.sql","utf8")));
 }finally{await f.pg.close();}
});
test("P2 rollback protects timely queued confirmations even after proposal expiry or before ACK",async()=>{
 for(const beforeAck of [false,true]){
  const f=await aiFixture(false,false);await f.pg.exec("grant select on employees,profiles to service_role;grant select,insert,update on event_assignments to service_role;grant insert on ai_action_audit to service_role;");try{
   await f.pg.exec(sql);await f.rpc("set_whatsapp_opening_control",{p_actor:f.owner,p_enabled:true});await f.pg.exec("delete from event_assignments");
   await f.rpc("receive_whatsapp_attendance",{p_message_id:crypto.randomUUID(),p_phone:f.phone,p_phone_id:f.phoneId,p_text:raw,p_at:new Date().toISOString()});
   const job=await f.rpc("claim_whatsapp_attendance",{p_receipt:false}) as {id:string;lease_token:string};
   const e=openingEntries(raw,input);const p=await previewWhatsAppAttendance(f.db,f.owner,"owner",e,undefined,new AbortController().signal,undefined,job.id);
   await f.rpc("complete_whatsapp_attendance_analysis",{p_inbox:job.id,p_lease:job.lease_token,p_extracted:e,p_preview:p,p_parts:attendanceSummary(p)});
   const q=(await f.pg.query<{confirmation_token:string}>("select confirmation_token from whatsapp_attendance_inbox where id=$1",[job.id])).rows[0];
   await f.rpc("receive_whatsapp_attendance_button",{p_message_id:crypto.randomUUID(),p_phone:f.phone,p_phone_id:f.phoneId,p_inbox:job.id,p_token:q.confirmation_token,p_decision:"confirm",p_at:new Date().toISOString(),p_reply_to:null});
   await f.pg.exec("update ai_attendance_imports set expires_at=now()-interval '1 minute';update whatsapp_attendance_decisions set received_at=now()-interval '2 minutes'");
   if(!beforeAck)await f.pg.exec("update whatsapp_attendance_inbox set confirmation_expires_at=now()-interval '1 minute'");
   await assert.rejects(f.pg.exec(readFileSync("docs/sql/035-opening-rollback.sql","utf8")),/Resolve pending opening/);await f.pg.exec("rollback");
  }finally{await f.pg.close();}
 }
});
