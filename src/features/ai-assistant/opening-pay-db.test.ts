import assert from "node:assert/strict";
import test from "node:test";
import {readFileSync} from "node:fs";
import type {SupabaseClient} from "@supabase/supabase-js";
import {aiFixture} from "@/lib/whatsapp/ai-db-fixture";
import {previewAttendance,previewWhatsAppAttendance} from "./attendance-service";
import {attendanceSummary} from "@/lib/whatsapp/attendance-messages";
import {eventSelectionParts} from "@/lib/whatsapp/event-selection";
import {openingEntries} from "./opening-shift";
import {attendanceRangeEntries} from "./attendance-input";
import type {AttendanceExtraction} from "./attendance";

const migration=readFileSync("supabase/migrations/035_whatsapp_opening_shift_pay.sql","utf8");
const preflight=readFileSync("docs/sql/035-opening-preflight.sql","utf8");
const verify=readFileSync("docs/sql/035-opening-verify.sql","utf8");
const rollback=readFileSync("docs/sql/035-opening-rollback.sql","utf8");
test("opening pay PostgreSQL: both schema versions, atomic pay, replay, roles, stale, rollback",async t=>{
 const f=await aiFixture(false,false);await f.pg.exec("grant select on employees,profiles to service_role;grant select,insert,update on event_assignments to service_role;grant insert on ai_action_audit to service_role;");const {pg,rpc,owner,manager,employee,event,db}=f;
 const text="עובד בדיקה פתיחה 16:00-02:00";
 const extracted:AttendanceExtraction=openingEntries(text,{venue:"אולם בדיקה",day:1,month:1,year:2026,weekday:null,entries:attendanceRangeEntries(text)!});
 const preview=(actor=owner,opening=true)=>previewAttendance(db,actor,actor===owner?"owner":"manager",{...extracted,entries:extracted.entries.map(entry=>({...entry,opening}))},undefined,true,new AbortController().signal,true);
 const confirm=(id:string,actor=owner)=>rpc("confirm_ai_attendance",{p_actor:actor,p_proposal:id}) as Promise<{status:string;replayed?:boolean}>;
 const row=async()=> (await pg.query<{hourly_rate:string;fixed_pay:string|null}>("select hourly_rate,fixed_pay from event_assignments where event_id=$1 and employee_id=$2",[event,employee])).rows[0];
 const reset=async(base:number)=>{
   await pg.exec("delete from ai_attendance_audit;delete from ai_attendance_imports;delete from event_assignments");
   await pg.query("update employees set default_hourly_rate=$1 where id=$2",[base,employee]);
 };
 try{
  await reset(50);
  await t.test("new code fails closed before migration, regular preview remains usable",async()=>{
    const p=await preview();assert.equal(p.proposalId,undefined);assert.ok(p.rows[0].issues.length);
    const old=await preview(owner,false);assert.ok(old.proposalId);
  });
  await t.test("preflight is READ ONLY and legacy pending proposals survive migration",async()=>{
    await pg.exec("begin read only");let checks=await pg.query<{status:string}>(preflight);await pg.exec("rollback");assert.ok(checks.rows.every(r=>r.status==="PASS"));
    const pending=await preview(owner,false);
    const before=(await pg.query("select oid,prosrc,proacl,proconfig from pg_proc where oid in ('public.confirm_ai_attendance(uuid,uuid)'::regprocedure,'public.register_ai_attendance(uuid,text,uuid,jsonb,jsonb,text,boolean)'::regprocedure) order by oid")).rows;
    await assert.rejects(pg.exec(migration.replace("notify pgrst", () => "do $$begin raise exception 'forced late installation failure';end;$$;\nnotify pgrst")),/forced late installation failure/);
    await pg.exec("rollback");
    assert.equal((await pg.query<{v:unknown}>("select to_regprocedure('public.attendance_opening_applied(uuid,uuid)') v")).rows[0].v,null);
    assert.deepEqual((await pg.query("select oid,prosrc,proacl,proconfig from pg_proc where oid in ('public.confirm_ai_attendance(uuid,uuid)'::regprocedure,'public.register_ai_attendance(uuid,text,uuid,jsonb,jsonb,text,boolean)'::regprocedure) order by oid")).rows,before);
    await pg.exec(migration);await rpc("set_whatsapp_opening_control",{p_actor:owner,p_enabled:true});
    assert.equal((await confirm(pending.proposalId!)).status,"succeeded");assert.equal(Number((await row()).hourly_rate),50);
    checks=await pg.query<{status:string}>(verify);assert.ok(checks.rows.every(r=>r.status==="PASS"));
    await pg.exec(migration);await rpc("set_whatsapp_opening_control",{p_actor:owner,p_enabled:true});assert.ok((await pg.query<{status:string}>(verify)).rows.every(r=>r.status==="PASS"));
  });
  for(const base of [50,55,60,52.5])await t.test(`base ${base}: preview has no pay mutation; confirmation stores absolute base+5 once`,async()=>{
    await reset(base);const p=await preview();assert.ok(p.proposalId);assert.equal(p.rows[0].openingRate,base+5);assert.equal(await row(),undefined);
    assert.equal((await confirm(p.proposalId!)).status,"succeeded");assert.equal(Number((await row()).hourly_rate),base+5);
    assert.equal((await confirm(p.proposalId!)).replayed,true);
    const again=await preview();assert.ok(again.proposalId);assert.equal((await confirm(again.proposalId!)).status,"succeeded");assert.equal(Number((await row()).hourly_rate),base+5);
    const regular=await preview(owner,false);assert.ok(regular.proposalId);assert.equal((await confirm(regular.proposalId!)).status,"succeeded");assert.equal(Number((await row()).hourly_rate),base+5);
    assert.equal(Number((await pg.query<{rate:string}>("select default_hourly_rate rate from employees where id=$1",[employee])).rows[0].rate),base);
    const salary=await pg.query<{cost:string}>("select sum(extract(epoch from work_end-work_start)/3600*hourly_rate) cost from event_assignments");assert.equal(Number(salary.rows[0].cost),(base+5)*10);
  });
  await t.test("existing ordinary hourly assignment is upgraded only on approval",async()=>{
    await reset(55);await pg.query("insert into event_assignments(event_id,employee_id,event_role,role,is_manager,pay_type,hourly_rate) values($1,$2,'bartender','bartender',false,'hourly',55)",[event,employee]);
    const p=await preview();assert.ok(p.proposalId);assert.equal(Number((await row()).hourly_rate),55);await confirm(p.proposalId!);assert.equal(Number((await row()).hourly_rate),60);
  });
  await t.test("manager sees no rates and cannot confirm an owner proposal",async()=>{
    await reset(50);const p=await preview(manager);assert.equal(p.proposalId,undefined);assert.doesNotMatch(JSON.stringify(p),/openingRate|opening_rate|default_hourly_rate/);
    const own=await preview();assert.equal((await confirm(own.proposalId!,manager)).status,"forbidden");assert.equal(await row(),undefined);
  });
  await t.test("revocation before approval, overloads and public SQL calls fail closed",async()=>{
    await reset(50);const p=await preview();await pg.query("update profiles set role='manager' where id=$1",[owner]);assert.equal((await confirm(p.proposalId!)).status,"forbidden");assert.equal(await row(),undefined);await pg.query("update profiles set role='owner' where id=$1",[owner]);
    await pg.exec("set role authenticated");await assert.rejects(rpc("attendance_opening_applied",{p_event:event,p_employee:employee}),/permission denied/);await pg.exec("reset role");
    await pg.exec("create function public.confirm_ai_attendance(uuid) returns jsonb language sql as $$select '{}'::jsonb$$");
    assert.ok((await pg.query<{check_name:string;status:string}>(preflight)).rows.some(r=>r.check_name==='confirm_ai_attendance'&&r.status==='FAIL'));
    await assert.rejects(pg.exec(migration),/Opening preflight failed/);await pg.exec("rollback");await pg.exec("drop function public.confirm_ai_attendance(uuid)");
  });
  await t.test("changed defaults invalidate the whole approval",async()=>{
    await reset(50);const p=await preview();await pg.query("update employees set default_hourly_rate=60 where id=$1",[employee]);assert.equal((await confirm(p.proposalId!)).status,"stale");assert.equal(await row(),undefined);
  });
  await t.test("a mixed report changes only marked pay and a later invalid row rolls everything back",async()=>{
    await reset(50);const other=crypto.randomUUID();
    await pg.query("insert into employees values($1,'עובד נוסף',true,55)",[other]);
    const input={...extracted,entries:[...extracted.entries,{name:"עובד נוסף",time:"18:00",direction:"in" as const,note:null},{name:"עובד נוסף",time:"02:00",direction:"out" as const,note:null}]};
    const p=await previewAttendance(db,owner,"owner",input,undefined,true,new AbortController().signal,true);
    assert.ok(p.proposalId);
    await pg.query("update ai_attendance_imports set payload=jsonb_set(payload,'{1,work_end}','null'::jsonb) where id=$1",[p.proposalId]);
    await assert.rejects(confirm(p.proposalId!),/Invalid times/);assert.equal(await row(),undefined);
    assert.equal((await pg.query<{n:number}>("select count(*)::int n from ai_attendance_audit")).rows[0].n,0);
    await pg.exec("delete from ai_attendance_imports");
    const valid=await previewAttendance(db,owner,"owner",input,undefined,true,new AbortController().signal,true);await confirm(valid.proposalId!);
    const rates=(await pg.query<{employee_id:string;hourly_rate:string}>("select employee_id,hourly_rate from event_assignments")).rows;
    assert.equal(Number(rates.find(r=>r.employee_id===employee)!.hourly_rate),55);assert.equal(Number(rates.find(r=>r.employee_id===other)!.hourly_rate),55);
    await reset(50);await pg.query("delete from employees where id=$1",[other]);
  });
  await t.test("fixed, custom, and unaudited base+5 rates require clarification",async()=>{
    for(const [type,rate,fixed] of [["fixed",null,500],["hourly",80,null],["hourly",55,null]] as const){
      await reset(50);await pg.query("insert into event_assignments(event_id,employee_id,event_role,role,is_manager,pay_type,hourly_rate,fixed_pay) values($1,$2,'bartender','bartender',false,$3,$4,$5)",[event,employee,type,rate,fixed]);
      const p=await preview();assert.equal(p.proposalId,undefined);assert.ok(p.rows[0].issues.length);assert.equal((await row()).fixed_pay===null?null:Number((await row()).fixed_pay),fixed);
    }
  });
  await t.test("forged amounts and invalid flags fail atomically; unknown function body rolls installation back",async()=>{
    await reset(50);const p=await preview();await pg.query("update ai_attendance_imports set payload=jsonb_set(payload,'{0,opening_rate}','999'::jsonb) where id=$1",[p.proposalId]);
    await assert.rejects(confirm(p.proposalId!),/Opening rate mismatch/);assert.equal(await row(),undefined);
    await reset(50);await pg.exec(rollback);
    const definition=(await pg.query<{d:string}>("select pg_get_functiondef('public.confirm_ai_attendance(uuid,uuid)'::regprocedure) d")).rows[0].d;
    await pg.exec(definition.replace("'Invalid times'","'Unknown behavior'"));
    await assert.rejects(pg.exec(migration),/Opening preflight failed|Unrecognized opening prerequisite/);await pg.exec("rollback");
    assert.ok((await pg.query<{d:string}>("select prosrc d from pg_proc where oid='public.confirm_ai_attendance(uuid,uuid)'::regprocedure")).rows[0].d.includes("Unknown behavior"));
    await pg.exec(definition);await pg.exec(migration);await rpc("set_whatsapp_opening_control",{p_actor:owner,p_enabled:true});
  });
  await t.test("malformed opening fields cannot bypass SQL validation",async()=>{
    for(const invalid of [{opening:false,opening_rate:55},{opening:true},{opening:true,opening_rate:"55"},{opening_rate:55}]){
      await reset(50);const p=await preview();
      await pg.query("update ai_attendance_imports set payload=jsonb_build_array((payload->0)-'opening'-'opening_rate'||$1::jsonb) where id=$2",[JSON.stringify(invalid),p.proposalId]);
      await assert.rejects(confirm(p.proposalId!),/Invalid opening authorization|Opening flag required/);assert.equal(await row(),undefined);
      assert.equal((await pg.query<{n:number}>("select count(*)::int n from ai_attendance_audit")).rows[0].n,0);
    }
  });
  await t.test("rollback blocks pending opening approvals and preserves approved data",async()=>{
    await reset(50);const p=await preview();await assert.rejects(pg.exec(rollback),/Resolve pending/);await pg.exec("rollback");await confirm(p.proposalId!);
    await pg.exec(rollback);assert.equal(Number((await row()).hourly_rate),55);
    const blocked=await preview();assert.equal(blocked.proposalId,undefined);assert.ok(blocked.rows[0].issues.length);
    const regular=await preview(owner,false);assert.equal((await confirm(regular.proposalId!)).status,"succeeded");assert.equal(Number((await row()).hourly_rate),55);
  });
 }finally{await pg.close();}
});

test("035 with frozen 034: event choice, delivered buttons, cancel, expiry, confirm and replay",async()=>{
 const f=await aiFixture(true,false,"production");await f.pg.exec("grant select on employees,profiles to service_role;grant select,insert,update on event_assignments to service_role;grant insert on ai_action_audit to service_role;");const {pg,rpc,owner,event,employee,phone,phoneId}=f;
 const db={rpc:f.db.rpc.bind(f.db),from(table:string){assert.equal(table,"events");return{select(){return{in(_field:string,ids:string[]){return{abortSignal:async()=>({data:(await pg.query("select id,event_type from events where id=any($1::uuid[])",[ids])).rows,error:null})};}};}};}} as unknown as SupabaseClient;
 try{
  const aiBefore=await pg.query("select to_jsonb(c) value from whatsapp_ai_control c");
  const aiSources=await pg.query("select oid,prosrc,proacl,proconfig from pg_proc where pronamespace='public'::regnamespace and (proname like '%whatsapp_ai%' or proname in ('receive_whatsapp_attendance','claim_whatsapp_attendance')) order by oid");
  await pg.exec(migration);await rpc("set_whatsapp_opening_control",{p_actor:owner,p_enabled:true});
  assert.deepEqual((await pg.query("select to_jsonb(c) value from whatsapp_ai_control c")).rows,aiBefore.rows);
  assert.deepEqual((await pg.query("select oid,prosrc,proacl,proconfig from pg_proc where pronamespace='public'::regnamespace and (proname like '%whatsapp_ai%' or proname in ('receive_whatsapp_attendance','claim_whatsapp_attendance')) order by oid")).rows,aiSources.rows);
  await pg.exec("delete from event_assignments");
  const text="עובד בדיקה פתיחה 16:00-02:00";
  const input=openingEntries(text,{venue:"אולם בדיקה",day:1,month:1,year:2026,weekday:null,entries:attendanceRangeEntries(text)!});
  const second=crypto.randomUUID();await pg.query("insert into events select (jsonb_populate_record(null::events,to_jsonb(e)||jsonb_build_object('id',$1::text,'client_name','לקוח נוסף'))).* from events e where id=$2",[second,event]);
  for(const action of ["cancel","expired","confirm"]){
   await rpc("receive_whatsapp_attendance",{p_message_id:crypto.randomUUID(),p_phone:phone,p_phone_id:phoneId,p_text:text,p_at:new Date().toISOString()});
   const job=await rpc("claim_whatsapp_attendance",{p_receipt:false}) as {id:string;lease_token:string};assert.ok(job);
   const ambiguous=await previewWhatsAppAttendance(db,owner,"owner",input,undefined,new AbortController().signal,undefined,job.id);
   assert.equal(ambiguous.eventId,null);assert.equal(ambiguous.events.length,2);assert.equal(ambiguous.proposalId,undefined);
   assert.equal(await rpc("prepare_whatsapp_event_selection",{p_inbox:job.id,p_lease:job.lease_token,p_extracted:input,p_preview:ambiguous,p_parts:eventSelectionParts(ambiguous),p_ids:ambiguous.events.map(e=>e.id)}),true);
   const selectionReceipt=(await pg.query<{id:string}>("select id from whatsapp_attendance_receipts where inbox_id=$1 and message_payload->>'policy'='attendance_event_selection_v1'",[job.id])).rows[0];
   const selectionLease=crypto.randomUUID();await pg.query("update whatsapp_attendance_receipts set status='processing',lease_token=$1,lease_until=now()+interval '1 minute' where id=$2",[selectionLease,selectionReceipt.id]);
   assert.equal(await rpc("ack_whatsapp_attendance_receipt",{p_receipt:selectionReceipt.id,p_lease:selectionLease,p_provider:crypto.randomUUID(),p_final:true,p_next_index:1}),true);
   const choice=(await pg.query<{token:string}>("select preview->'eventSelection'->>'token' token from whatsapp_attendance_inbox where id=$1",[job.id])).rows[0];
   assert.equal(await rpc("receive_whatsapp_event_selection",{p_message_id:crypto.randomUUID(),p_phone:phone,p_phone_id:phoneId,p_text:"",p_at:new Date().toISOString(),p_inbox:job.id,p_token:choice.token,p_event:event}),true);
   const selected=await rpc("claim_whatsapp_attendance",{p_receipt:false}) as {id:string;lease_token:string};
   const p=await previewWhatsAppAttendance(db,owner,"owner",input,{eventId:event,rows:[]},new AbortController().signal,undefined,selected.id);assert.ok(p.proposalId);assert.equal(p.rows[0].openingRate,65);
   assert.equal(await rpc("complete_whatsapp_attendance_analysis",{p_inbox:selected.id,p_lease:selected.lease_token,p_extracted:input,p_preview:p,p_parts:attendanceSummary(p)}),true);
   // Acknowledge only the summary transport locally: no network or WhatsApp send.
   const receipt=(await pg.query<{id:string}>("select id from whatsapp_attendance_receipts where inbox_id=$1 and kind='summary'",[job.id])).rows[0];
   const lease=crypto.randomUUID();await pg.query("update whatsapp_attendance_receipts set status='processing',lease_token=$1,lease_until=now()+interval '1 minute' where id=$2",[lease,receipt.id]);
   const provider=crypto.randomUUID();assert.equal(await rpc("ack_whatsapp_opening_receipt",{p_receipt:receipt.id,p_lease:lease,p_provider:provider,p_final:true,p_next_index:1}),true);
   const q=(await pg.query<{confirmation_token:string}>("select confirmation_token from whatsapp_attendance_inbox where id=$1",[job.id])).rows[0];
   if(action==="expired")await pg.query("update whatsapp_attendance_inbox set confirmation_expires_at=now()-interval '1 minute' where id=$1",[job.id]);
   const message=crypto.randomUUID();const args={p_message_id:message,p_phone:phone,p_phone_id:phoneId,p_inbox:job.id,p_token:q.confirmation_token,p_decision:action==="cancel"?"cancel":"confirm",p_at:new Date().toISOString(),p_reply_to:provider};
   assert.equal(await rpc("receive_whatsapp_attendance_button",args),true);assert.equal(await rpc("receive_whatsapp_attendance_button",args),true);
   const d=await rpc("claim_whatsapp_opening_decision",{}) as {id:string;lease_token:string};assert.ok(d);
   const result=await rpc("execute_whatsapp_opening_decision",{p_id:d.id,p_lease:d.lease_token}) as {status:string};
   assert.equal(result.status,action==="cancel"?"cancelled":action==="expired"?"expired":"succeeded");
   const saved=(await pg.query<{hourly_rate:string}>("select hourly_rate from event_assignments where employee_id=$1",[employee])).rows;
   assert.equal(saved.length,action==="confirm"?1:0);if(saved.length)assert.equal(Number(saved[0].hourly_rate),65);
  }
 }finally{await pg.close();}
});

test('035 readiness guards: Production executor, strict legacy hashes, catalog failures and atomic installation',async()=>{
 const f=await aiFixture(true,false,'production');const {pg}=f;
 await pg.exec('grant select on employees,profiles to service_role;grant select,insert,update on event_assignments to service_role;grant insert on ai_action_audit to service_role');
 const digest="md5(btrim(replace(prosrc,chr(13),''),chr(32)||chr(9)||chr(10)))";
 const allPass=async()=>{await pg.exec('begin read only');try{const r=await pg.query<{status:string}>(preflight);assert.equal(r.rows.length,223);assert.ok(r.rows.every(x=>x.status==='PASS'));}finally{await pg.exec('rollback');}};
 try{
  await allPass();
  const merged=readFileSync('src/lib/whatsapp/fixtures/opening-decision-production-upgrade.sql','utf8');await pg.exec(merged);
  assert.equal((await pg.query<{h:string}>(`select ${digest} h from pg_proc where oid='execute_whatsapp_attendance_decision(uuid,uuid)'::regprocedure`)).rows[0].h,'5d9bf12e466a315d6d9be24cfa9cde0f');
  // 022 claim is the manually diagnosed Production version; only its definition is loaded.
  const claim022=readFileSync('supabase/migrations/022_whatsapp_attendance_bot.sql','utf8').match(/create or replace function public.claim_whatsapp_attendance_decision\(\)[\s\S]*?\$\$;/)![0];
  await pg.exec(claim022);await allPass();
  for(const signature of ['claim_whatsapp_attendance(boolean)','claim_whatsapp_attendance_decision()','execute_whatsapp_attendance_decision(uuid,uuid)','ack_whatsapp_attendance_receipt(uuid,uuid,text,boolean,integer)']){
   const r=(await pg.query<{definition:string;body:string}>('select pg_get_functiondef(oid) definition,prosrc body from pg_proc where oid=to_regprocedure($1)',[signature])).rows[0];
   await pg.exec('begin');await pg.exec(r.definition.replace(r.body,r.body+'\n-- unrecognized guard regression\n'));
   const rows=(await pg.query<{check_name:string;status:string}>(preflight)).rows;assert.equal(rows.find(x=>x.check_name==='legacy_interface.public.'+signature)?.status,'FAIL');
   await assert.rejects(pg.exec(migration),/Opening preflight failed/);await pg.exec('rollback');
   assert.equal((await pg.query<{v:unknown}>("select to_regclass('public.whatsapp_opening_control') v")).rows[0].v,null);
  }
  for(const mutation of ["alter table whatsapp_attendance_receipts rename column part_index to missing_part_index","revoke update on whatsapp_attendance_decisions from service_role","alter table whatsapp_attendance_decisions drop constraint whatsapp_attendance_decisions_decision_check","drop index whatsapp_attendance_receipts_dedupe_idx"]){
   await pg.exec('begin');await pg.exec(mutation);
   assert.ok((await pg.query<{status:string}>(preflight)).rows.some(x=>x.status==='FAIL'));
   await assert.rejects(pg.exec(migration),/Opening preflight failed/);await pg.exec('rollback');
  }
  await allPass();await pg.exec(migration);
  assert.equal((await pg.query<{enabled:boolean}>('select enabled from whatsapp_opening_control')).rows[0].enabled,false);
  const installed=await pg.query<{status:string}>(verify);assert.equal(installed.rows.length,212);assert.ok(installed.rows.every(x=>x.status==='PASS'));
  await pg.exec(migration);assert.ok((await pg.query<{status:string}>(verify)).rows.every(x=>x.status==='PASS'));
 }finally{await pg.close();}
});

test('035 supports exact Production register body without changing ordinary reuse; opening pay and source-specific rollback',async()=>{
 const f=await aiFixture(true,false,'production');const {pg,rpc,owner,employee,event}=f;
 await pg.exec('grant select on employees,profiles to service_role;grant select,insert,update on event_assignments to service_role;grant insert on ai_action_audit to service_role');
 const source=readFileSync('src/lib/whatsapp/fixtures/opening-register-production.sql','utf8');
 const digest="md5(btrim(replace(prosrc,chr(13),''),chr(32)||chr(9)||chr(10)))";
 const hash=async()=>(await pg.query<{h:string}>(`select ${digest} h from pg_proc where oid='register_ai_attendance(uuid,text,uuid,jsonb,jsonb,text,boolean)'::regprocedure`)).rows[0].h;
 try{
  await pg.exec(source);assert.equal(await hash(),'2506ca86b4e327937182a74099363aeb');
  await pg.exec('delete from event_assignments;update employees set default_hourly_rate=50');
  const regular=[{employee_id:employee,work_start:'2026-01-01T14:00:00Z',work_end:'2026-01-01T20:00:00Z',minutes:360,note:null}];
  const snapshot=()=>rpc('ai_attendance_snapshot',{p_event:event,p_employees:[employee]});
  const register=(payload:unknown,expected:unknown,fingerprint:string,allow=true)=>rpc('register_ai_attendance',{p_actor:owner,p_role:'owner',p_event:event,p_payload:payload,p_expected:expected,p_fingerprint:fingerprint,p_allow_new:allow}) as Promise<{id:string}>;
  const expected=await snapshot(),fingerprint=crypto.randomUUID();const old=await register(regular,expected,fingerprint);
  assert.equal((await register(regular,expected,fingerprint,false)).id,old.id);
  const original=(await pg.query<{prosrc:string;proacl:unknown;proowner:number;proconfig:unknown}>("select prosrc,proacl,proowner,proconfig from pg_proc where oid='register_ai_attendance(uuid,text,uuid,jsonb,jsonb,text,boolean)'::regprocedure")).rows[0];
  // Unknown variants still stop atomically, including the Production branch.
  const definition=(await pg.query<{d:string}>("select pg_get_functiondef('register_ai_attendance(uuid,text,uuid,jsonb,jsonb,text,boolean)'::regprocedure) d")).rows[0].d;
  await pg.exec(definition.replace('Too many previews','Unrecognized quota behavior'));
  await assert.rejects(pg.exec(migration),/Opening preflight failed/);await pg.exec('rollback');await pg.exec(source);
  await pg.exec('begin read only');assert.ok((await pg.query<{status:string}>(preflight)).rows.every(x=>x.status==='PASS'));await pg.exec('rollback');
  await pg.exec(migration);assert.equal(await hash(),'789275960c1f857292d6e4e2c0543958');
  assert.ok((await pg.query<{status:string}>(verify)).rows.every(x=>x.status==='PASS'));
  const metadata=(await pg.query<{proacl:unknown;proowner:number;proconfig:unknown}>("select proacl,proowner,proconfig from pg_proc where oid='register_ai_attendance(uuid,text,uuid,jsonb,jsonb,text,boolean)'::regprocedure")).rows[0];
  assert.deepEqual(metadata,{proacl:original.proacl,proowner:original.proowner,proconfig:original.proconfig});
  assert.equal((await register(regular,expected,fingerprint,false)).id,old.id);
  assert.equal((await rpc('confirm_ai_attendance',{p_actor:owner,p_proposal:old.id}) as {status:string}).status,'succeeded');
  await pg.exec("update event_assignments set work_end=work_end+interval '1 hour'");
  assert.equal((await register(regular,expected,fingerprint)).id,old.id); // Production reuses succeeded regardless of saved clocks.
  await pg.exec('delete from ai_attendance_audit;delete from ai_attendance_imports;delete from event_assignments');
  const opening=[{...regular[0],opening:true,opening_rate:55}];
  await assert.rejects(register(opening,await snapshot(),crypto.randomUUID()),/Opening upgrade changed/);
  await rpc('set_whatsapp_opening_control',{p_actor:owner,p_enabled:true});
  const pay=await register(opening,await snapshot(),crypto.randomUUID());
  assert.equal((await pg.query<{n:number}>('select count(*)::int n from event_assignments')).rows[0].n,0);
  await assert.rejects(pg.exec(rollback),/Resolve pending opening/);await pg.exec('rollback');
  assert.equal((await rpc('confirm_ai_attendance',{p_actor:owner,p_proposal:pay.id}) as {status:string}).status,'succeeded');
  assert.equal((await rpc('confirm_ai_attendance',{p_actor:owner,p_proposal:pay.id}) as {replayed:boolean}).replayed,true);
  assert.equal(Number((await pg.query<{hourly_rate:string}>('select hourly_rate from event_assignments')).rows[0].hourly_rate),55);
  assert.equal(await rpc('attendance_opening_applied',{p_event:event,p_employee:employee}),true);
  await pg.exec(migration);assert.equal(await hash(),'789275960c1f857292d6e4e2c0543958');
  await pg.exec(rollback);assert.equal(await hash(),'2506ca86b4e327937182a74099363aeb');
  assert.equal(Number((await pg.query<{hourly_rate:string}>('select hourly_rate from event_assignments')).rows[0].hourly_rate),55);
  assert.equal(Number((await pg.query<{default_hourly_rate:string}>('select default_hourly_rate from employees')).rows[0].default_hourly_rate),50);
 }finally{await pg.close();}
});
