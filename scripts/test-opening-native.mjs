// Real independent PostgreSQL sessions. This runner can only address the
// disposable loopback cluster at 127.0.0.1:55435, never a configured Supabase URL.
import {spawn} from 'node:child_process';
import {readFileSync,writeFileSync,mkdirSync,existsSync} from 'node:fs';
import {resolve} from 'node:path';
import assert from 'node:assert/strict';
import {randomUUID} from 'node:crypto';
import {processAttendanceReceipt} from '../src/lib/whatsapp/attendance-worker.ts';
const base=resolve('test-results/postgres-native'),psql=resolve(base,'pgsql/bin/psql.exe');
if(!existsSync(psql))throw Error('Portable PostgreSQL unavailable; no PGlite substitution');
const managerRelease=process.env.OPENING_NATIVE_036==='1';
const protocolOnly=process.env.OPENING_NATIVE_PROTOCOL_ONLY==='1';
const database='opening_native_'+Date.now();const results=[];
const outdir=resolve('test-results/native-opening');mkdirSync(outdir,{recursive:true});
const owner='11111111-1111-4111-8111-111111111111',employee='22222222-2222-4222-8222-222222222222',event='33333333-3333-4333-8333-333333333333',venue='44444444-4444-4444-8444-444444444444';
function query(sql,app='opening_observer',db=database){return new Promise((done,reject)=>{
 const env={...process.env,PGHOST:'127.0.0.1',PGHOSTADDR:'127.0.0.1',PGPORT:'55435',PGUSER:'postgres',PGSSLMODE:'disable',PGAPPNAME:app,PGCLIENTENCODING:'UTF8',PGCONNECT_TIMEOUT:'5'};
 delete env.PGSERVICE;delete env.PGSERVICEFILE;delete env.PGPASSWORD;
 const child=spawn(psql,['-X','-h','127.0.0.1','-p','55435','-U','postgres','-d',db,'-v','ON_ERROR_STOP=1','-qAt'],{windowsHide:true,env});
 let stdout='',stderr='';child.stdout.on('data',b=>stdout+=b);child.stderr.on('data',b=>stderr+=b);child.on('error',reject);child.on('close',code=>done({code,stdout,stderr,json:stdout.split(/\r?\n/).filter(l=>l.startsWith('{')).map(l=>JSON.parse(l))}));child.stdin.end(sql);
});}
async function ok(sql,app){const r=await query(sql,app);if(r.code!==0)throw Error(r.stderr);return r;}
async function scalar(sql){return (await ok('select json_build_object(\'v\',('+sql+'));')).json[0].v;}
async function wait(app,eventType){for(let i=0;i<90;i++){
 if(await scalar(`select exists(select 1 from pg_stat_activity where datname='${database}' and application_name='${app}' and ${eventType==='sleep'?"wait_event='PgSleep'":"wait_event_type='Lock'"})`))return;
 await new Promise(r=>setTimeout(r,20));
 }throw Error('Did not observe real '+eventType+' for '+app);}
const qlit=s=>"'"+s.replaceAll("'","''")+"'";
const payload=note=>`jsonb_build_array(jsonb_build_object('employee_id','${employee}','work_start','2026-11-12T14:00:00Z','work_end','2026-11-13T00:00:00Z','minutes',600,'note',${qlit(note)},'opening',true,'opening_rate',55))`;
const registerSql=note=>`select register_ai_attendance('${owner}','owner','${event}',${payload(note)},ai_attendance_snapshot('${event}',array['${employee}']::uuid[]),'${randomUUID()}',true)`;
async function prepare(note='native'){return (await scalar(registerSql(note))).id;}
const confirm=id=>`confirm_ai_attendance('${owner}','${id}')`;
const reset=()=>ok(`delete from ai_attendance_audit;delete from ai_attendance_imports;delete from event_assignments;update employees set default_hourly_rate=50;update profiles set role='owner';`);
const stats=()=>scalar(`select jsonb_build_object('assignments',(select count(*) from event_assignments),'audits',(select count(*) from ai_attendance_audit),'rate',(select hourly_rate from event_assignments where employee_id='${employee}'))`);
const migration=readFileSync('supabase/migrations/035_whatsapp_opening_shift_pay.sql','utf8');
const rollback=readFileSync('docs/sql/035-opening-rollback.sql','utf8');
const initial=await query(`create database ${database}`,'opening_create','postgres');assert.equal(initial.code,0,initial.stderr);
try{
 const fixture=readFileSync('src/lib/whatsapp/ai-db-fixture.ts','utf8');
 const bootstrap=fixture.match(/await pg\.exec\(`([\s\S]*?)`\);/)[1].replace(/create role (anon|authenticated|service_role)( bypassrls)?;/g,(_all,role,attributes='')=>`do $$begin if not exists(select 1 from pg_roles where rolname='${role}') then create role ${role}${attributes};end if;end;$$;`);
 await ok(bootstrap);
 const migrations=JSON.parse(fixture.match(/for\(const file of (\[[^\]]+\])\)/)[1].replaceAll("'",'"'));
 for(const file of migrations)await ok(readFileSync('supabase/migrations/'+file+'.sql','utf8'));
 await ok(readFileSync('src/lib/whatsapp/fixtures/receive-attendance-production.sql','utf8'));
 await ok(readFileSync('supabase/migrations/034_whatsapp_ai_readonly.sql','utf8'));
 await ok(readFileSync('src/lib/whatsapp/fixtures/opening-register-production.sql','utf8'));
 await ok(readFileSync('src/lib/whatsapp/fixtures/opening-decision-production-upgrade.sql','utf8'));
 await ok(readFileSync('supabase/migrations/022_whatsapp_attendance_bot.sql','utf8').match(/create or replace function public.claim_whatsapp_attendance_decision\(\)[\s\S]*?\$\$;/)[0]);
 await ok(`insert into auth.users(id) values('${owner}');insert into profiles values('${owner}','owner');insert into employees values('${employee}','synthetic',true,50);insert into venues values('${venue}','synthetic');insert into events(id,event_date,start_time,event_type,venue_id,client_name,guest_count,price_per_guest,package_type,payer_type) values('${event}','2026-11-12','19:00','Wedding','${venue}','synthetic',100,20,'Basic','client');`);
 await ok(`select configure_whatsapp_attendance_sender('${owner}','972500000001','${owner}',true,false)`);
 const ctx={ok,query,scalar,wait,owner,event,employee,prepare,results,registerSql};
 const protocolTests=protocolOnly?await import('./opening-native-protocol-cases.mjs'):null;
 const pending=protocolTests?await protocolTests.beforeInstall(ctx):null;
 await ok("grant select on employees,profiles to service_role;grant select,insert,update on event_assignments to service_role;grant insert on ai_action_audit to service_role;");await ok(migration);if(!protocolOnly)await ok(`select set_whatsapp_opening_control('${owner}',true)`);
 const server=await scalar('select json_build_object(\'version\',version(),\'address\',inet_server_addr(),\'port\',inet_server_port())');
 assert.equal(server.address,'127.0.0.1');assert.equal(server.port,55435);
 results.push({case:'server',...server});
 if(managerRelease){await (await import('./opening-native-manager-cases.mjs')).run(ctx);}
 else if(protocolOnly){await protocolTests.run(ctx,pending);}else{
 let p=await prepare();
 const a=query(`begin;select json_build_object('pid',pg_backend_pid(),'result',${confirm(p)});select pg_sleep(1);commit;`,'dup_A');await wait('dup_A','sleep');
 const b=query(`select json_build_object('pid',pg_backend_pid(),'result',${confirm(p)});`,'dup_B');await wait('dup_B','lock');
 const duplicate=await Promise.all([a,b]);assert.ok(duplicate.every(r=>r.code===0));assert.notEqual(duplicate[0].json[0].pid,duplicate[1].json[0].pid);assert.equal(duplicate[1].json[0].result.replayed,true);assert.deepEqual(await stats(),{assignments:1,audits:1,rate:55});
 results.push({case:'duplicate_confirm',status:'PASS',observedLock:true,pids:duplicate.map(r=>r.json[0].pid),...await stats()});
 await reset();const p1=await prepare('one'),p2=await prepare('two');
 const c=query(`begin;select ${confirm(p1)};select pg_sleep(1);commit;`,'overlap_A');await wait('overlap_A','sleep');const d=query(`select ${confirm(p2)};`,'overlap_B');await wait('overlap_B','lock');const overlap=await Promise.all([c,d]);assert.equal(overlap[1].json[0].status,'stale');
 results.push({case:'overlapping_reports',status:'PASS',observedLock:true,...await stats()});
 await reset();p=await prepare();
 const e=query(`begin;update employees set default_hourly_rate=60;select pg_sleep(1);commit;`,'wage_A');await wait('wage_A','sleep');const g=query(`select ${confirm(p)};`,'wage_B');await wait('wage_B','lock');const wage=await Promise.all([e,g]);assert.equal(wage[1].json[0].status,'stale');assert.equal((await stats()).assignments,0);
 results.push({case:'default_wage_changes_during_confirm',status:'PASS',observedLock:true,...await stats()});
 await reset();await ok(`insert into event_assignments(event_id,employee_id,event_role,role,is_manager,pay_type,hourly_rate) values('${event}','${employee}','bartender','bartender',false,'hourly',50);`);p=await prepare();
 const changed=query(`begin;update event_assignments set hourly_rate=80,notes='concurrent custom wage';select pg_sleep(1);commit;`,'shift_A');await wait('shift_A','sleep');const verifying=query(`select ${confirm(p)};`,'shift_B');await wait('shift_B','lock');const shift=await Promise.all([changed,verifying]);assert.equal(shift[1].json[0].status,'stale');assert.equal((await stats()).rate,80);assert.equal((await stats()).audits,0);
 results.push({case:'shift_changes_during_confirm',status:'PASS',observedLock:true,...await stats()});
 await reset();p=await prepare();
 const activeRollback=await query(rollback,'active_rollback');assert.notEqual(activeRollback.code,0);assert.match(activeRollback.stderr,/Resolve pending opening/);
 results.push({case:'rollback_refuses_active_approval',status:'PASS'});
 const h=query(`begin;select ${confirm(p)};select pg_sleep(1);commit;`,'confirm_A');await wait('confirm_A','sleep');const j=query(rollback,'rollback_B');await wait('rollback_B','lock');const recovery=await Promise.all([h,j]);assert.ok(recovery.every(r=>r.code===0),recovery[1].stderr);assert.equal((await stats()).rate,55);
 results.push({case:'rollback_waits_for_confirm',status:'PASS',observedLock:true,...await stats()});
 await ok(migration);await ok(`select set_whatsapp_opening_control('${owner}',true)`);await reset();
 const pause=rollback.replace("select pg_advisory_xact_lock(hashtextextended('tayo.opening.upgrade',0));",s=>s+'\nselect pg_sleep(1);');
 const k=query(pause,'rollback_A');await wait('rollback_A','sleep');const l=query(registerSql('racing'),'register_B');await wait('register_B','lock');const reversed=await Promise.all([k,l]);assert.equal(reversed[0].code,0);assert.notEqual(reversed[1].code,0);assert.match(reversed[1].stderr,/Opening upgrade changed/);assert.equal(await scalar('select count(*) from ai_attendance_imports'),0);
 results.push({case:'new_preview_waits_for_rollback_then_is_rejected',status:'PASS',observedLock:true});
 await ok(migration);await ok(`select set_whatsapp_opening_control('${owner}',true)`);await reset();p=await prepare();const other='55555555-5555-4555-8555-555555555555';
 await ok(`insert into employees values('${other}','synthetic second',true,50);update ai_attendance_imports set expected=ai_attendance_snapshot('${event}',array['${employee}','${other}']::uuid[]),payload=payload||jsonb_build_array(jsonb_build_object('employee_id','${other}','work_start','2026-11-12T14:00:00Z','work_end',null)) where id='${p}';`);
 const failed=await query(`select ${confirm(p)};`);assert.notEqual(failed.code,0);assert.match(failed.stderr,/Invalid times/);assert.equal((await stats()).assignments,0);assert.equal((await stats()).audits,0);
 results.push({case:'late_row_failure',status:'PASS',...await stats()});
 await reset();p=await prepare();
 const authWriter=query(`begin;update auth.users set banned_until=now()+interval '1 day' where id='${owner}';select pg_sleep(1);commit;`,'ban_A');await wait('ban_A','sleep');
 const payWaiting=query(`select ${confirm(p)};`,'ban_B');await wait('ban_B','lock');const banRace=await Promise.all([authWriter,payWaiting]);assert.notEqual(banRace[1].code,0);assert.match(banRace[1].stderr,/OPENING_DISABLED_OR_REVOKED/);assert.equal((await stats()).assignments,0);
 await ok('update auth.users set banned_until=null');results.push({case:'Auth_ban_during_pay_approval',status:'PASS',observedLock:true,...await stats()});
 // Regression: revoke the role through a real independent connection, in a
 // separate native connection after its first permission read and before send.
 let sends=0;const job={attempts:1,id:'fake',inbox_id:'fake',lease_token:'fake',kind:'summary',phone:'972500000001',message_payload:{requires_payroll_access:true,policy:'buttons_attendance_v2',parts:['private salary'],buttons:[{id:'b',title:'confirm'}]}};
 const transport={rpc(name){return{abortSignal:async()=>{if(name.includes('claim'))return{data:job,error:null};if(name.includes('authorize'))return{data:await scalar(`select opening_actor_active('${owner}','972500000001',true) and opening_enabled()`),error:null};if(name.includes('window')){const tx=query(`begin;update profiles set role='manager' where id='${owner}';select pg_sleep(0.4);commit;`,'revoke_A');await wait('revoke_A','sleep');await tx;return{data:new Date().toISOString(),error:null};}return{data:true,error:null};}};},from(table){const chain={select:()=>chain,eq:()=>chain,update:()=>chain,single:async()=>({data:table==='profiles'?{role:await scalar(`select role from profiles where id='${owner}'`)}:table==='whatsapp_attendance_senders'?{enabled:true,user_id:owner}:{actor_id:owner,status:'review',report_type:'attendance',preview:{rows:[{openingRate:55}]}},error:null}),then:resolve=>resolve({error:null})};return chain;}};
 await processAttendanceReceipt(transport,async()=>{sends++;return 'synthetic-send';},new AbortController().signal,false);
 results.push({case:'permission_revoked_after_read_before_send',status:sends===0?'PASS':'FAIL',sendCallbacks:sends,roleAtSend:await scalar(`select role from profiles where id='${owner}'`),note:'Fake transport only, no network send'});
 await ok(`update profiles set role='owner';update auth.users set banned_until=now()+interval '1 day' where id='${owner}';`);
 let bannedSends=0;
 const bannedTransport={...transport,rpc(name,...args){if(name.includes('window'))return{abortSignal:async()=>({data:new Date().toISOString(),error:null})};return transport.rpc(name,...args);}};
 await processAttendanceReceipt(bannedTransport,async()=>{bannedSends++;return 'synthetic-banned';},new AbortController().signal,false);
 results.push({case:'auth_banned_user_payroll_send',status:bannedSends===0?'PASS':'FAIL',sendCallbacks:bannedSends,note:'Auth ban is real local test data; Meta transport is fake'});
}
}finally{
 writeFileSync(resolve(outdir,managerRelease?'036-results.json':protocolOnly?'protocol-results.json':'results.json'),JSON.stringify({database,results},null,2)+'\n');
 console.log(JSON.stringify({database,results},null,2));
}
if(results.some(r=>r.status==='FAIL'))process.exitCode=1;
