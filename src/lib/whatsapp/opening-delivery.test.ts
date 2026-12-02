import assert from "node:assert/strict";
import test from "node:test";
import type {SupabaseClient} from "@supabase/supabase-js";
import {processAttendanceReceipt} from "./attendance-worker";
import {WHATSAPP_ATTENDANCE_POLICY} from "@/features/ai-assistant/attendance-service";

test("a payroll summary is never sent after the owner loses financial permissions",async()=>{
 let expired=false;let sends=0;
 const db={rpc(name:string){return{abortSignal:async()=>({data:name.includes("authorize")?false:name.includes("window")?new Date().toISOString():{attempts:1,id:"receipt",inbox_id:"report",lease_token:"lease",phone:"test",kind:"summary",message_payload:{requires_payroll_access:true,policy:WHATSAPP_ATTENDANCE_POLICY,parts:["private pay"],buttons:[{id:"button",title:"confirm"}]}},error:null})};},
 from(table:string){const chain={select:()=>chain,eq:()=>chain,update:(values:{status:string})=>{expired=["expired","opening_failed"].includes(values.status);return chain;},single:async()=>({data:table==="profiles"?{role:"manager"}:table==="whatsapp_attendance_senders"?{enabled:true,user_id:"actor"}:{actor_id:"actor",status:"review",report_type:"attendance",preview:{rows:[{openingRate:60}]}},error:null}),then:(resolve:(value:unknown)=>void)=>resolve({data:null,error:null})};return chain;}} as unknown as SupabaseClient;
 await processAttendanceReceipt(db,async()=>{sends++;return "must-not-send";},new AbortController().signal,false);
 assert.equal(sends,0);assert.equal(expired,true);
});
