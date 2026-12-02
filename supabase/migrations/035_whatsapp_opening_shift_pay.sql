-- Opening shift: no columns, no backfill, no AI fallback changes. One atomic installation.
begin;
set local lock_timeout='3s';
set local statement_timeout='30s';
do $preflight$ declare failures text;begin
 select string_agg(check_name,', ') into failures from (select 'register_ai_attendance'::text check_name,
 case when p.oid is not null and not p.prosecdef and not p.proretset and p.prorettype='jsonb'::regtype and p.prolang=(select oid from pg_language where lanname='plpgsql') and p.provolatile='v' and pg_get_userbyid(p.proowner)='postgres'
    and has_function_privilege('service_role',p.oid,'EXECUTE')
    and not has_function_privilege('anon',p.oid,'EXECUTE') and not has_function_privilege('authenticated',p.oid,'EXECUTE')
    and not exists(select 1 from aclexplode(coalesce(p.proacl,acldefault('f',p.proowner))) acl where acl.grantee not in (p.proowner,'service_role'::regrole) and acl.privilege_type='EXECUTE') and p.proconfig=ARRAY['search_path=""','statement_timeout=8s']::text[] and md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10))) in ('1c0711fc87404751e3f6c4c9e1db8d1a','af79664ef92713c966756a46847dab63','2506ca86b4e327937182a74099363aeb','789275960c1f857292d6e4e2c0543958') and (select count(*) from pg_proc q where q.pronamespace='public'::regnamespace and q.proname='register_ai_attendance')=1 then 'PASS' else 'FAIL' end status,
 jsonb_build_object('signature','public.register_ai_attendance(uuid,text,uuid,jsonb,jsonb,text,boolean)','body_md5',md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10))),'owner',pg_get_userbyid(p.proowner),'config',p.proconfig)::text details
 from (select 1) seed left join pg_proc p on p.oid=to_regprocedure('public.register_ai_attendance(uuid,text,uuid,jsonb,jsonb,text,boolean)')
union all
select 'confirm_ai_attendance'::text check_name,
 case when p.oid is not null and not p.prosecdef and not p.proretset and p.prorettype='jsonb'::regtype and p.prolang=(select oid from pg_language where lanname='plpgsql') and p.provolatile='v' and pg_get_userbyid(p.proowner)='postgres'
    and has_function_privilege('service_role',p.oid,'EXECUTE')
    and not has_function_privilege('anon',p.oid,'EXECUTE') and not has_function_privilege('authenticated',p.oid,'EXECUTE')
    and not exists(select 1 from aclexplode(coalesce(p.proacl,acldefault('f',p.proowner))) acl where acl.grantee not in (p.proowner,'service_role'::regrole) and acl.privilege_type='EXECUTE') and p.proconfig=ARRAY['search_path=""','statement_timeout=12s']::text[] and md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10))) in ('79060efacca695d7f86f90ba751ac628','809732adf8ca6aefcf7d7734e1af8cd1') and (select count(*) from pg_proc q where q.pronamespace='public'::regnamespace and q.proname='confirm_ai_attendance')=1 then 'PASS' else 'FAIL' end status,
 jsonb_build_object('signature','public.confirm_ai_attendance(uuid,uuid)','body_md5',md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10))),'owner',pg_get_userbyid(p.proowner),'config',p.proconfig)::text details
 from (select 1) seed left join pg_proc p on p.oid=to_regprocedure('public.confirm_ai_attendance(uuid,uuid)')
union all
select 'column.'||c.t||'.'||c.n,case when a.attname is not null and format_type(a.atttypid,a.atttypmod)=c.typ then 'PASS' else 'FAIL' end,coalesce(format_type(a.atttypid,a.atttypmod),'missing') from (values ('employees','default_hourly_rate','numeric(10,2)'),('event_assignments','hourly_rate','numeric(10,2)'),('event_assignments','pay_type','text'),('event_assignments','fixed_pay','numeric(10,2)'),('ai_attendance_audit','after_values','jsonb'),('ai_attendance_imports','payload','jsonb')) c(t,n,typ) left join pg_attribute a on a.attrelid=to_regclass('public.'||c.t) and a.attname=c.n and not a.attisdropped
union all
select 'dependency.'||signature,case when to_regprocedure(signature) is not null then 'PASS' else 'FAIL' end,'Existing API preserved' from (values ('public.ai_attendance_snapshot(uuid,uuid[])'),('public.bind_whatsapp_attendance_proposal(uuid,uuid,uuid)'),('public.prepare_whatsapp_event_selection(uuid,uuid,jsonb,jsonb,jsonb,uuid[])')) d(signature)
union all
select 'snapshot.definition',case when p.oid is not null and md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10)))='a57d6ccdeb202716f0393ca7d576b230' and not p.prosecdef and p.provolatile='s' and p.prorettype='jsonb'::regtype and p.proconfig=ARRAY['search_path=""']::text[] and pg_get_userbyid(p.proowner)='postgres' and has_function_privilege('service_role',p.oid,'EXECUTE') and not has_function_privilege('anon',p.oid,'EXECUTE') and not has_function_privilege('authenticated',p.oid,'EXECUTE') and not exists(select 1 from aclexplode(coalesce(p.proacl,acldefault('f',p.proowner))) a where a.grantee not in (p.proowner,'service_role'::regrole) and a.privilege_type='EXECUTE') then 'PASS' else 'FAIL' end,coalesce(md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10))),'missing') from (select 1) seed left join pg_proc p on p.oid=to_regprocedure('public.ai_attendance_snapshot(uuid,uuid[])')
union all
select 'bind_whatsapp_attendance_proposal.definition',case when p.oid is not null and md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10)))='c2c1202dc3e7c8029dfba1e2551c9e20' and not p.prosecdef and not p.proretset and p.provolatile='v' and p.prolang=(select oid from pg_language where lanname='plpgsql') and p.prorettype='jsonb'::regtype and p.proconfig=ARRAY['search_path=""']::text[] and pg_get_userbyid(p.proowner)='postgres' and has_function_privilege('service_role',p.oid,'EXECUTE') and not exists(select 1 from aclexplode(coalesce(p.proacl,acldefault('f',p.proowner))) a where a.grantee not in (p.proowner,'service_role'::regrole) and a.privilege_type='EXECUTE') and (select count(*) from pg_proc where pronamespace='public'::regnamespace and proname='bind_whatsapp_attendance_proposal')=1 then 'PASS' else 'FAIL' end,coalesce(md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10))),'missing') from (select 1) seed left join pg_proc p on p.oid=to_regprocedure('public.bind_whatsapp_attendance_proposal(uuid,uuid,uuid)')
union all
select 'prepare_whatsapp_event_selection.definition',case when p.oid is not null and md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10)))='181a4dc82380ade757882aff76a5d965' and not p.prosecdef and not p.proretset and p.provolatile='v' and p.prolang=(select oid from pg_language where lanname='plpgsql') and p.prorettype='boolean'::regtype and p.proconfig=ARRAY['search_path=""']::text[] and pg_get_userbyid(p.proowner)='postgres' and has_function_privilege('service_role',p.oid,'EXECUTE') and not exists(select 1 from aclexplode(coalesce(p.proacl,acldefault('f',p.proowner))) a where a.grantee not in (p.proowner,'service_role'::regrole) and a.privilege_type='EXECUTE') and (select count(*) from pg_proc where pronamespace='public'::regnamespace and proname='prepare_whatsapp_event_selection')=1 then 'PASS' else 'FAIL' end,coalesce(md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10))),'missing') from (select 1) seed left join pg_proc p on p.oid=to_regprocedure('public.prepare_whatsapp_event_selection(uuid,uuid,jsonb,jsonb,jsonb,uuid[])')
union all
select 'opening_proof',case when not exists(select 1 from pg_proc where pronamespace='public'::regnamespace and proname='attendance_opening_applied') then 'PASS' when (select count(*) from pg_proc where pronamespace='public'::regnamespace and proname='attendance_opening_applied')=1 and exists(select 1 from pg_proc p where oid=to_regprocedure('public.attendance_opening_applied(uuid,uuid)') and md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10)))='15e3b4f08a4af4d34f9d0b5bdee4eaed' and not p.prosecdef and p.provolatile='s' and p.prorettype='boolean'::regtype and not p.proretset and p.prolang=(select oid from pg_language where lanname='sql') and p.proconfig=ARRAY['search_path=""']::text[] and pg_get_userbyid(p.proowner)='postgres' and has_function_privilege('service_role',p.oid,'EXECUTE') and not has_function_privilege('anon',p.oid,'EXECUTE') and not has_function_privilege('authenticated',p.oid,'EXECUTE') and not exists(select 1 from aclexplode(coalesce(p.proacl,acldefault('f',p.proowner))) a where a.grantee=0 and a.privilege_type='EXECUTE')) then 'PASS' else 'FAIL' end,'Missing before installation is expected; an existing body must match exactly'
union all
select 'opening_auth_active',case when not exists(select 1 from pg_proc where pronamespace='public'::regnamespace and proname='opening_auth_active') then 'PASS' when (select count(*) from pg_proc where pronamespace='public'::regnamespace and proname='opening_auth_active')=1 and exists(select 1 from pg_proc p where oid=to_regprocedure('public.opening_auth_active(uuid,boolean)') and md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10)))='cc1268203d9b345e1f66d2b0072bed75' and p.prosecdef=true and not p.proretset and p.prolang=(select oid from pg_language where lanname='plpgsql') and p.provolatile='v' and p.prorettype='boolean'::regtype and p.proconfig=ARRAY['search_path=""']::text[] and pg_get_userbyid(p.proowner)='postgres' and has_function_privilege('service_role',p.oid,'EXECUTE') and not has_function_privilege('anon',p.oid,'EXECUTE') and not has_function_privilege('authenticated',p.oid,'EXECUTE') and not exists(select 1 from aclexplode(coalesce(p.proacl,acldefault('f',p.proowner))) a where a.grantee not in(p.proowner,'service_role'::regrole) and a.privilege_type='EXECUTE')) then 'PASS' else 'FAIL' end,'Exact reviewed protocol source or expected missing'
union all
select 'opening_actor_active',case when not exists(select 1 from pg_proc where pronamespace='public'::regnamespace and proname='opening_actor_active') then 'PASS' when (select count(*) from pg_proc where pronamespace='public'::regnamespace and proname='opening_actor_active')=1 and exists(select 1 from pg_proc p where oid=to_regprocedure('public.opening_actor_active(uuid,text,boolean)') and md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10)))='361dc2ef090b60f38b7e5c9e51af5681' and p.prosecdef=false and not p.proretset and p.prolang=(select oid from pg_language where lanname='sql') and p.provolatile='s' and p.prorettype='boolean'::regtype and p.proconfig=ARRAY['search_path=""']::text[] and pg_get_userbyid(p.proowner)='postgres' and has_function_privilege('service_role',p.oid,'EXECUTE') and not has_function_privilege('anon',p.oid,'EXECUTE') and not has_function_privilege('authenticated',p.oid,'EXECUTE') and not exists(select 1 from aclexplode(coalesce(p.proacl,acldefault('f',p.proowner))) a where a.grantee not in(p.proowner,'service_role'::regrole) and a.privilege_type='EXECUTE')) then 'PASS' else 'FAIL' end,'Exact reviewed protocol source or expected missing'
union all
select 'opening_enabled',case when not exists(select 1 from pg_proc where pronamespace='public'::regnamespace and proname='opening_enabled') then 'PASS' when (select count(*) from pg_proc where pronamespace='public'::regnamespace and proname='opening_enabled')=1 and exists(select 1 from pg_proc p where oid=to_regprocedure('public.opening_enabled()') and md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10)))='07b82747afc1890dae2e4d3f3ab275e0' and p.prosecdef=false and not p.proretset and p.prolang=(select oid from pg_language where lanname='sql') and p.provolatile='s' and p.prorettype='boolean'::regtype and p.proconfig=ARRAY['search_path=""']::text[] and pg_get_userbyid(p.proowner)='postgres' and has_function_privilege('service_role',p.oid,'EXECUTE') and not has_function_privilege('anon',p.oid,'EXECUTE') and not has_function_privilege('authenticated',p.oid,'EXECUTE') and not exists(select 1 from aclexplode(coalesce(p.proacl,acldefault('f',p.proowner))) a where a.grantee not in(p.proowner,'service_role'::regrole) and a.privilege_type='EXECUTE')) then 'PASS' else 'FAIL' end,'Exact reviewed protocol source or expected missing'
union all
select 'opening_report_protected',case when not exists(select 1 from pg_proc where pronamespace='public'::regnamespace and proname='opening_report_protected') then 'PASS' when (select count(*) from pg_proc where pronamespace='public'::regnamespace and proname='opening_report_protected')=1 and exists(select 1 from pg_proc p where oid=to_regprocedure('public.opening_report_protected(uuid)') and md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10)))='2a6cf2210758accebf14e4e78c47fefa' and p.prosecdef=false and not p.proretset and p.prolang=(select oid from pg_language where lanname='sql') and p.provolatile='s' and p.prorettype='boolean'::regtype and p.proconfig=ARRAY['search_path=""']::text[] and pg_get_userbyid(p.proowner)='postgres' and has_function_privilege('service_role',p.oid,'EXECUTE') and not has_function_privilege('anon',p.oid,'EXECUTE') and not has_function_privilege('authenticated',p.oid,'EXECUTE') and not exists(select 1 from aclexplode(coalesce(p.proacl,acldefault('f',p.proowner))) a where a.grantee not in(p.proowner,'service_role'::regrole) and a.privilege_type='EXECUTE')) then 'PASS' else 'FAIL' end,'Exact reviewed protocol source or expected missing'
union all
select 'opening_inbox_fence',case when not exists(select 1 from pg_proc where pronamespace='public'::regnamespace and proname='opening_inbox_fence') then 'PASS' when (select count(*) from pg_proc where pronamespace='public'::regnamespace and proname='opening_inbox_fence')=1 and exists(select 1 from pg_proc p where oid=to_regprocedure('public.opening_inbox_fence()') and md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10)))='9aabbda42c081ac295c070a6a755f1e1' and p.prosecdef=false and not p.proretset and p.prolang=(select oid from pg_language where lanname='plpgsql') and p.provolatile='v' and p.prorettype='trigger'::regtype and p.proconfig=ARRAY['search_path=""']::text[] and pg_get_userbyid(p.proowner)='postgres' and has_function_privilege('service_role',p.oid,'EXECUTE') and not has_function_privilege('anon',p.oid,'EXECUTE') and not has_function_privilege('authenticated',p.oid,'EXECUTE') and not exists(select 1 from aclexplode(coalesce(p.proacl,acldefault('f',p.proowner))) a where a.grantee not in(p.proowner,'service_role'::regrole) and a.privilege_type='EXECUTE')) then 'PASS' else 'FAIL' end,'Exact reviewed protocol source or expected missing'
union all
select 'opening_receipt_fence',case when not exists(select 1 from pg_proc where pronamespace='public'::regnamespace and proname='opening_receipt_fence') then 'PASS' when (select count(*) from pg_proc where pronamespace='public'::regnamespace and proname='opening_receipt_fence')=1 and exists(select 1 from pg_proc p where oid=to_regprocedure('public.opening_receipt_fence()') and md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10)))='e1c65f14148e4a8fb4f31780ac7a2bbe' and p.prosecdef=false and not p.proretset and p.prolang=(select oid from pg_language where lanname='plpgsql') and p.provolatile='v' and p.prorettype='trigger'::regtype and p.proconfig=ARRAY['search_path=""']::text[] and pg_get_userbyid(p.proowner)='postgres' and has_function_privilege('service_role',p.oid,'EXECUTE') and not has_function_privilege('anon',p.oid,'EXECUTE') and not has_function_privilege('authenticated',p.oid,'EXECUTE') and not exists(select 1 from aclexplode(coalesce(p.proacl,acldefault('f',p.proowner))) a where a.grantee not in(p.proowner,'service_role'::regrole) and a.privilege_type='EXECUTE')) then 'PASS' else 'FAIL' end,'Exact reviewed protocol source or expected missing'
union all
select 'opening_decision_fence',case when not exists(select 1 from pg_proc where pronamespace='public'::regnamespace and proname='opening_decision_fence') then 'PASS' when (select count(*) from pg_proc where pronamespace='public'::regnamespace and proname='opening_decision_fence')=1 and exists(select 1 from pg_proc p where oid=to_regprocedure('public.opening_decision_fence()') and md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10)))='bd773c4b24c47015df844b0a91768cd3' and p.prosecdef=false and not p.proretset and p.prolang=(select oid from pg_language where lanname='plpgsql') and p.provolatile='v' and p.prorettype='trigger'::regtype and p.proconfig=ARRAY['search_path=""']::text[] and pg_get_userbyid(p.proowner)='postgres' and has_function_privilege('service_role',p.oid,'EXECUTE') and not has_function_privilege('anon',p.oid,'EXECUTE') and not has_function_privilege('authenticated',p.oid,'EXECUTE') and not exists(select 1 from aclexplode(coalesce(p.proacl,acldefault('f',p.proowner))) a where a.grantee not in(p.proowner,'service_role'::regrole) and a.privilege_type='EXECUTE')) then 'PASS' else 'FAIL' end,'Exact reviewed protocol source or expected missing'
union all
select 'opening_decision_seal',case when not exists(select 1 from pg_proc where pronamespace='public'::regnamespace and proname='opening_decision_seal') then 'PASS' when (select count(*) from pg_proc where pronamespace='public'::regnamespace and proname='opening_decision_seal')=1 and exists(select 1 from pg_proc p where oid=to_regprocedure('public.opening_decision_seal()') and md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10)))='3eb0348f93d2003fe3d82c13bc26c9bf' and p.prosecdef=false and not p.proretset and p.prolang=(select oid from pg_language where lanname='plpgsql') and p.provolatile='v' and p.prorettype='trigger'::regtype and p.proconfig=ARRAY['search_path=""']::text[] and pg_get_userbyid(p.proowner)='postgres' and has_function_privilege('service_role',p.oid,'EXECUTE') and not has_function_privilege('anon',p.oid,'EXECUTE') and not has_function_privilege('authenticated',p.oid,'EXECUTE') and not exists(select 1 from aclexplode(coalesce(p.proacl,acldefault('f',p.proowner))) a where a.grantee not in(p.proowner,'service_role'::regrole) and a.privilege_type='EXECUTE')) then 'PASS' else 'FAIL' end,'Exact reviewed protocol source or expected missing'
union all
select 'opening_transport_failed',case when not exists(select 1 from pg_proc where pronamespace='public'::regnamespace and proname='opening_transport_failed') then 'PASS' when (select count(*) from pg_proc where pronamespace='public'::regnamespace and proname='opening_transport_failed')=1 and exists(select 1 from pg_proc p where oid=to_regprocedure('public.opening_transport_failed()') and md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10)))='a840e5b1cd5f9aefe264758a56a07089' and p.prosecdef=false and not p.proretset and p.prolang=(select oid from pg_language where lanname='plpgsql') and p.provolatile='v' and p.prorettype='trigger'::regtype and p.proconfig=ARRAY['search_path=""']::text[] and pg_get_userbyid(p.proowner)='postgres' and has_function_privilege('service_role',p.oid,'EXECUTE') and not has_function_privilege('anon',p.oid,'EXECUTE') and not has_function_privilege('authenticated',p.oid,'EXECUTE') and not exists(select 1 from aclexplode(coalesce(p.proacl,acldefault('f',p.proowner))) a where a.grantee not in(p.proowner,'service_role'::regrole) and a.privilege_type='EXECUTE')) then 'PASS' else 'FAIL' end,'Exact reviewed protocol source or expected missing'
union all
select 'claim_whatsapp_opening_receipt',case when not exists(select 1 from pg_proc where pronamespace='public'::regnamespace and proname='claim_whatsapp_opening_receipt') then 'PASS' when (select count(*) from pg_proc where pronamespace='public'::regnamespace and proname='claim_whatsapp_opening_receipt')=1 and exists(select 1 from pg_proc p where oid=to_regprocedure('public.claim_whatsapp_opening_receipt()') and md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10)))='b8da9ba696f44b96c4ae48516072a491' and p.prosecdef=false and not p.proretset and p.prolang=(select oid from pg_language where lanname='plpgsql') and p.provolatile='v' and p.prorettype='jsonb'::regtype and p.proconfig=ARRAY['search_path=""']::text[] and pg_get_userbyid(p.proowner)='postgres' and has_function_privilege('service_role',p.oid,'EXECUTE') and not has_function_privilege('anon',p.oid,'EXECUTE') and not has_function_privilege('authenticated',p.oid,'EXECUTE') and not exists(select 1 from aclexplode(coalesce(p.proacl,acldefault('f',p.proowner))) a where a.grantee not in(p.proowner,'service_role'::regrole) and a.privilege_type='EXECUTE')) then 'PASS' else 'FAIL' end,'Exact reviewed protocol source or expected missing'
union all
select 'authorize_whatsapp_opening_receipt',case when not exists(select 1 from pg_proc where pronamespace='public'::regnamespace and proname='authorize_whatsapp_opening_receipt') then 'PASS' when (select count(*) from pg_proc where pronamespace='public'::regnamespace and proname='authorize_whatsapp_opening_receipt')=1 and exists(select 1 from pg_proc p where oid=to_regprocedure('public.authorize_whatsapp_opening_receipt(uuid,uuid)') and md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10)))='e1b257a4e391b9985f9a55ba0d29ff77' and p.prosecdef=false and not p.proretset and p.prolang=(select oid from pg_language where lanname='sql') and p.provolatile='s' and p.prorettype='boolean'::regtype and p.proconfig=ARRAY['search_path=""']::text[] and pg_get_userbyid(p.proowner)='postgres' and has_function_privilege('service_role',p.oid,'EXECUTE') and not has_function_privilege('anon',p.oid,'EXECUTE') and not has_function_privilege('authenticated',p.oid,'EXECUTE') and not exists(select 1 from aclexplode(coalesce(p.proacl,acldefault('f',p.proowner))) a where a.grantee not in(p.proowner,'service_role'::regrole) and a.privilege_type='EXECUTE')) then 'PASS' else 'FAIL' end,'Exact reviewed protocol source or expected missing'
union all
select 'ack_whatsapp_opening_receipt',case when not exists(select 1 from pg_proc where pronamespace='public'::regnamespace and proname='ack_whatsapp_opening_receipt') then 'PASS' when (select count(*) from pg_proc where pronamespace='public'::regnamespace and proname='ack_whatsapp_opening_receipt')=1 and exists(select 1 from pg_proc p where oid=to_regprocedure('public.ack_whatsapp_opening_receipt(uuid,uuid,text,boolean,int)') and md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10)))='c2614ba9c648bba53e3ce5262828aebc' and p.prosecdef=false and not p.proretset and p.prolang=(select oid from pg_language where lanname='plpgsql') and p.provolatile='v' and p.prorettype='boolean'::regtype and p.proconfig=ARRAY['search_path=""']::text[] and pg_get_userbyid(p.proowner)='postgres' and has_function_privilege('service_role',p.oid,'EXECUTE') and not has_function_privilege('anon',p.oid,'EXECUTE') and not has_function_privilege('authenticated',p.oid,'EXECUTE') and not exists(select 1 from aclexplode(coalesce(p.proacl,acldefault('f',p.proowner))) a where a.grantee not in(p.proowner,'service_role'::regrole) and a.privilege_type='EXECUTE')) then 'PASS' else 'FAIL' end,'Exact reviewed protocol source or expected missing'
union all
select 'claim_whatsapp_opening_decision',case when not exists(select 1 from pg_proc where pronamespace='public'::regnamespace and proname='claim_whatsapp_opening_decision') then 'PASS' when (select count(*) from pg_proc where pronamespace='public'::regnamespace and proname='claim_whatsapp_opening_decision')=1 and exists(select 1 from pg_proc p where oid=to_regprocedure('public.claim_whatsapp_opening_decision()') and md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10)))='bef4a2b0453316119d4f6db0831ce741' and p.prosecdef=false and not p.proretset and p.prolang=(select oid from pg_language where lanname='plpgsql') and p.provolatile='v' and p.prorettype='jsonb'::regtype and p.proconfig=ARRAY['search_path=""']::text[] and pg_get_userbyid(p.proowner)='postgres' and has_function_privilege('service_role',p.oid,'EXECUTE') and not has_function_privilege('anon',p.oid,'EXECUTE') and not has_function_privilege('authenticated',p.oid,'EXECUTE') and not exists(select 1 from aclexplode(coalesce(p.proacl,acldefault('f',p.proowner))) a where a.grantee not in(p.proowner,'service_role'::regrole) and a.privilege_type='EXECUTE')) then 'PASS' else 'FAIL' end,'Exact reviewed protocol source or expected missing'
union all
select 'execute_whatsapp_opening_decision',case when not exists(select 1 from pg_proc where pronamespace='public'::regnamespace and proname='execute_whatsapp_opening_decision') then 'PASS' when (select count(*) from pg_proc where pronamespace='public'::regnamespace and proname='execute_whatsapp_opening_decision')=1 and exists(select 1 from pg_proc p where oid=to_regprocedure('public.execute_whatsapp_opening_decision(uuid,uuid)') and md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10)))='25b38687bb3f45a38153a9aa14d1d7e0' and p.prosecdef=false and not p.proretset and p.prolang=(select oid from pg_language where lanname='plpgsql') and p.provolatile='v' and p.prorettype='jsonb'::regtype and p.proconfig=ARRAY['search_path=""','statement_timeout=20s']::text[] and pg_get_userbyid(p.proowner)='postgres' and has_function_privilege('service_role',p.oid,'EXECUTE') and not has_function_privilege('anon',p.oid,'EXECUTE') and not has_function_privilege('authenticated',p.oid,'EXECUTE') and not exists(select 1 from aclexplode(coalesce(p.proacl,acldefault('f',p.proowner))) a where a.grantee not in(p.proowner,'service_role'::regrole) and a.privilege_type='EXECUTE')) then 'PASS' else 'FAIL' end,'Exact reviewed protocol source or expected missing'
union all
select 'set_whatsapp_opening_control',case when not exists(select 1 from pg_proc where pronamespace='public'::regnamespace and proname='set_whatsapp_opening_control') then 'PASS' when (select count(*) from pg_proc where pronamespace='public'::regnamespace and proname='set_whatsapp_opening_control')=1 and exists(select 1 from pg_proc p where oid=to_regprocedure('public.set_whatsapp_opening_control(uuid,boolean)') and md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10)))='068d9cea8475bbaf699abb65789dd33f' and p.prosecdef=false and not p.proretset and p.prolang=(select oid from pg_language where lanname='plpgsql') and p.provolatile='v' and p.prorettype='jsonb'::regtype and p.proconfig=ARRAY['search_path=""']::text[] and pg_get_userbyid(p.proowner)='postgres' and has_function_privilege('service_role',p.oid,'EXECUTE') and not has_function_privilege('anon',p.oid,'EXECUTE') and not has_function_privilege('authenticated',p.oid,'EXECUTE') and not exists(select 1 from aclexplode(coalesce(p.proacl,acldefault('f',p.proowner))) a where a.grantee not in(p.proowner,'service_role'::regrole) and a.privilege_type='EXECUTE')) then 'PASS' else 'FAIL' end,'Exact reviewed protocol source or expected missing'
union all
select 'schema.'||v.t||'.'||v.n,case when a.attname is not null and format_type(a.atttypid,a.atttypmod)=v.typ and (not v.nn or a.attnotnull) then 'PASS' else 'FAIL' end,jsonb_build_object('expected',v.typ,'actual',format_type(a.atttypid,a.atttypmod),'required_not_null',v.nn)::text from (values ('ai_action_audit','actor_id','uuid',false),('ai_action_audit','action','text',false),('ai_action_audit','target_id','uuid',false),('ai_action_audit','outcome','text',false),('ai_attendance_audit','id','bigint',true),('ai_attendance_audit','import_id','uuid',true),('ai_attendance_audit','actor_id','uuid',true),('ai_attendance_audit','assignment_id','uuid',true),('ai_attendance_audit','before_values','jsonb',false),('ai_attendance_audit','after_values','jsonb',true),('ai_attendance_audit','occurred_at','timestamp with time zone',true),('ai_attendance_imports','id','uuid',true),('ai_attendance_imports','actor_id','uuid',true),('ai_attendance_imports','actor_role','text',true),('ai_attendance_imports','event_id','uuid',true),('ai_attendance_imports','fingerprint','text',true),('ai_attendance_imports','payload','jsonb',true),('ai_attendance_imports','expected','jsonb',true),('ai_attendance_imports','allow_new','boolean',true),('ai_attendance_imports','created_at','timestamp with time zone',true),('ai_attendance_imports','expires_at','timestamp with time zone',true),('ai_attendance_imports','status','text',true),('employees','id','uuid',true),('employees','full_name','text',true),('employees','active','boolean',true),('employees','default_hourly_rate','numeric(10,2)',true),('event_assignments','id','uuid',true),('event_assignments','event_id','uuid',true),('event_assignments','employee_id','uuid',true),('event_assignments','role','text',true),('event_assignments','is_manager','boolean',true),('event_assignments','created_at','timestamp with time zone',true),('event_assignments','event_role','text',true),('event_assignments','pay_type','text',true),('event_assignments','hourly_rate','numeric(10,2)',false),('event_assignments','fixed_pay','numeric(10,2)',false),('event_assignments','work_start','timestamp with time zone',false),('event_assignments','work_end','timestamp with time zone',false),('event_assignments','notes','text',false),('event_assignments','updated_at','timestamp with time zone',true),('profiles','id','uuid',true),('profiles','role','text',true),('whatsapp_attendance_audit','id','bigint',true),('whatsapp_attendance_audit','actor_id','uuid',false),('whatsapp_attendance_audit','inbox_id','uuid',false),('whatsapp_attendance_audit','action','text',true),('whatsapp_attendance_audit','occurred_at','timestamp with time zone',true),('whatsapp_attendance_decisions','id','uuid',true),('whatsapp_attendance_decisions','provider_message_id','text',true),('whatsapp_attendance_decisions','inbox_id','uuid',true),('whatsapp_attendance_decisions','phone','text',true),('whatsapp_attendance_decisions','actor_id','uuid',true),('whatsapp_attendance_decisions','decision','text',true),('whatsapp_attendance_decisions','token','uuid',true),('whatsapp_attendance_decisions','message_at','timestamp with time zone',true),('whatsapp_attendance_decisions','received_at','timestamp with time zone',true),('whatsapp_attendance_decisions','status','text',true),('whatsapp_attendance_decisions','attempts','integer',true),('whatsapp_attendance_decisions','lease_token','uuid',false),('whatsapp_attendance_decisions','lease_until','timestamp with time zone',false),('whatsapp_attendance_decisions','result','jsonb',false),('whatsapp_attendance_decisions','source_type','text',false),('whatsapp_attendance_decisions','reply_context_message_id','text',false),('whatsapp_attendance_inbox','id','uuid',true),('whatsapp_attendance_inbox','provider_message_id','text',true),('whatsapp_attendance_inbox','phone','text',true),('whatsapp_attendance_inbox','actor_id','uuid',true),('whatsapp_attendance_inbox','phone_number_id','text',true),('whatsapp_attendance_inbox','message_text','text',true),('whatsapp_attendance_inbox','message_at','timestamp with time zone',true),('whatsapp_attendance_inbox','received_at','timestamp with time zone',true),('whatsapp_attendance_inbox','status','text',true),('whatsapp_attendance_inbox','attempts','integer',true),('whatsapp_attendance_inbox','available_at','timestamp with time zone',true),('whatsapp_attendance_inbox','lease_token','uuid',false),('whatsapp_attendance_inbox','lease_until','timestamp with time zone',false),('whatsapp_attendance_inbox','extracted','jsonb',false),('whatsapp_attendance_inbox','preview','jsonb',false),('whatsapp_attendance_inbox','proposal_id','uuid',false),('whatsapp_attendance_inbox','reviewed_by','uuid',false),('whatsapp_attendance_inbox','approved_at','timestamp with time zone',false),('whatsapp_attendance_inbox','event_id','uuid',false),('whatsapp_attendance_inbox','error_code','text',false),('whatsapp_attendance_inbox','confirmation_token','uuid',false),('whatsapp_attendance_inbox','confirmation_proposal','uuid',false),('whatsapp_attendance_inbox','confirmation_expires_at','timestamp with time zone',false),('whatsapp_attendance_inbox','confirmation_code','text',false),('whatsapp_attendance_inbox','approval_result','jsonb',false),('whatsapp_attendance_inbox','report_type','text',true),('whatsapp_attendance_receipts','id','uuid',true),('whatsapp_attendance_receipts','inbox_id','uuid',true),('whatsapp_attendance_receipts','phone','text',true),('whatsapp_attendance_receipts','message_at','timestamp with time zone',true),('whatsapp_attendance_receipts','status','text',true),('whatsapp_attendance_receipts','attempts','integer',true),('whatsapp_attendance_receipts','available_at','timestamp with time zone',true),('whatsapp_attendance_receipts','lease_token','uuid',false),('whatsapp_attendance_receipts','lease_until','timestamp with time zone',false),('whatsapp_attendance_receipts','provider_message_id','text',false),('whatsapp_attendance_receipts','error_code','text',false),('whatsapp_attendance_receipts','sent_at','timestamp with time zone',false),('whatsapp_attendance_receipts','kind','text',true),('whatsapp_attendance_receipts','dedupe_key','text',true),('whatsapp_attendance_receipts','body','text',false),('whatsapp_attendance_receipts','message_payload','jsonb',false),('whatsapp_attendance_receipts','part_index','integer',true),('whatsapp_attendance_receipts','created_at','timestamp with time zone',true),('whatsapp_attendance_senders','phone','text',true),('whatsapp_attendance_senders','user_id','uuid',true),('whatsapp_attendance_senders','enabled','boolean',true),('whatsapp_attendance_senders','auto_save','boolean',true),('whatsapp_attendance_senders','updated_by','uuid',true),('whatsapp_attendance_senders','updated_at','timestamp with time zone',true)) v(t,n,typ,nn) left join pg_attribute a on a.attrelid=to_regclass('public.'||v.t) and a.attname=v.n and not a.attisdropped
union all
select 'unique.profiles.0',case when exists(select 1 from pg_index i where i.indrelid=to_regclass('public.profiles') and i.indisunique and i.indisvalid and i.indisready and i.indpred is null and i.indexprs is null and array(select a.attname::text from unnest(i.indkey) with ordinality k(num,ord) join pg_attribute a on a.attrelid=i.indrelid and a.attnum=k.num where k.ord<=i.indnkeyatts order by k.ord)=ARRAY['id']::text[]) then 'PASS' else 'FAIL' end,'id'
union all
select 'unique.employees.1',case when exists(select 1 from pg_index i where i.indrelid=to_regclass('public.employees') and i.indisunique and i.indisvalid and i.indisready and i.indpred is null and i.indexprs is null and array(select a.attname::text from unnest(i.indkey) with ordinality k(num,ord) join pg_attribute a on a.attrelid=i.indrelid and a.attnum=k.num where k.ord<=i.indnkeyatts order by k.ord)=ARRAY['id']::text[]) then 'PASS' else 'FAIL' end,'id'
union all
select 'unique.event_assignments.2',case when exists(select 1 from pg_index i where i.indrelid=to_regclass('public.event_assignments') and i.indisunique and i.indisvalid and i.indisready and i.indpred is null and i.indexprs is null and array(select a.attname::text from unnest(i.indkey) with ordinality k(num,ord) join pg_attribute a on a.attrelid=i.indrelid and a.attnum=k.num where k.ord<=i.indnkeyatts order by k.ord)=ARRAY['id']::text[]) then 'PASS' else 'FAIL' end,'id'
union all
select 'unique.ai_attendance_imports.3',case when exists(select 1 from pg_index i where i.indrelid=to_regclass('public.ai_attendance_imports') and i.indisunique and i.indisvalid and i.indisready and i.indpred is null and i.indexprs is null and array(select a.attname::text from unnest(i.indkey) with ordinality k(num,ord) join pg_attribute a on a.attrelid=i.indrelid and a.attnum=k.num where k.ord<=i.indnkeyatts order by k.ord)=ARRAY['id']::text[]) then 'PASS' else 'FAIL' end,'id'
union all
select 'unique.ai_attendance_audit.4',case when exists(select 1 from pg_index i where i.indrelid=to_regclass('public.ai_attendance_audit') and i.indisunique and i.indisvalid and i.indisready and i.indpred is null and i.indexprs is null and array(select a.attname::text from unnest(i.indkey) with ordinality k(num,ord) join pg_attribute a on a.attrelid=i.indrelid and a.attnum=k.num where k.ord<=i.indnkeyatts order by k.ord)=ARRAY['id']::text[]) then 'PASS' else 'FAIL' end,'id'
union all
select 'unique.whatsapp_attendance_senders.5',case when exists(select 1 from pg_index i where i.indrelid=to_regclass('public.whatsapp_attendance_senders') and i.indisunique and i.indisvalid and i.indisready and i.indpred is null and i.indexprs is null and array(select a.attname::text from unnest(i.indkey) with ordinality k(num,ord) join pg_attribute a on a.attrelid=i.indrelid and a.attnum=k.num where k.ord<=i.indnkeyatts order by k.ord)=ARRAY['phone']::text[]) then 'PASS' else 'FAIL' end,'phone'
union all
select 'unique.whatsapp_attendance_inbox.6',case when exists(select 1 from pg_index i where i.indrelid=to_regclass('public.whatsapp_attendance_inbox') and i.indisunique and i.indisvalid and i.indisready and i.indpred is null and i.indexprs is null and array(select a.attname::text from unnest(i.indkey) with ordinality k(num,ord) join pg_attribute a on a.attrelid=i.indrelid and a.attnum=k.num where k.ord<=i.indnkeyatts order by k.ord)=ARRAY['id']::text[]) then 'PASS' else 'FAIL' end,'id'
union all
select 'unique.whatsapp_attendance_inbox.7',case when exists(select 1 from pg_index i where i.indrelid=to_regclass('public.whatsapp_attendance_inbox') and i.indisunique and i.indisvalid and i.indisready and i.indpred is null and i.indexprs is null and array(select a.attname::text from unnest(i.indkey) with ordinality k(num,ord) join pg_attribute a on a.attrelid=i.indrelid and a.attnum=k.num where k.ord<=i.indnkeyatts order by k.ord)=ARRAY['provider_message_id']::text[]) then 'PASS' else 'FAIL' end,'provider_message_id'
union all
select 'unique.whatsapp_attendance_receipts.8',case when exists(select 1 from pg_index i where i.indrelid=to_regclass('public.whatsapp_attendance_receipts') and i.indisunique and i.indisvalid and i.indisready and i.indpred is null and i.indexprs is null and array(select a.attname::text from unnest(i.indkey) with ordinality k(num,ord) join pg_attribute a on a.attrelid=i.indrelid and a.attnum=k.num where k.ord<=i.indnkeyatts order by k.ord)=ARRAY['id']::text[]) then 'PASS' else 'FAIL' end,'id'
union all
select 'unique.whatsapp_attendance_audit.9',case when exists(select 1 from pg_index i where i.indrelid=to_regclass('public.whatsapp_attendance_audit') and i.indisunique and i.indisvalid and i.indisready and i.indpred is null and i.indexprs is null and array(select a.attname::text from unnest(i.indkey) with ordinality k(num,ord) join pg_attribute a on a.attrelid=i.indrelid and a.attnum=k.num where k.ord<=i.indnkeyatts order by k.ord)=ARRAY['id']::text[]) then 'PASS' else 'FAIL' end,'id'
union all
select 'unique.whatsapp_attendance_receipts.10',case when exists(select 1 from pg_index i where i.indrelid=to_regclass('public.whatsapp_attendance_receipts') and i.indisunique and i.indisvalid and i.indisready and i.indpred is null and i.indexprs is null and array(select a.attname::text from unnest(i.indkey) with ordinality k(num,ord) join pg_attribute a on a.attrelid=i.indrelid and a.attnum=k.num where k.ord<=i.indnkeyatts order by k.ord)=ARRAY['dedupe_key']::text[]) then 'PASS' else 'FAIL' end,'dedupe_key'
union all
select 'unique.whatsapp_attendance_decisions.11',case when exists(select 1 from pg_index i where i.indrelid=to_regclass('public.whatsapp_attendance_decisions') and i.indisunique and i.indisvalid and i.indisready and i.indpred is null and i.indexprs is null and array(select a.attname::text from unnest(i.indkey) with ordinality k(num,ord) join pg_attribute a on a.attrelid=i.indrelid and a.attnum=k.num where k.ord<=i.indnkeyatts order by k.ord)=ARRAY['id']::text[]) then 'PASS' else 'FAIL' end,'id'
union all
select 'unique.whatsapp_attendance_decisions.12',case when exists(select 1 from pg_index i where i.indrelid=to_regclass('public.whatsapp_attendance_decisions') and i.indisunique and i.indisvalid and i.indisready and i.indpred is null and i.indexprs is null and array(select a.attname::text from unnest(i.indkey) with ordinality k(num,ord) join pg_attribute a on a.attrelid=i.indrelid and a.attnum=k.num where k.ord<=i.indnkeyatts order by k.ord)=ARRAY['provider_message_id']::text[]) then 'PASS' else 'FAIL' end,'provider_message_id'
union all
select 'required_constraint.event_assignments.0',case when exists(select 1 from pg_constraint k where k.conrelid=to_regclass('public.event_assignments') and k.convalidated and pg_get_constraintdef(k.oid)='CHECK ((((pay_type = ''hourly''::text) AND (hourly_rate IS NOT NULL) AND (hourly_rate >= (0)::numeric) AND (fixed_pay IS NULL)) OR ((pay_type = ''fixed''::text) AND (fixed_pay IS NOT NULL) AND (fixed_pay >= (0)::numeric) AND (hourly_rate IS NULL))))') then 'PASS' else 'FAIL' end,'CHECK ((((pay_type = ''hourly''::text) AND (hourly_rate IS NOT NULL) AND (hourly_rate >= (0)::numeric) AND (fixed_pay IS NULL)) OR ((pay_type = ''fixed''::text) AND (fixed_pay IS NOT NULL) AND (fixed_pay >= (0)::numeric) AND (hourly_rate IS NULL))))'
union all
select 'required_constraint.event_assignments.1',case when exists(select 1 from pg_constraint k where k.conrelid=to_regclass('public.event_assignments') and k.convalidated and pg_get_constraintdef(k.oid)='CHECK ((pay_type = ANY (ARRAY[''hourly''::text, ''fixed''::text])))') then 'PASS' else 'FAIL' end,'CHECK ((pay_type = ANY (ARRAY[''hourly''::text, ''fixed''::text])))'
union all
select 'required_constraint.event_assignments.2',case when exists(select 1 from pg_constraint k where k.conrelid=to_regclass('public.event_assignments') and k.convalidated and pg_get_constraintdef(k.oid)='CHECK ((event_role = ANY (ARRAY[''bartender''::text, ''manager''::text])))') then 'PASS' else 'FAIL' end,'CHECK ((event_role = ANY (ARRAY[''bartender''::text, ''manager''::text])))'
union all
select 'required_constraint.event_assignments.3',case when exists(select 1 from pg_constraint k where k.conrelid=to_regclass('public.event_assignments') and k.convalidated and pg_get_constraintdef(k.oid)='FOREIGN KEY (employee_id) REFERENCES employees(id)') then 'PASS' else 'FAIL' end,'FOREIGN KEY (employee_id) REFERENCES employees(id)'
union all
select 'required_constraint.event_assignments.4',case when exists(select 1 from pg_constraint k where k.conrelid=to_regclass('public.event_assignments') and k.convalidated and pg_get_constraintdef(k.oid)='FOREIGN KEY (event_id) REFERENCES events(id) ON DELETE CASCADE') then 'PASS' else 'FAIL' end,'FOREIGN KEY (event_id) REFERENCES events(id) ON DELETE CASCADE'
union all
select 'required_constraint.ai_attendance_imports.5',case when exists(select 1 from pg_constraint k where k.conrelid=to_regclass('public.ai_attendance_imports') and k.convalidated and pg_get_constraintdef(k.oid)='FOREIGN KEY (event_id) REFERENCES events(id)') then 'PASS' else 'FAIL' end,'FOREIGN KEY (event_id) REFERENCES events(id)'
union all
select 'required_constraint.ai_attendance_imports.6',case when exists(select 1 from pg_constraint k where k.conrelid=to_regclass('public.ai_attendance_imports') and k.convalidated and pg_get_constraintdef(k.oid)='FOREIGN KEY (actor_id) REFERENCES auth.users(id)') then 'PASS' else 'FAIL' end,'FOREIGN KEY (actor_id) REFERENCES auth.users(id)'
union all
select 'required_constraint.ai_attendance_imports.7',case when exists(select 1 from pg_constraint k where k.conrelid=to_regclass('public.ai_attendance_imports') and k.convalidated and pg_get_constraintdef(k.oid)='CHECK ((status = ANY (ARRAY[''pending''::text, ''succeeded''::text, ''stale''::text, ''expired''::text])))') then 'PASS' else 'FAIL' end,'CHECK ((status = ANY (ARRAY[''pending''::text, ''succeeded''::text, ''stale''::text, ''expired''::text])))'
union all
select 'required_constraint.ai_attendance_imports.8',case when exists(select 1 from pg_constraint k where k.conrelid=to_regclass('public.ai_attendance_imports') and k.convalidated and pg_get_constraintdef(k.oid)='CHECK ((actor_role = ANY (ARRAY[''owner''::text, ''manager''::text])))') then 'PASS' else 'FAIL' end,'CHECK ((actor_role = ANY (ARRAY[''owner''::text, ''manager''::text])))'
union all
select 'required_constraint.ai_attendance_audit.9',case when exists(select 1 from pg_constraint k where k.conrelid=to_regclass('public.ai_attendance_audit') and k.convalidated and pg_get_constraintdef(k.oid)='FOREIGN KEY (actor_id) REFERENCES auth.users(id)') then 'PASS' else 'FAIL' end,'FOREIGN KEY (actor_id) REFERENCES auth.users(id)'
union all
select 'required_constraint.ai_attendance_audit.10',case when exists(select 1 from pg_constraint k where k.conrelid=to_regclass('public.ai_attendance_audit') and k.convalidated and pg_get_constraintdef(k.oid)='FOREIGN KEY (import_id) REFERENCES ai_attendance_imports(id)') then 'PASS' else 'FAIL' end,'FOREIGN KEY (import_id) REFERENCES ai_attendance_imports(id)'
union all
select 'required_constraint.whatsapp_attendance_decisions.11',case when exists(select 1 from pg_constraint k where k.conrelid=to_regclass('public.whatsapp_attendance_decisions') and k.convalidated and pg_get_constraintdef(k.oid)='FOREIGN KEY (actor_id) REFERENCES auth.users(id)') then 'PASS' else 'FAIL' end,'FOREIGN KEY (actor_id) REFERENCES auth.users(id)'
union all
select 'required_constraint.whatsapp_attendance_decisions.12',case when exists(select 1 from pg_constraint k where k.conrelid=to_regclass('public.whatsapp_attendance_decisions') and k.convalidated and pg_get_constraintdef(k.oid)='FOREIGN KEY (inbox_id) REFERENCES whatsapp_attendance_inbox(id)') then 'PASS' else 'FAIL' end,'FOREIGN KEY (inbox_id) REFERENCES whatsapp_attendance_inbox(id)'
union all
select 'required_constraint.whatsapp_attendance_decisions.13',case when exists(select 1 from pg_constraint k where k.conrelid=to_regclass('public.whatsapp_attendance_decisions') and k.convalidated and pg_get_constraintdef(k.oid)='CHECK ((decision = ANY (ARRAY[''confirm''::text, ''cancel''::text])))') then 'PASS' else 'FAIL' end,'CHECK ((decision = ANY (ARRAY[''confirm''::text, ''cancel''::text])))'
union all
select 'required_constraint.whatsapp_attendance_senders.14',case when exists(select 1 from pg_constraint k where k.conrelid=to_regclass('public.whatsapp_attendance_senders') and k.convalidated and pg_get_constraintdef(k.oid)='FOREIGN KEY (updated_by) REFERENCES auth.users(id)') then 'PASS' else 'FAIL' end,'FOREIGN KEY (updated_by) REFERENCES auth.users(id)'
union all
select 'required_constraint.whatsapp_attendance_senders.15',case when exists(select 1 from pg_constraint k where k.conrelid=to_regclass('public.whatsapp_attendance_senders') and k.convalidated and pg_get_constraintdef(k.oid)='FOREIGN KEY (user_id) REFERENCES auth.users(id)') then 'PASS' else 'FAIL' end,'FOREIGN KEY (user_id) REFERENCES auth.users(id)'
union all
select 'required_constraint.whatsapp_attendance_senders.16',case when exists(select 1 from pg_constraint k where k.conrelid=to_regclass('public.whatsapp_attendance_senders') and k.convalidated and pg_get_constraintdef(k.oid)='CHECK ((phone ~ ''^[1-9][0-9]{7,14}$''::text))') then 'PASS' else 'FAIL' end,'CHECK ((phone ~ ''^[1-9][0-9]{7,14}$''::text))'
union all
select 'required_constraint.whatsapp_attendance_audit.17',case when exists(select 1 from pg_constraint k where k.conrelid=to_regclass('public.whatsapp_attendance_audit') and k.convalidated and pg_get_constraintdef(k.oid)='FOREIGN KEY (inbox_id) REFERENCES whatsapp_attendance_inbox(id)') then 'PASS' else 'FAIL' end,'FOREIGN KEY (inbox_id) REFERENCES whatsapp_attendance_inbox(id)'
union all
select 'required_constraint.whatsapp_attendance_audit.18',case when exists(select 1 from pg_constraint k where k.conrelid=to_regclass('public.whatsapp_attendance_audit') and k.convalidated and pg_get_constraintdef(k.oid)='FOREIGN KEY (actor_id) REFERENCES auth.users(id)') then 'PASS' else 'FAIL' end,'FOREIGN KEY (actor_id) REFERENCES auth.users(id)'
union all
select 'required_constraint.whatsapp_attendance_receipts.19',case when exists(select 1 from pg_constraint k where k.conrelid=to_regclass('public.whatsapp_attendance_receipts') and k.convalidated and pg_get_constraintdef(k.oid)='FOREIGN KEY (inbox_id) REFERENCES whatsapp_attendance_inbox(id)') then 'PASS' else 'FAIL' end,'FOREIGN KEY (inbox_id) REFERENCES whatsapp_attendance_inbox(id)'
union all
select 'required_constraint.whatsapp_attendance_inbox.20',case when exists(select 1 from pg_constraint k where k.conrelid=to_regclass('public.whatsapp_attendance_inbox') and k.convalidated and pg_get_constraintdef(k.oid)='FOREIGN KEY (confirmation_proposal) REFERENCES ai_attendance_imports(id)') then 'PASS' else 'FAIL' end,'FOREIGN KEY (confirmation_proposal) REFERENCES ai_attendance_imports(id)'
union all
select 'required_constraint.whatsapp_attendance_inbox.21',case when exists(select 1 from pg_constraint k where k.conrelid=to_regclass('public.whatsapp_attendance_inbox') and k.convalidated and pg_get_constraintdef(k.oid)='FOREIGN KEY (event_id) REFERENCES events(id)') then 'PASS' else 'FAIL' end,'FOREIGN KEY (event_id) REFERENCES events(id)'
union all
select 'required_constraint.whatsapp_attendance_inbox.22',case when exists(select 1 from pg_constraint k where k.conrelid=to_regclass('public.whatsapp_attendance_inbox') and k.convalidated and pg_get_constraintdef(k.oid)='FOREIGN KEY (reviewed_by) REFERENCES auth.users(id)') then 'PASS' else 'FAIL' end,'FOREIGN KEY (reviewed_by) REFERENCES auth.users(id)'
union all
select 'required_constraint.whatsapp_attendance_inbox.23',case when exists(select 1 from pg_constraint k where k.conrelid=to_regclass('public.whatsapp_attendance_inbox') and k.convalidated and pg_get_constraintdef(k.oid)='FOREIGN KEY (proposal_id) REFERENCES ai_attendance_imports(id)') then 'PASS' else 'FAIL' end,'FOREIGN KEY (proposal_id) REFERENCES ai_attendance_imports(id)'
union all
select 'required_constraint.whatsapp_attendance_inbox.24',case when exists(select 1 from pg_constraint k where k.conrelid=to_regclass('public.whatsapp_attendance_inbox') and k.convalidated and pg_get_constraintdef(k.oid)='FOREIGN KEY (actor_id) REFERENCES auth.users(id)') then 'PASS' else 'FAIL' end,'FOREIGN KEY (actor_id) REFERENCES auth.users(id)'
union all
select 'required_constraint.whatsapp_attendance_inbox.25',case when exists(select 1 from pg_constraint k where k.conrelid=to_regclass('public.whatsapp_attendance_inbox') and k.convalidated and pg_get_constraintdef(k.oid)='CHECK ((status = ANY (ARRAY[''pending''::text, ''processing''::text, ''review''::text, ''approved''::text, ''failed''::text, ''rejected''::text])))') then 'PASS' else 'FAIL' end,'CHECK ((status = ANY (ARRAY[''pending''::text, ''processing''::text, ''review''::text, ''approved''::text, ''failed''::text, ''rejected''::text])))'
union all
select 'required_constraint.whatsapp_attendance_inbox.26',case when exists(select 1 from pg_constraint k where k.conrelid=to_regclass('public.whatsapp_attendance_inbox') and k.convalidated and pg_get_constraintdef(k.oid)='CHECK (((length(message_text) >= 1) AND (length(message_text) <= 12000)))') then 'PASS' else 'FAIL' end,'CHECK (((length(message_text) >= 1) AND (length(message_text) <= 12000)))'
union all
select 'privilege.employees.SELECT',case when to_regclass('public.employees') is not null and has_table_privilege('service_role',to_regclass('public.employees'),'SELECT') then 'PASS' else 'FAIL' end,'Required by existing invoker functions'
union all
select 'privilege.profiles.SELECT',case when to_regclass('public.profiles') is not null and has_table_privilege('service_role',to_regclass('public.profiles'),'SELECT') then 'PASS' else 'FAIL' end,'Required by existing invoker functions'
union all
select 'privilege.event_assignments.SELECT',case when to_regclass('public.event_assignments') is not null and has_table_privilege('service_role',to_regclass('public.event_assignments'),'SELECT') then 'PASS' else 'FAIL' end,'Required by existing invoker functions'
union all
select 'privilege.event_assignments.INSERT',case when to_regclass('public.event_assignments') is not null and has_table_privilege('service_role',to_regclass('public.event_assignments'),'INSERT') then 'PASS' else 'FAIL' end,'Required by existing invoker functions'
union all
select 'privilege.event_assignments.UPDATE',case when to_regclass('public.event_assignments') is not null and has_table_privilege('service_role',to_regclass('public.event_assignments'),'UPDATE') then 'PASS' else 'FAIL' end,'Required by existing invoker functions'
union all
select 'privilege.ai_attendance_imports.SELECT',case when to_regclass('public.ai_attendance_imports') is not null and has_table_privilege('service_role',to_regclass('public.ai_attendance_imports'),'SELECT') then 'PASS' else 'FAIL' end,'Required by existing invoker functions'
union all
select 'privilege.ai_attendance_imports.INSERT',case when to_regclass('public.ai_attendance_imports') is not null and has_table_privilege('service_role',to_regclass('public.ai_attendance_imports'),'INSERT') then 'PASS' else 'FAIL' end,'Required by existing invoker functions'
union all
select 'privilege.ai_attendance_imports.UPDATE',case when to_regclass('public.ai_attendance_imports') is not null and has_table_privilege('service_role',to_regclass('public.ai_attendance_imports'),'UPDATE') then 'PASS' else 'FAIL' end,'Required by existing invoker functions'
union all
select 'privilege.ai_attendance_audit.SELECT',case when to_regclass('public.ai_attendance_audit') is not null and has_table_privilege('service_role',to_regclass('public.ai_attendance_audit'),'SELECT') then 'PASS' else 'FAIL' end,'Required by existing invoker functions'
union all
select 'privilege.ai_attendance_audit.INSERT',case when to_regclass('public.ai_attendance_audit') is not null and has_table_privilege('service_role',to_regclass('public.ai_attendance_audit'),'INSERT') then 'PASS' else 'FAIL' end,'Required by existing invoker functions'
union all
select 'privilege.ai_action_audit.INSERT',case when to_regclass('public.ai_action_audit') is not null and has_table_privilege('service_role',to_regclass('public.ai_action_audit'),'INSERT') then 'PASS' else 'FAIL' end,'Required by existing invoker functions'
union all
select 'privilege.whatsapp_attendance_senders.SELECT',case when to_regclass('public.whatsapp_attendance_senders') is not null and has_table_privilege('service_role',to_regclass('public.whatsapp_attendance_senders'),'SELECT') then 'PASS' else 'FAIL' end,'Required by existing invoker functions'
union all
select 'privilege.whatsapp_attendance_inbox.SELECT',case when to_regclass('public.whatsapp_attendance_inbox') is not null and has_table_privilege('service_role',to_regclass('public.whatsapp_attendance_inbox'),'SELECT') then 'PASS' else 'FAIL' end,'Required by existing invoker functions'
union all
select 'privilege.whatsapp_attendance_inbox.UPDATE',case when to_regclass('public.whatsapp_attendance_inbox') is not null and has_table_privilege('service_role',to_regclass('public.whatsapp_attendance_inbox'),'UPDATE') then 'PASS' else 'FAIL' end,'Required by existing invoker functions'
union all
select 'privilege.whatsapp_attendance_receipts.SELECT',case when to_regclass('public.whatsapp_attendance_receipts') is not null and has_table_privilege('service_role',to_regclass('public.whatsapp_attendance_receipts'),'SELECT') then 'PASS' else 'FAIL' end,'Required by existing invoker functions'
union all
select 'privilege.whatsapp_attendance_receipts.INSERT',case when to_regclass('public.whatsapp_attendance_receipts') is not null and has_table_privilege('service_role',to_regclass('public.whatsapp_attendance_receipts'),'INSERT') then 'PASS' else 'FAIL' end,'Required by existing invoker functions'
union all
select 'privilege.whatsapp_attendance_receipts.UPDATE',case when to_regclass('public.whatsapp_attendance_receipts') is not null and has_table_privilege('service_role',to_regclass('public.whatsapp_attendance_receipts'),'UPDATE') then 'PASS' else 'FAIL' end,'Required by existing invoker functions'
union all
select 'privilege.whatsapp_attendance_decisions.SELECT',case when to_regclass('public.whatsapp_attendance_decisions') is not null and has_table_privilege('service_role',to_regclass('public.whatsapp_attendance_decisions'),'SELECT') then 'PASS' else 'FAIL' end,'Required by existing invoker functions'
union all
select 'privilege.whatsapp_attendance_decisions.UPDATE',case when to_regclass('public.whatsapp_attendance_decisions') is not null and has_table_privilege('service_role',to_regclass('public.whatsapp_attendance_decisions'),'UPDATE') then 'PASS' else 'FAIL' end,'Required by existing invoker functions'
union all
select 'privilege.whatsapp_attendance_audit.INSERT',case when to_regclass('public.whatsapp_attendance_audit') is not null and has_table_privilege('service_role',to_regclass('public.whatsapp_attendance_audit'),'INSERT') then 'PASS' else 'FAIL' end,'Required by existing invoker functions'
union all
select 'service_role.schemas_rls',case when exists(select 1 from pg_roles where rolname='service_role' and rolbypassrls) and has_schema_privilege('service_role','public','USAGE') then 'PASS' else 'FAIL' end,'Existing service BYPASSRLS and public USAGE required'
union all
select 'sequence.ai_attendance_audit',case when pg_get_serial_sequence('public.ai_attendance_audit','id') is not null and has_sequence_privilege('service_role',pg_get_serial_sequence('public.ai_attendance_audit','id'),'USAGE') then 'PASS' else 'FAIL' end,'Audit identity sequence available'
union all
select 'sequence.whatsapp_attendance_audit',case when pg_get_serial_sequence('public.whatsapp_attendance_audit','id') is not null and has_sequence_privilege('service_role',pg_get_serial_sequence('public.whatsapp_attendance_audit','id'),'USAGE') then 'PASS' else 'FAIL' end,'Audit identity sequence available'
union all
select 'constraint.receipts',case when exists(select 1 from pg_constraint where conrelid=to_regclass('public.whatsapp_attendance_receipts') and conname='whatsapp_attendance_receipts_status_check' and convalidated and pg_get_constraintdef(oid) in ($old$CHECK ((status = ANY (ARRAY['pending'::text, 'processing'::text, 'sent'::text, 'delivered'::text, 'read'::text, 'failed'::text, 'expired'::text])))$old$,$new$CHECK ((status = ANY (ARRAY['pending'::text, 'processing'::text, 'sent'::text, 'delivered'::text, 'read'::text, 'failed'::text, 'expired'::text, 'opening_pending'::text, 'opening_processing'::text, 'opening_failed'::text])))$new$)) and (select count(*) from pg_constraint where conrelid=to_regclass('public.whatsapp_attendance_receipts') and contype='c' and conkey @> ARRAY[(select attnum from pg_attribute where attrelid=to_regclass('public.whatsapp_attendance_receipts') and attname='status')]::smallint[])=1 then 'PASS' else 'FAIL' end,'Exact legacy or protected-state constraint required'
union all
select 'constraint.decisions',case when exists(select 1 from pg_constraint where conrelid=to_regclass('public.whatsapp_attendance_decisions') and conname='whatsapp_attendance_decisions_status_check' and convalidated and pg_get_constraintdef(oid) in ($old$CHECK ((status = ANY (ARRAY['pending'::text, 'processing'::text, 'done'::text, 'failed'::text])))$old$,$new$CHECK ((status = ANY (ARRAY['pending'::text, 'processing'::text, 'done'::text, 'failed'::text, 'opening_pending'::text, 'opening_processing'::text, 'opening_failed'::text])))$new$)) and (select count(*) from pg_constraint where conrelid=to_regclass('public.whatsapp_attendance_decisions') and contype='c' and conkey @> ARRAY[(select attnum from pg_attribute where attrelid=to_regclass('public.whatsapp_attendance_decisions') and attname='status')]::smallint[])=1 then 'PASS' else 'FAIL' end,'Exact legacy or protected-state constraint required'
union all
select 'table.opening_control',case when to_regclass('public.whatsapp_opening_control') is null then 'PASS' when exists(select 1 from pg_class c where c.oid=to_regclass('public.whatsapp_opening_control') and c.relkind='r' and c.relrowsecurity and pg_get_userbyid(c.relowner)='postgres'
 and (select array_agg(a.attname||':'||format_type(a.atttypid,a.atttypmod)||':'||a.attnotnull::text order by a.attnum) from pg_attribute a where a.attrelid=c.oid and a.attnum>0 and not a.attisdropped)=ARRAY['singleton:boolean:true','enabled:boolean:true','installed_at:timestamp with time zone:true']
 and exists(select 1 from pg_constraint where conrelid=c.oid and contype='p' and conkey=ARRAY[1]::smallint[])
 and exists(select 1 from pg_constraint where conrelid=c.oid and contype='c' and convalidated and pg_get_constraintdef(oid)='CHECK (singleton)')
 and has_table_privilege('service_role',c.oid,'SELECT') and has_table_privilege('service_role',c.oid,'UPDATE')
 and not exists(select 1 from aclexplode(coalesce(c.relacl,acldefault('r',c.relowner))) a where a.grantee<>c.relowner and (a.grantee<>'service_role'::regrole or a.privilege_type not in ('SELECT','UPDATE')))) then 'PASS' else 'FAIL' end,'Private RLS metadata, reviewed columns and ACL or expected missing'
union all
select 'table.opening_legacy',case when to_regclass('public.whatsapp_opening_legacy') is null then 'PASS' when exists(select 1 from pg_class c where c.oid=to_regclass('public.whatsapp_opening_legacy') and c.relkind='r' and c.relrowsecurity and pg_get_userbyid(c.relowner)='postgres'
 and (select array_agg(a.attname||':'||format_type(a.atttypid,a.atttypmod)||':'||a.attnotnull::text order by a.attnum) from pg_attribute a where a.attrelid=c.oid and a.attnum>0 and not a.attisdropped)=ARRAY['inbox_id:uuid:true','proposal_id:uuid:true']
 and exists(select 1 from pg_constraint where conrelid=c.oid and contype='p' and conkey=ARRAY[1]::smallint[])
 and (select count(*) from pg_constraint where conrelid=c.oid and contype='f' and convalidated and confdeltype='a' and confrelid in('public.whatsapp_attendance_inbox'::regclass,'public.ai_attendance_imports'::regclass))=2
 and has_table_privilege('service_role',c.oid,'SELECT') and not has_table_privilege('service_role',c.oid,'UPDATE')
 and not exists(select 1 from aclexplode(coalesce(c.relacl,acldefault('r',c.relowner))) a where a.grantee<>c.relowner and (a.grantee<>'service_role'::regrole or a.privilege_type not in ('SELECT')))) then 'PASS' else 'FAIL' end,'Private RLS metadata, reviewed columns and ACL or expected missing'
union all
select 'metadata_pair',case when (to_regclass('public.whatsapp_opening_control') is null)=(to_regclass('public.whatsapp_opening_legacy') is null) then 'PASS' else 'FAIL' end,'No partial metadata pair allowed'
union all
select 'unversioned_payloads',case when to_regclass('public.whatsapp_opening_control') is not null or not exists(select 1 from public.ai_attendance_imports i cross join lateral jsonb_array_elements(i.payload) r where r ? 'opening') then 'PASS' else 'FAIL' end,'No preexisting unreviewed opening payloads on first installation'
union all
select 'trigger.inbox_fence',case when not exists(select 1 from pg_trigger where tgrelid=to_regclass('public.whatsapp_attendance_inbox') and tgname='whatsapp_opening_inbox_fence') then 'PASS' when exists(select 1 from pg_trigger where tgrelid=to_regclass('public.whatsapp_attendance_inbox') and tgname='whatsapp_opening_inbox_fence' and tgenabled='O' and tgtype=19 and tgfoid=to_regprocedure('public.opening_inbox_fence()') and tgdeferrable=false and tginitdeferred=false and tgnargs=0 and tgattr::text=(select string_agg(a.attnum::text,' ' order by n.ord) from unnest(ARRAY['proposal_id','confirmation_proposal','preview','status']) with ordinality n(name,ord) join pg_attribute a on a.attrelid=to_regclass('public.whatsapp_attendance_inbox') and a.attname=n.name)) then 'PASS' else 'FAIL' end,'Exact enabled protocol trigger or expected missing'
union all
select 'trigger.receipt_fence',case when not exists(select 1 from pg_trigger where tgrelid=to_regclass('public.whatsapp_attendance_receipts') and tgname='whatsapp_opening_receipt_fence') then 'PASS' when exists(select 1 from pg_trigger where tgrelid=to_regclass('public.whatsapp_attendance_receipts') and tgname='whatsapp_opening_receipt_fence' and tgenabled='O' and tgtype=23 and tgfoid=to_regprocedure('public.opening_receipt_fence()') and tgdeferrable=false and tginitdeferred=false and tgnargs=0 and tgattr::text='') then 'PASS' else 'FAIL' end,'Exact enabled protocol trigger or expected missing'
union all
select 'trigger.decision_fence',case when not exists(select 1 from pg_trigger where tgrelid=to_regclass('public.whatsapp_attendance_decisions') and tgname='whatsapp_opening_decision_fence') then 'PASS' when exists(select 1 from pg_trigger where tgrelid=to_regclass('public.whatsapp_attendance_decisions') and tgname='whatsapp_opening_decision_fence' and tgenabled='O' and tgtype=23 and tgfoid=to_regprocedure('public.opening_decision_fence()') and tgdeferrable=false and tginitdeferred=false and tgnargs=0 and tgattr::text='') then 'PASS' else 'FAIL' end,'Exact enabled protocol trigger or expected missing'
union all
select 'trigger.decision_seal',case when not exists(select 1 from pg_trigger where tgrelid=to_regclass('public.whatsapp_attendance_decisions') and tgname='whatsapp_opening_decision_seal') then 'PASS' when exists(select 1 from pg_trigger where tgrelid=to_regclass('public.whatsapp_attendance_decisions') and tgname='whatsapp_opening_decision_seal' and tgenabled='O' and tgtype=5 and tgfoid=to_regprocedure('public.opening_decision_seal()') and tgdeferrable=true and tginitdeferred=true and tgnargs=0 and tgattr::text='') then 'PASS' else 'FAIL' end,'Exact enabled protocol trigger or expected missing'
union all
select 'trigger.transport_failed',case when not exists(select 1 from pg_trigger where tgrelid=to_regclass('public.whatsapp_attendance_receipts') and tgname='whatsapp_opening_transport_failed') then 'PASS' when exists(select 1 from pg_trigger where tgrelid=to_regclass('public.whatsapp_attendance_receipts') and tgname='whatsapp_opening_transport_failed' and tgenabled='O' and tgtype=17 and tgfoid=to_regprocedure('public.opening_transport_failed()') and tgdeferrable=false and tginitdeferred=false and tgnargs=0 and tgattr::text='') then 'PASS' else 'FAIL' end,'Exact enabled protocol trigger or expected missing'
union all
select 'auth.'||n,case when exists(select 1 from information_schema.columns where table_schema='auth' and table_name='users' and column_name=n and data_type='timestamp with time zone') then 'PASS' else 'FAIL' end,'Auth activity fields required' from (values ('banned_until'),('deleted_at')) names(n)
union all
select 'legacy_interface.public.claim_whatsapp_attendance(boolean)',case when p.oid is not null and p.prorettype='jsonb'::regtype and not p.proretset and not p.prosecdef and p.prolang=(select oid from pg_language where lanname='plpgsql') and p.provolatile='v' and p.proconfig=ARRAY['search_path=""']::text[] and pg_get_userbyid(p.proowner)='postgres' and md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10))) in ('e899d01490b7fafc5c5ee2b16cf232e3','167604d06753b5279d1bd16e001aa850') and (select count(*) from pg_proc where pronamespace='public'::regnamespace and proname='claim_whatsapp_attendance')=1 and has_function_privilege('service_role',p.oid,'EXECUTE') and not exists(select 1 from aclexplode(coalesce(p.proacl,acldefault('f',p.proowner))) a where a.grantee not in(p.proowner,'service_role'::regrole) and a.privilege_type='EXECUTE') then 'PASS' else 'FAIL' end,jsonb_build_object('actual_md5',md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10))),'supported_md5',ARRAY['e899d01490b7fafc5c5ee2b16cf232e3','167604d06753b5279d1bd16e001aa850'],'config',p.proconfig)::text from (select 1) seed left join pg_proc p on p.oid=to_regprocedure('public.claim_whatsapp_attendance(boolean)')
union all
select 'legacy_interface.public.claim_whatsapp_attendance_decision()',case when p.oid is not null and p.prorettype='jsonb'::regtype and not p.proretset and not p.prosecdef and p.prolang=(select oid from pg_language where lanname='plpgsql') and p.provolatile='v' and p.proconfig=ARRAY['search_path=""']::text[] and pg_get_userbyid(p.proowner)='postgres' and md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10))) in ('2d22a4ca8829495e4d107698352914db','f11fcbb00497b1d5c5e8a34a70392afe') and (select count(*) from pg_proc where pronamespace='public'::regnamespace and proname='claim_whatsapp_attendance_decision')=1 and has_function_privilege('service_role',p.oid,'EXECUTE') and not exists(select 1 from aclexplode(coalesce(p.proacl,acldefault('f',p.proowner))) a where a.grantee not in(p.proowner,'service_role'::regrole) and a.privilege_type='EXECUTE') then 'PASS' else 'FAIL' end,jsonb_build_object('actual_md5',md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10))),'supported_md5',ARRAY['2d22a4ca8829495e4d107698352914db','f11fcbb00497b1d5c5e8a34a70392afe'],'config',p.proconfig)::text from (select 1) seed left join pg_proc p on p.oid=to_regprocedure('public.claim_whatsapp_attendance_decision()')
union all
select 'legacy_interface.public.execute_whatsapp_attendance_decision(uuid,uuid)',case when p.oid is not null and p.prorettype='jsonb'::regtype and not p.proretset and not p.prosecdef and p.prolang=(select oid from pg_language where lanname='plpgsql') and p.provolatile='v' and p.proconfig=ARRAY['search_path=""','statement_timeout=20s']::text[] and pg_get_userbyid(p.proowner)='postgres' and md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10))) in ('8554685c371540ccf9d13122194a2858','5d9bf12e466a315d6d9be24cfa9cde0f') and (select count(*) from pg_proc where pronamespace='public'::regnamespace and proname='execute_whatsapp_attendance_decision')=1 and has_function_privilege('service_role',p.oid,'EXECUTE') and not exists(select 1 from aclexplode(coalesce(p.proacl,acldefault('f',p.proowner))) a where a.grantee not in(p.proowner,'service_role'::regrole) and a.privilege_type='EXECUTE') then 'PASS' else 'FAIL' end,jsonb_build_object('actual_md5',md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10))),'supported_md5',ARRAY['8554685c371540ccf9d13122194a2858','5d9bf12e466a315d6d9be24cfa9cde0f'],'config',p.proconfig)::text from (select 1) seed left join pg_proc p on p.oid=to_regprocedure('public.execute_whatsapp_attendance_decision(uuid,uuid)')
union all
select 'legacy_interface.public.ack_whatsapp_attendance_receipt(uuid,uuid,text,boolean,integer)',case when p.oid is not null and p.prorettype='boolean'::regtype and not p.proretset and not p.prosecdef and p.prolang=(select oid from pg_language where lanname='plpgsql') and p.provolatile='v' and p.proconfig=ARRAY['search_path=""']::text[] and pg_get_userbyid(p.proowner)='postgres' and md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10))) in ('a207e2cab780440ca40df3f5a5dff419') and (select count(*) from pg_proc where pronamespace='public'::regnamespace and proname='ack_whatsapp_attendance_receipt')=1 and has_function_privilege('service_role',p.oid,'EXECUTE') and not exists(select 1 from aclexplode(coalesce(p.proacl,acldefault('f',p.proowner))) a where a.grantee not in(p.proowner,'service_role'::regrole) and a.privilege_type='EXECUTE') then 'PASS' else 'FAIL' end,jsonb_build_object('actual_md5',md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10))),'supported_md5',ARRAY['a207e2cab780440ca40df3f5a5dff419'],'config',p.proconfig)::text from (select 1) seed left join pg_proc p on p.oid=to_regprocedure('public.ack_whatsapp_attendance_receipt(uuid,uuid,text,boolean,integer)')) readiness where status='FAIL';
 if failures is not null then raise exception 'Opening preflight failed: %; no changes',failures;end if;
end;$preflight$;
do $guard$
declare x record; p pg_proc;
begin
 for x in select * from(values ('register_ai_attendance','public.register_ai_attendance(uuid,text,uuid,jsonb,jsonb,text,boolean)','1c0711fc87404751e3f6c4c9e1db8d1a','af79664ef92713c966756a46847dab63'),
('confirm_ai_attendance','public.confirm_ai_attendance(uuid,uuid)','79060efacca695d7f86f90ba751ac628','809732adf8ca6aefcf7d7734e1af8cd1')) v(name,signature,before_md5,after_md5) loop
  select * into p from pg_proc where oid=to_regprocedure(x.signature);
  if p.oid is null or not (not p.prosecdef and not p.proretset and p.prorettype='jsonb'::regtype and p.prolang=(select oid from pg_language where lanname='plpgsql') and p.provolatile='v' and pg_get_userbyid(p.proowner)='postgres'
    and has_function_privilege('service_role',p.oid,'EXECUTE')
    and not has_function_privilege('anon',p.oid,'EXECUTE') and not has_function_privilege('authenticated',p.oid,'EXECUTE')
    and not exists(select 1 from aclexplode(coalesce(p.proacl,acldefault('f',p.proowner))) acl where acl.grantee not in (p.proowner,'service_role'::regrole) and acl.privilege_type='EXECUTE')) or p.proconfig is distinct from (case when x.name='register_ai_attendance' then ARRAY['search_path=""','statement_timeout=8s']::text[] else ARRAY['search_path=""','statement_timeout=12s']::text[] end)
     or not (md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10)))=any(case when x.name='register_ai_attendance' then ARRAY['1c0711fc87404751e3f6c4c9e1db8d1a','af79664ef92713c966756a46847dab63','2506ca86b4e327937182a74099363aeb','789275960c1f857292d6e4e2c0543958'] else ARRAY['79060efacca695d7f86f90ba751ac628','809732adf8ca6aefcf7d7734e1af8cd1'] end)) then raise exception 'Unrecognized opening prerequisite: %; no overwrite',x.signature;end if;
  if (select count(*) from pg_proc where pronamespace='public'::regnamespace and proname=x.name)<>1 then raise exception 'Unexpected overload: %',x.name;end if;
 end loop;
 if to_regprocedure('public.ai_attendance_snapshot(uuid,uuid[])') is null or to_regprocedure('public.bind_whatsapp_attendance_proposal(uuid,uuid,uuid)') is null or to_regprocedure('public.prepare_whatsapp_event_selection(uuid,uuid,jsonb,jsonb,jsonb,uuid[])') is null then raise exception 'Attendance 019/022/033 prerequisites missing';end if;
 if exists(select 1 from (values ('employees','default_hourly_rate'),('event_assignments','hourly_rate'),('event_assignments','pay_type'),('event_assignments','fixed_pay'),('ai_attendance_audit','after_values'),('ai_attendance_imports','payload')) c(t,n) where not exists(select 1 from information_schema.columns where table_schema='public' and table_name=c.t and column_name=c.n)) then raise exception 'Missing pay dependencies';end if;
 if exists(select 1 from pg_proc q where q.pronamespace='public'::regnamespace and q.proname='attendance_opening_applied' and (q.oid is distinct from to_regprocedure('public.attendance_opening_applied(uuid,uuid)') or md5(btrim(replace(q.prosrc,chr(13),''),chr(32)||chr(9)||chr(10)))<>'15e3b4f08a4af4d34f9d0b5bdee4eaed' or q.prosecdef or q.provolatile<>'s' or q.prorettype<>'boolean'::regtype or q.proretset or q.prolang<>(select oid from pg_language where lanname='sql') or q.proconfig is distinct from ARRAY['search_path=""']::text[] or pg_get_userbyid(q.proowner)<>'postgres' or not has_function_privilege('service_role',q.oid,'EXECUTE') or has_function_privilege('anon',q.oid,'EXECUTE') or has_function_privilege('authenticated',q.oid,'EXECUTE') or exists(select 1 from aclexplode(coalesce(q.proacl,acldefault('f',q.proowner))) a where a.grantee=0 and a.privilege_type='EXECUTE'))) then raise exception 'Unrecognized opening proof function';end if;
end;$guard$;

-- Included by the offline 035 generator, inside the installation transaction.
-- No replacement of the legacy claim, ACK, decision or AI RPCs.
lock table public.whatsapp_attendance_inbox, public.whatsapp_attendance_receipts, public.whatsapp_attendance_decisions in share row exclusive mode;
create table if not exists public.whatsapp_opening_control (
 singleton boolean primary key default true check(singleton),
 enabled boolean not null default false,
 installed_at timestamptz not null default clock_timestamp()
);
create table if not exists public.whatsapp_opening_legacy (
 inbox_id uuid primary key references public.whatsapp_attendance_inbox(id),
 proposal_id uuid not null references public.ai_attendance_imports(id)
);
-- Snapshot only on FIRST installation, while all report writers are excluded.
insert into public.whatsapp_opening_legacy(inbox_id,proposal_id)
 select q.id,q.proposal_id from public.whatsapp_attendance_inbox q
 where q.report_type='attendance' and q.status='review' and q.proposal_id is not null
 and not exists(select 1 from public.ai_attendance_imports i cross join lateral jsonb_array_elements(i.payload) r where i.id=q.proposal_id and r ? 'opening')
 and not exists(select 1 from public.whatsapp_opening_control)
 on conflict do nothing;
insert into public.whatsapp_opening_control(singleton,enabled) values(true,false) on conflict do nothing;
alter table public.whatsapp_opening_control enable row level security;
alter table public.whatsapp_opening_legacy enable row level security;
revoke all on public.whatsapp_opening_control,public.whatsapp_opening_legacy from public,anon,authenticated,service_role;
grant select,update on public.whatsapp_opening_control to service_role;
grant select on public.whatsapp_opening_legacy to service_role;
alter table public.whatsapp_attendance_receipts drop constraint if exists whatsapp_attendance_receipts_status_check;
alter table public.whatsapp_attendance_receipts add constraint whatsapp_attendance_receipts_status_check check(status in ('pending','processing','sent','delivered','read','failed','expired','opening_pending','opening_processing','opening_failed'));
alter table public.whatsapp_attendance_decisions drop constraint if exists whatsapp_attendance_decisions_status_check;
alter table public.whatsapp_attendance_decisions add constraint whatsapp_attendance_decisions_status_check check(status in ('pending','processing','done','failed','opening_pending','opening_processing','opening_failed'));

-- Auth is not readable by ordinary public-schema service functions on every
-- Supabase installation. This narrow helper exposes only a boolean, no Auth
-- columns/secrets, and optionally holds this user's row until approval commits.
create or replace function public.opening_auth_active(p_actor uuid,p_lock boolean) returns boolean
language plpgsql security definer set search_path='' as $$
begin
 if p_lock then perform id from auth.users where id=p_actor for share;end if;
 return exists(select 1 from auth.users u where u.id=p_actor and u.deleted_at is null and (u.banned_until is null or u.banned_until<=clock_timestamp()));
end;
$$;
create or replace function public.opening_actor_active(p_actor uuid,p_phone text,p_owner boolean) returns boolean
language sql stable security invoker set search_path='' as $$
 select exists(select 1 from public.whatsapp_attendance_senders s
 join public.profiles p on p.id=s.user_id
 where s.phone=p_phone and s.user_id=p_actor and s.enabled
 and (p.role='owner' or (not p_owner and p.role='manager'))
 and public.opening_auth_active(p_actor,false));
$$;
create or replace function public.opening_enabled() returns boolean
language sql stable security invoker set search_path='' as $$
 select coalesce((select enabled from public.whatsapp_opening_control where singleton),false);
$$;
create or replace function public.opening_report_protected(p_inbox uuid) returns boolean
language sql stable security invoker set search_path='' as $$
 select exists(select 1 from public.whatsapp_attendance_inbox q
 where q.id=p_inbox and q.report_type='attendance'
 and not exists(select 1 from public.whatsapp_opening_legacy l where l.inbox_id=q.id and l.proposal_id=q.confirmation_proposal)
 and (exists(select 1 from public.ai_attendance_imports i cross join lateral jsonb_array_elements(i.payload) r
   where i.id in(q.proposal_id,q.confirmation_proposal) and r->'opening'='true'::jsonb)
 or exists(select 1 from public.whatsapp_attendance_receipts r where r.inbox_id=q.id and r.message_payload->'requires_payroll_access'='true'::jsonb)));
$$;

create or replace function public.opening_inbox_fence() returns trigger
language plpgsql security invoker set search_path='' as $$
declare payload jsonb;
begin
 if new.report_type<>'attendance' or new.message_text !~ '(^|[^א-תA-Za-z0-9])פתיחה($|[^א-תA-Za-z0-9])' then return new;end if;
 if new.proposal_id is not null then
  if exists(select 1 from public.whatsapp_opening_legacy where inbox_id=new.id and proposal_id=new.proposal_id) then return new;end if;
  select i.payload into payload from public.ai_attendance_imports i where i.id=new.proposal_id;
  if not exists(select 1 from jsonb_array_elements(payload) r where r->'opening'='true'::jsonb) then raise exception 'OPENING_WORKER_REQUIRED' using errcode='22023';end if;
  if not public.opening_enabled() and new.status in ('processing','review','approved') then raise exception 'OPENING_DISABLED' using errcode='22023';end if;
 elsif new.preview->'eventSelection'->>'state'='awaiting' then
  if new.preview->>'openingProtocol' is distinct from 'opening_v1' then raise exception 'OPENING_WORKER_REQUIRED' using errcode='22023';end if;
 end if;
 return new;
end;
$$;

create or replace function public.opening_receipt_fence() returns trigger
language plpgsql security invoker set search_path='' as $$
declare q public.whatsapp_attendance_inbox; financial boolean;
begin
 if tg_op='UPDATE' and old.message_payload->'requires_payroll_access'='true'::jsonb then
  if new.message_payload is distinct from old.message_payload or new.body is distinct from old.body or new.inbox_id<>old.inbox_id or new.phone<>old.phone then raise exception 'OPENING_RECEIPT_IMMUTABLE';end if;
  financial:=true;
 else
  select * into q from public.whatsapp_attendance_inbox where id=new.inbox_id;
  financial:=new.kind='summary' and public.opening_report_protected(q.id);
  if financial then
   new.message_payload:=new.message_payload||jsonb_build_object('requires_payroll_access',true,'openingProtocol','opening_v1','payrollActor',q.actor_id,'payrollProposal',q.confirmation_proposal);
  end if;
 end if;
 if financial then
  new.status:=case new.status when 'pending' then 'opening_pending' when 'processing' then 'opening_processing' when 'failed' then 'opening_failed' else new.status end;
 end if;
 return new;
end;
$$;

create or replace function public.opening_decision_fence() returns trigger
language plpgsql security invoker set search_path='' as $$
begin
 if tg_op='INSERT' then return new;end if;
 if public.opening_report_protected(new.inbox_id) then
  -- Only the private wrapper may present the protected decision as processing
  -- to the unchanged legacy executor, within the same uncommitted transaction.
  if current_setting('tayo.opening.decision_bridge',true) is distinct from 'v1' then
   new.status:=case new.status when 'pending' then 'opening_pending' when 'processing' then 'opening_processing' when 'failed' then 'opening_failed' else new.status end;
  end if;
 end if;
 return new;
end;
$$;
create or replace function public.opening_decision_seal() returns trigger
language plpgsql security invoker set search_path='' as $$
begin
 -- The existing button RPC sets source/context WHERE status='pending' after
 -- insert. Seal at commit, never exposing that intermediate row to old claimers.
 if public.opening_report_protected(new.inbox_id) then
  update public.whatsapp_attendance_decisions set status='opening_pending' where id=new.id and status='pending';
 end if;
 return null;
end;
$$;

create or replace function public.opening_transport_failed() returns trigger
language plpgsql security invoker set search_path='' as $$
declare q public.whatsapp_attendance_inbox;
begin
 if new.message_payload->'requires_payroll_access'='true'::jsonb and new.status in ('opening_failed','expired') and old.status is distinct from new.status then
  update public.whatsapp_attendance_inbox set status='failed',error_code='OPENING_DELIVERY_RETRY_REQUIRED'
   where id=new.inbox_id and status='review' and confirmation_token::text=new.message_payload->>'confirmation_token'
   and confirmation_proposal::text=new.message_payload->>'payrollProposal' returning * into q;
  if q.id is not null then
   insert into public.whatsapp_attendance_receipts(inbox_id,phone,message_at,kind,dedupe_key,body)
   values(q.id,q.phone,q.message_at,'feedback','opening-delivery:'||new.id,'לא ניתן לשלוח את סיכום הפתיחה. לא נשמרו שעות מהאישור הזה. לאחר בדיקת ההרשאה ניתן לנסות שוב באפליקציה.') on conflict(dedupe_key) do nothing;
  end if;
 end if;
 return new;
end;
$$;

create or replace function public.claim_whatsapp_opening_receipt() returns jsonb
language plpgsql security invoker set search_path='' as $$
declare result jsonb;
begin
 update public.whatsapp_attendance_receipts set status='opening_failed',error_code='OPENING_LEASE_EXHAUSTED',lease_until=null
 where status='opening_processing' and lease_until<clock_timestamp() and attempts>=5;
 with candidate as(select id from public.whatsapp_attendance_receipts
  where attempts<5 and ((status='opening_pending' and available_at<=clock_timestamp()) or (status='opening_processing' and lease_until<clock_timestamp()))
  order by available_at,id for update skip locked limit 1)
 update public.whatsapp_attendance_receipts r set status='opening_processing',attempts=attempts+1,lease_token=gen_random_uuid(),lease_until=clock_timestamp()+interval '2 minutes'
 from candidate c where r.id=c.id returning to_jsonb(r) into result;
 return result;
end;
$$;
create or replace function public.authorize_whatsapp_opening_receipt(p_id uuid,p_lease uuid) returns boolean
language sql stable security invoker set search_path='' as $$
 select public.opening_enabled() and exists(select 1 from public.whatsapp_attendance_receipts r
 join public.whatsapp_attendance_inbox q on q.id=r.inbox_id
 where r.id=p_id and r.status='opening_processing' and r.lease_token=p_lease and r.lease_until>clock_timestamp()
 and r.message_payload->'requires_payroll_access'='true'::jsonb and r.message_payload->>'openingProtocol'='opening_v1'
 and r.message_payload->>'payrollActor'=q.actor_id::text and r.phone=q.phone
 and r.message_payload->>'payrollProposal'=q.proposal_id::text and q.proposal_id=q.confirmation_proposal
 and r.message_payload->>'confirmation_token'=q.confirmation_token::text and q.status='review'
 and public.opening_actor_active(q.actor_id,r.phone,true));
$$;
create or replace function public.ack_whatsapp_opening_receipt(p_receipt uuid,p_lease uuid,p_provider text,p_final boolean,p_next_index int) returns boolean
language plpgsql security invoker set search_path='' as $$
declare r public.whatsapp_attendance_receipts; q public.whatsapp_attendance_inbox; total int;
begin
 select * into q from public.whatsapp_attendance_inbox where id=(select inbox_id from public.whatsapp_attendance_receipts where id=p_receipt) for update;
 select * into r from public.whatsapp_attendance_receipts where id=p_receipt for update;
 total:=jsonb_array_length(r.message_payload->'parts');
 if r.id is null or r.status<>'opening_processing' or r.lease_token is distinct from p_lease or r.lease_until<=clock_timestamp()
 or coalesce(length(p_provider),0)=0 or p_next_index<>r.part_index+1 or p_next_index>total or p_final is distinct from (p_next_index=total) then return false;end if;
 -- Transport ACK remains durable even if access/control changed after Meta send.
 if p_final and q.status='review' and r.message_payload->>'confirmation_token'=q.confirmation_token::text and r.message_payload->>'payrollProposal'=q.proposal_id::text and public.opening_enabled() and public.opening_actor_active(q.actor_id,r.phone,true) then
  update public.whatsapp_attendance_inbox set confirmation_expires_at=clock_timestamp()+interval '10 minutes' where id=q.id;
  update public.ai_attendance_imports set expires_at=clock_timestamp()+interval '10 minutes' where id=q.proposal_id and status='pending';
 elsif p_final and q.status='review' and r.message_payload->>'confirmation_token'=q.confirmation_token::text then
  update public.whatsapp_attendance_inbox set status='failed',error_code='OPENING_ACK_REVIEW_REQUIRED' where id=q.id;
  insert into public.whatsapp_attendance_receipts(inbox_id,phone,message_at,kind,dedupe_key,body)
   values(q.id,q.phone,q.message_at,'feedback','opening-ack-review:'||r.id,'ההודעה נשלחה אך ההרשאה או הדיווח השתנו. האישור אינו בתוקף; נדרש דיווח חדש.') on conflict(dedupe_key) do nothing;
 end if;
 update public.whatsapp_attendance_receipts set status=case when p_final then 'sent' else 'opening_pending' end,
 provider_message_id=case when p_final then p_provider else null end,sent_at=case when p_final then clock_timestamp() else null end,
 part_index=p_next_index,attempts=case when p_final then attempts else 0 end,error_code=null,lease_until=null,available_at=clock_timestamp() where id=r.id;
 return true;
end;
$$;

create or replace function public.claim_whatsapp_opening_decision() returns jsonb
language plpgsql security invoker set search_path='' as $$
declare result jsonb; exhausted record;
begin
 for exhausted in update public.whatsapp_attendance_decisions set status='opening_failed',lease_until=null,result='{"status":"retry_required"}'::jsonb
  where status='opening_processing' and lease_until<clock_timestamp() and attempts>=5 returning inbox_id,id,token loop
  update public.whatsapp_attendance_inbox set status='failed',error_code='OPENING_DECISION_RETRY_REQUIRED'
   where id=exhausted.inbox_id and status='review' and confirmation_token=exhausted.token;
  insert into public.whatsapp_attendance_receipts(inbox_id,phone,message_at,kind,dedupe_key,body)
   select q.id,q.phone,q.message_at,'feedback','opening-decision-failed:'||exhausted.id,'האישור לא הושלם. לא נשמרו שעות באופן חלקי. בדקו את הדיווח ונסו שוב באפליקציה.' from public.whatsapp_attendance_inbox q where q.id=exhausted.inbox_id on conflict(dedupe_key) do nothing;
 end loop;
 with candidate as(select id from public.whatsapp_attendance_decisions where attempts<5
  and (status='opening_pending' or (status='opening_processing' and lease_until<clock_timestamp()))
  and (lease_until is null or lease_until<clock_timestamp()) order by received_at,id for update skip locked limit 1)
 update public.whatsapp_attendance_decisions d set status='opening_processing',attempts=attempts+1,lease_token=gen_random_uuid(),lease_until=clock_timestamp()+interval '2 minutes'
 from candidate c where d.id=c.id returning to_jsonb(d) into result;
 return result;
end;
$$;
create or replace function public.execute_whatsapp_opening_decision(p_id uuid,p_lease uuid) returns jsonb
language plpgsql security invoker set search_path='' set statement_timeout='20s' as $$
declare d public.whatsapp_attendance_decisions; q public.whatsapp_attendance_inbox; outcome jsonb;
begin
 perform pg_advisory_xact_lock_shared(hashtextextended('tayo.opening.upgrade',0));
 select * into d from public.whatsapp_attendance_decisions where id=p_id for update;
 if d.id is null or d.lease_token is distinct from p_lease then return jsonb_build_object('status','stale');end if;
 if d.status='done' then return d.result;end if;
 if d.status<>'opening_processing' or d.lease_until<=clock_timestamp() then return jsonb_build_object('status','stale');end if;
 select * into q from public.whatsapp_attendance_inbox where id=d.inbox_id for update;
 if not public.opening_actor_active(d.actor_id,d.phone,d.decision='confirm') then outcome:=jsonb_build_object('status','forbidden');
 elsif d.decision='confirm' and not public.opening_enabled() and q.status<>'approved' then outcome:=jsonb_build_object('status','opening_disabled');
 elsif q.status='review' and q.confirmation_token=d.token and d.source_type='interactive.button_reply'
  and (q.confirmation_expires_at is null or d.received_at<=q.confirmation_expires_at) and d.received_at>clock_timestamp()-interval '1 hour'
  and exists(select 1 from public.whatsapp_attendance_receipts r where r.inbox_id=q.id and r.kind='summary'
   and r.message_payload->>'confirmation_token'=d.token::text and r.status in ('opening_pending','opening_processing')) then
  update public.whatsapp_attendance_decisions set status='opening_pending',attempts=greatest(attempts-1,0),lease_until=clock_timestamp()+interval '1 second' where id=d.id;
  return jsonb_build_object('status','awaiting_delivery');
 else
  perform set_config('tayo.opening.decision_bridge','v1',true);
  update public.whatsapp_attendance_decisions set status='processing' where id=d.id;
  outcome:=public.execute_whatsapp_attendance_decision(d.id,p_lease);
  if outcome->>'status'='awaiting_delivery' then
   update public.whatsapp_attendance_decisions set status='opening_pending' where id=d.id;
  end if;
  perform set_config('tayo.opening.decision_bridge','',true);
  return outcome;
 end if;
 update public.whatsapp_attendance_decisions set status='done',result=outcome,lease_until=null where id=d.id;
 insert into public.whatsapp_attendance_receipts(inbox_id,phone,message_at,kind,dedupe_key,body)
 values(q.id,q.phone,q.message_at,'feedback','opening-denied:'||d.id,'אישור הפתיחה אינו זמין או שההרשאה השתנתה. לא נשמרו שעות מהאישור הזה. ניתן לבדוק ולשלוח דיווח חדש.') on conflict(dedupe_key) do nothing;
 return outcome;
end;
$$;

create or replace function public.set_whatsapp_opening_control(p_actor uuid,p_enabled boolean) returns jsonb
language plpgsql security invoker set search_path='' as $$
declare q record;
begin
 perform pg_advisory_xact_lock(hashtextextended('tayo.opening.upgrade',0));
 perform id from public.profiles where id=p_actor for share;
 if not exists(select 1 from public.profiles where id=p_actor and role='owner') or not public.opening_auth_active(p_actor,true) then raise exception 'Owner required' using errcode='42501';end if;
 update public.whatsapp_opening_control set enabled=p_enabled where singleton;
 if not p_enabled then
  for q in update public.whatsapp_attendance_inbox i set status='failed',error_code='OPENING_DISABLED'
   where i.status in ('pending','review') and public.opening_report_protected(i.id) returning i.id,i.phone,i.message_at loop
   insert into public.whatsapp_attendance_receipts(inbox_id,phone,message_at,kind,dedupe_key,body)
   values(q.id,q.phone,q.message_at,'feedback','opening-disabled:'||q.id||':'||clock_timestamp(),'דיווחי פתיחה הושהו. לא נשמרו שעות מהאישור הממתין; נדרש דיווח ואישור חדשים לאחר חידוש הפיצ׳ר.') on conflict(dedupe_key) do nothing;
  end loop;
  update public.whatsapp_attendance_receipts set status='expired',error_code='OPENING_DISABLED',lease_until=null where status='opening_pending';
 end if;
 insert into public.whatsapp_attendance_audit(actor_id,action) values(p_actor,case when p_enabled then 'opening_enabled' else 'opening_disabled' end);
 return jsonb_build_object('enabled',p_enabled);
end;
$$;

drop trigger if exists whatsapp_opening_inbox_fence on public.whatsapp_attendance_inbox;
create trigger whatsapp_opening_inbox_fence before update of proposal_id,confirmation_proposal,preview,status on public.whatsapp_attendance_inbox for each row execute function public.opening_inbox_fence();
drop trigger if exists whatsapp_opening_receipt_fence on public.whatsapp_attendance_receipts;
create trigger whatsapp_opening_receipt_fence before insert or update on public.whatsapp_attendance_receipts for each row execute function public.opening_receipt_fence();
drop trigger if exists whatsapp_opening_decision_fence on public.whatsapp_attendance_decisions;
create trigger whatsapp_opening_decision_fence before insert or update on public.whatsapp_attendance_decisions for each row execute function public.opening_decision_fence();
drop trigger if exists whatsapp_opening_decision_seal on public.whatsapp_attendance_decisions;
create constraint trigger whatsapp_opening_decision_seal after insert on public.whatsapp_attendance_decisions deferrable initially deferred for each row execute function public.opening_decision_seal();
drop trigger if exists whatsapp_opening_transport_failed on public.whatsapp_attendance_receipts;
create trigger whatsapp_opening_transport_failed after update on public.whatsapp_attendance_receipts for each row execute function public.opening_transport_failed();

revoke all on function public.opening_auth_active(uuid,boolean) from public,anon,authenticated;grant execute on function public.opening_auth_active(uuid,boolean) to service_role;
revoke all on function public.opening_actor_active(uuid,text,boolean) from public,anon,authenticated;grant execute on function public.opening_actor_active(uuid,text,boolean) to service_role;
revoke all on function public.opening_enabled() from public,anon,authenticated;grant execute on function public.opening_enabled() to service_role;
revoke all on function public.opening_report_protected(uuid) from public,anon,authenticated;grant execute on function public.opening_report_protected(uuid) to service_role;
revoke all on function public.opening_inbox_fence() from public,anon,authenticated;grant execute on function public.opening_inbox_fence() to service_role;
revoke all on function public.opening_receipt_fence() from public,anon,authenticated;grant execute on function public.opening_receipt_fence() to service_role;
revoke all on function public.opening_decision_fence() from public,anon,authenticated;grant execute on function public.opening_decision_fence() to service_role;
revoke all on function public.opening_decision_seal() from public,anon,authenticated;grant execute on function public.opening_decision_seal() to service_role;
revoke all on function public.opening_transport_failed() from public,anon,authenticated;grant execute on function public.opening_transport_failed() to service_role;
revoke all on function public.claim_whatsapp_opening_receipt() from public,anon,authenticated;grant execute on function public.claim_whatsapp_opening_receipt() to service_role;
revoke all on function public.authorize_whatsapp_opening_receipt(uuid,uuid) from public,anon,authenticated;grant execute on function public.authorize_whatsapp_opening_receipt(uuid,uuid) to service_role;
revoke all on function public.ack_whatsapp_opening_receipt(uuid,uuid,text,boolean,int) from public,anon,authenticated;grant execute on function public.ack_whatsapp_opening_receipt(uuid,uuid,text,boolean,int) to service_role;
revoke all on function public.claim_whatsapp_opening_decision() from public,anon,authenticated;grant execute on function public.claim_whatsapp_opening_decision() to service_role;
revoke all on function public.execute_whatsapp_opening_decision(uuid,uuid) from public,anon,authenticated;grant execute on function public.execute_whatsapp_opening_decision(uuid,uuid) to service_role;
revoke all on function public.set_whatsapp_opening_control(uuid,boolean) from public,anon,authenticated;grant execute on function public.set_whatsapp_opening_control(uuid,boolean) to service_role;
create or replace function public.attendance_opening_applied(p_event uuid,p_employee uuid) returns boolean
language sql stable security invoker set search_path='' as $proof$
  select case when
  (select md5(btrim(replace(prosrc,chr(13),''),chr(32)||chr(9)||chr(10))) from pg_proc where oid=to_regprocedure('public.confirm_ai_attendance(uuid,uuid)'))='809732adf8ca6aefcf7d7734e1af8cd1'
  and (select md5(btrim(replace(prosrc,chr(13),''),chr(32)||chr(9)||chr(10))) from pg_proc where oid=to_regprocedure('public.register_ai_attendance(uuid,text,uuid,jsonb,jsonb,text,boolean)')) in ('af79664ef92713c966756a46847dab63','789275960c1f857292d6e4e2c0543958')
  then exists(
    select 1 from public.event_assignments a
    join public.employees e on e.id=a.employee_id
    join public.ai_attendance_audit v on v.assignment_id=a.id
    join public.ai_attendance_imports i on i.id=v.import_id and i.status='succeeded' and i.event_id=a.event_id
    where a.event_id=p_event and a.employee_id=p_employee and a.pay_type='hourly'
      and v.after_values->>'opening_policy'='opening_v1'
      and (v.after_values->>'hourly_rate')::numeric=a.hourly_rate
      and a.hourly_rate=e.default_hourly_rate+5.00
      and exists(select 1 from jsonb_array_elements(i.payload) r where r->>'employee_id'=a.employee_id::text and r->'opening'='true'::jsonb and (r->>'opening_rate')::numeric=a.hourly_rate)
  ) else null end;
$proof$;
revoke all on function public.attendance_opening_applied(uuid,uuid) from public,anon,authenticated;
grant execute on function public.attendance_opening_applied(uuid,uuid) to service_role;
do $upgrade$
declare p pg_proc; definition text; owner_before oid; acl_before aclitem[]; target_body text; target_hash text;
begin
 select * into p from pg_proc where oid='public.register_ai_attendance(uuid,text,uuid,jsonb,jsonb,text,boolean)'::regprocedure;
 if md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10))) in ('af79664ef92713c966756a46847dab63','789275960c1f857292d6e4e2c0543958') then return;end if;
 if md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10)))='1c0711fc87404751e3f6c4c9e1db8d1a' then target_body:=$target$
declare p public.ai_attendance_imports;
begin
  perform pg_advisory_xact_lock_shared(hashtextextended('tayo.opening.upgrade',0));
  if exists(select 1 from jsonb_array_elements(p_payload) r where r ? 'opening') and
    ((select md5(btrim(replace(prosrc,chr(13),''),chr(32)||chr(9)||chr(10))) from pg_proc where oid=to_regprocedure('public.confirm_ai_attendance(uuid,uuid)')) is distinct from '809732adf8ca6aefcf7d7734e1af8cd1' or not public.opening_enabled())
    then raise exception 'Opening upgrade changed; prepare again';end if;
  if not exists(select 1 from public.profiles where id=p_actor and role=p_role and role in ('owner','manager')) then raise exception 'Unauthorized' using errcode='42501'; end if;
  perform pg_advisory_xact_lock(hashtextextended(p_actor::text||p_fingerprint,0));
  select * into p from public.ai_attendance_imports i where actor_id=p_actor and actor_role=p_role and fingerprint=p_fingerprint and (
    (status='succeeded' and not exists(
      select 1 from jsonb_array_elements(p_payload) r where not exists(
        select 1 from public.event_assignments a where a.event_id=p_event and a.employee_id=(r->>'employee_id')::uuid
          and a.work_start=(r->>'work_start')::timestamptz and a.work_end=(r->>'work_end')::timestamptz
          and (not (r ? 'opening') or (a.pay_type='hourly' and a.hourly_rate=(r->>'opening_rate')::numeric and public.attendance_opening_applied(p_event,a.employee_id)))
      )
    )) or (status='pending' and expires_at>now() and expected=p_expected and allow_new=p_allow_new)
  ) order by created_at desc limit 1;
  if p.id is null then
    if (select count(*) from public.ai_attendance_imports where actor_id=p_actor and created_at>now()-interval '1 hour')>=100 then raise exception 'Too many previews'; end if;
    insert into public.ai_attendance_imports(actor_id,actor_role,event_id,fingerprint,payload,expected,allow_new) values(p_actor,p_role,p_event,p_fingerprint,p_payload,p_expected,p_allow_new) returning * into p;
  end if;
  return jsonb_build_object('id',p.id,'expires_at',p.expires_at);
end;
$target$;target_hash:='af79664ef92713c966756a46847dab63';end if;
if md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10)))='2506ca86b4e327937182a74099363aeb' then target_body:=$target$
declare p public.ai_attendance_imports;
begin
  perform pg_advisory_xact_lock_shared(hashtextextended('tayo.opening.upgrade',0));
  if exists(select 1 from jsonb_array_elements(p_payload) r where r ? 'opening') and
    ((select md5(btrim(replace(prosrc,chr(13),''),chr(32)||chr(9)||chr(10))) from pg_proc where oid=to_regprocedure('public.confirm_ai_attendance(uuid,uuid)')) is distinct from '809732adf8ca6aefcf7d7734e1af8cd1' or not public.opening_enabled())
    then raise exception 'Opening upgrade changed; prepare again';end if;
  if not exists(select 1 from public.profiles where id=p_actor and role=p_role and role in ('owner','manager')) then raise exception 'Unauthorized' using errcode='42501'; end if;
  perform pg_advisory_xact_lock(hashtextextended(p_actor::text||p_fingerprint,0));
  if exists(select 1 from jsonb_array_elements(p_payload) r where r ? 'opening') then
  select * into p from public.ai_attendance_imports i where actor_id=p_actor and actor_role=p_role and fingerprint=p_fingerprint and (
    (status='succeeded' and not exists(
      select 1 from jsonb_array_elements(p_payload) r where not exists(
        select 1 from public.event_assignments a where a.event_id=p_event and a.employee_id=(r->>'employee_id')::uuid
          and a.work_start=(r->>'work_start')::timestamptz and a.work_end=(r->>'work_end')::timestamptz
          and (not (r ? 'opening') or (a.pay_type='hourly' and a.hourly_rate=(r->>'opening_rate')::numeric and public.attendance_opening_applied(p_event,a.employee_id)))
      )
    )) or (status='pending' and expires_at>now() and expected=p_expected and allow_new=p_allow_new)
  ) order by created_at desc limit 1;
  else
  select * into p from public.ai_attendance_imports where actor_id=p_actor and fingerprint=p_fingerprint and (status='succeeded' or (status='pending' and expires_at>now() and expected=p_expected)) order by created_at desc limit 1;
  end if;
  if p.id is null then
    if (select count(*) from public.ai_attendance_imports where actor_id=p_actor and created_at>now()-interval '1 hour')>=100 then raise exception 'Too many previews'; end if;
    insert into public.ai_attendance_imports(actor_id,actor_role,event_id,fingerprint,payload,expected,allow_new) values(p_actor,p_role,p_event,p_fingerprint,p_payload,p_expected,p_allow_new) returning * into p;
  end if;
  return jsonb_build_object('id',p.id,'expires_at',p.expires_at);
end;
$target$;target_hash:='789275960c1f857292d6e4e2c0543958';end if;
 if target_body is null then raise exception 'Unrecognized opening source';end if;
 owner_before:=p.proowner;acl_before:=p.proacl;
 definition:=replace(pg_get_functiondef(p.oid),p.prosrc,target_body);execute definition;
 select * into p from pg_proc where oid='public.register_ai_attendance(uuid,text,uuid,jsonb,jsonb,text,boolean)'::regprocedure;
 if md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10)))<>target_hash or p.proowner<>owner_before or p.proacl is distinct from acl_before or p.proconfig is distinct from ARRAY['search_path=""','statement_timeout=8s']::text[] or p.prosecdef then raise exception 'Opening postcondition failed';end if;
end;$upgrade$;
do $upgrade$
declare p pg_proc; definition text; owner_before oid; acl_before aclitem[]; target_body text; target_hash text;
begin
 select * into p from pg_proc where oid='public.confirm_ai_attendance(uuid,uuid)'::regprocedure;
 if md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10))) in ('809732adf8ca6aefcf7d7734e1af8cd1') then return;end if;
 if md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10)))='79060efacca695d7f86f90ba751ac628' then target_body:=$target$
declare p public.ai_attendance_imports; live_role text; ids uuid[]; r jsonb; a public.event_assignments; old_value jsonb; eid uuid; s timestamptz; e timestamptz; d date; opening boolean; base numeric; final_rate numeric;
begin
  perform pg_advisory_xact_lock_shared(hashtextextended('tayo.opening.upgrade',0));
  select role into live_role from public.profiles where id=p_actor for share;
  select * into p from public.ai_attendance_imports where id=p_proposal and actor_id=p_actor for update;
  if p.id is null or live_role not in ('owner','manager') or live_role is distinct from p.actor_role then return jsonb_build_object('status','forbidden'); end if;
  if p.status='succeeded' then return jsonb_build_object('status','succeeded','eventId',p.event_id,'replayed',true); end if;
  if p.status<>'pending' then return jsonb_build_object('status',p.status); end if;
  if p.expires_at<=now() then update public.ai_attendance_imports set status='expired' where id=p.id; return jsonb_build_object('status','expired'); end if;
  -- Serializes against all existing assignment API paths, including inserts without unique constraints.
  lock table public.event_assignments in share row exclusive mode;
  select event_date into d from public.events where id=p.event_id for update;
  select array_agg((v->>'employee_id')::uuid order by v->>'employee_id') into ids from jsonb_array_elements(p.payload) v;
  if coalesce(array_length(ids,1),0) not between 1 and 200 or (select count(distinct x) from unnest(ids) x)<>array_length(ids,1) then raise exception 'Invalid employees'; end if;
  perform id from public.employees where id=any(ids) order by id for update;
  if public.ai_attendance_snapshot(p.event_id,ids) is distinct from p.expected then update public.ai_attendance_imports set status='stale' where id=p.id; return jsonb_build_object('status','stale'); end if;
  for r in select value from jsonb_array_elements(p.payload) loop
    if exists(select 1 from jsonb_object_keys(r) k where not(k=any(array['employee_id','work_start','work_end','minutes','note','opening','opening_rate']))) then raise exception 'Forbidden field'; end if;
    eid := (r->>'employee_id')::uuid; s := (r->>'work_start')::timestamptz; e := (r->>'work_end')::timestamptz;
    if d is null or s is null or e is null or e<=s or e-s>interval '16 hours' or (s at time zone 'Asia/Jerusalem')::date<>d or (e at time zone 'Asia/Jerusalem')::date not in (d,d+1) or ((e at time zone 'Asia/Jerusalem')::date=d+1 and (e at time zone 'Asia/Jerusalem')::time>='12:00') then raise exception 'Invalid times'; end if;
    if not exists(select 1 from public.employees where id=eid and active) then raise exception 'Inactive employee'; end if;
    if (select count(*) from public.event_assignments where event_id=p.event_id and employee_id=eid)>1 then raise exception 'Duplicate assignments'; end if;
    if exists(select 1 from public.event_assignments where employee_id=eid and event_id<>p.event_id and work_start<e and (work_end is null or work_end>s)) then raise exception 'Overlapping attendance'; end if;
    select * into a from public.event_assignments where event_id=p.event_id and employee_id=eid;
    if exists(select 1 from public.whatsapp_attendance_inbox q where q.proposal_id=p.id and q.report_type='attendance'
      and q.message_text ~ '(^|[^א-תA-Za-z0-9])פתיחה($|[^א-תA-Za-z0-9])'
      and not exists(select 1 from public.whatsapp_opening_legacy l where l.inbox_id=q.id and l.proposal_id=p.id))
      and not exists(select 1 from jsonb_array_elements(p.payload) item where item->'opening'='true'::jsonb)
      then raise exception 'OPENING_WORKER_REQUIRED';end if;
    opening := r ? 'opening';
    if opening then
      if not public.opening_enabled() or not public.opening_auth_active(p_actor,true) then raise exception 'OPENING_DISABLED_OR_REVOKED';end if;
      perform s.phone from public.whatsapp_attendance_senders s join public.whatsapp_attendance_inbox q on q.phone=s.phone where q.proposal_id=p.id for share of s;
      if exists(select 1 from public.whatsapp_attendance_inbox q where q.proposal_id=p.id and not public.opening_actor_active(p_actor,q.phone,true)) then raise exception 'OPENING_DISABLED_OR_REVOKED';end if;
      if exists(select 1 from public.whatsapp_attendance_inbox where proposal_id=p.id) and current_setting('tayo.opening.decision_bridge',true) is distinct from 'v1' then raise exception 'OPENING_BUTTON_REQUIRED';end if;
      if live_role <> 'owner' or r->'opening' <> 'true'::jsonb or not (r ? 'opening_rate') or jsonb_typeof(r->'opening_rate') <> 'number' then raise exception 'Invalid opening authorization'; end if;
      select default_hourly_rate into base from public.employees where id=eid;
      final_rate := base+5.00;
      if base is null or base<0 or (r->>'opening_rate')::numeric is distinct from final_rate then raise exception 'Opening rate mismatch'; end if;
      if a.id is not null and (a.pay_type<>'hourly' or (a.hourly_rate<>base and not public.attendance_opening_applied(p.event_id,eid))) then raise exception 'Opening requires pay clarification'; end if;
    elsif r ? 'opening_rate' then raise exception 'Opening flag required';
    end if;
    old_value := case when a.id is null then null else jsonb_build_object('work_start',a.work_start,'work_end',a.work_end,'notes',a.notes,'pay_type',a.pay_type,'hourly_rate',a.hourly_rate,'fixed_pay',a.fixed_pay) end;
    if a.id is null then
      if not p.allow_new then raise exception 'Assignment approval required'; end if;
      insert into public.event_assignments(event_id,employee_id,event_role,role,is_manager,pay_type,hourly_rate,fixed_pay,work_start,work_end,notes)
      select p.event_id,eid,'bartender','bartender',false,'hourly',case when opening then final_rate else default_hourly_rate end,null,s,e,nullif(r->>'note','') from public.employees where id=eid returning * into a;
    else
      update public.event_assignments set work_start=s,work_end=e,hourly_rate=case when opening then final_rate else hourly_rate end,notes=case when coalesce(r->>'note','')='' or coalesce(notes,'') like '%'||(r->>'note')||'%' then notes else concat_ws('; ',nullif(notes,''),r->>'note') end where id=a.id returning * into a;
    end if;
    insert into public.ai_attendance_audit(import_id,actor_id,assignment_id,before_values,after_values) values(p.id,p_actor,a.id,old_value,jsonb_build_object('work_start',a.work_start,'work_end',a.work_end,'notes',a.notes,'pay_type',a.pay_type,'hourly_rate',a.hourly_rate,'fixed_pay',a.fixed_pay) || case when opening then jsonb_build_object('opening_policy','opening_v1','opening_base',base) else '{}'::jsonb end);
  end loop;
  update public.ai_attendance_imports set status='succeeded' where id=p.id;
  insert into public.ai_action_audit(actor_id,action,target_id,outcome) values(p_actor,'import_attendance',p.event_id,'succeeded');
  return jsonb_build_object('status','succeeded','eventId',p.event_id,'replayed',false);
end;
$target$;target_hash:='809732adf8ca6aefcf7d7734e1af8cd1';end if;
 if target_body is null then raise exception 'Unrecognized opening source';end if;
 owner_before:=p.proowner;acl_before:=p.proacl;
 definition:=replace(pg_get_functiondef(p.oid),p.prosrc,target_body);execute definition;
 select * into p from pg_proc where oid='public.confirm_ai_attendance(uuid,uuid)'::regprocedure;
 if md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10)))<>target_hash or p.proowner<>owner_before or p.proacl is distinct from acl_before or p.proconfig is distinct from ARRAY['search_path=""','statement_timeout=12s']::text[] or p.prosecdef then raise exception 'Opening postcondition failed';end if;
end;$upgrade$;
do $postflight$ declare failures text;begin
 select string_agg(check_name,', ') into failures from (select 'register_ai_attendance'::text check_name,
 case when p.oid is not null and not p.prosecdef and not p.proretset and p.prorettype='jsonb'::regtype and p.prolang=(select oid from pg_language where lanname='plpgsql') and p.provolatile='v' and pg_get_userbyid(p.proowner)='postgres'
    and has_function_privilege('service_role',p.oid,'EXECUTE')
    and not has_function_privilege('anon',p.oid,'EXECUTE') and not has_function_privilege('authenticated',p.oid,'EXECUTE')
    and not exists(select 1 from aclexplode(coalesce(p.proacl,acldefault('f',p.proowner))) acl where acl.grantee not in (p.proowner,'service_role'::regrole) and acl.privilege_type='EXECUTE') and p.proconfig=ARRAY['search_path=""','statement_timeout=8s']::text[] and md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10))) in ('af79664ef92713c966756a46847dab63','789275960c1f857292d6e4e2c0543958') and (select count(*) from pg_proc q where q.pronamespace='public'::regnamespace and q.proname='register_ai_attendance')=1 then 'PASS' else 'FAIL' end status,
 jsonb_build_object('signature','public.register_ai_attendance(uuid,text,uuid,jsonb,jsonb,text,boolean)','body_md5',md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10))),'owner',pg_get_userbyid(p.proowner),'config',p.proconfig)::text details
 from (select 1) seed left join pg_proc p on p.oid=to_regprocedure('public.register_ai_attendance(uuid,text,uuid,jsonb,jsonb,text,boolean)')
union all
select 'confirm_ai_attendance'::text check_name,
 case when p.oid is not null and not p.prosecdef and not p.proretset and p.prorettype='jsonb'::regtype and p.prolang=(select oid from pg_language where lanname='plpgsql') and p.provolatile='v' and pg_get_userbyid(p.proowner)='postgres'
    and has_function_privilege('service_role',p.oid,'EXECUTE')
    and not has_function_privilege('anon',p.oid,'EXECUTE') and not has_function_privilege('authenticated',p.oid,'EXECUTE')
    and not exists(select 1 from aclexplode(coalesce(p.proacl,acldefault('f',p.proowner))) acl where acl.grantee not in (p.proowner,'service_role'::regrole) and acl.privilege_type='EXECUTE') and p.proconfig=ARRAY['search_path=""','statement_timeout=12s']::text[] and md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10))) in ('809732adf8ca6aefcf7d7734e1af8cd1') and (select count(*) from pg_proc q where q.pronamespace='public'::regnamespace and q.proname='confirm_ai_attendance')=1 then 'PASS' else 'FAIL' end status,
 jsonb_build_object('signature','public.confirm_ai_attendance(uuid,uuid)','body_md5',md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10))),'owner',pg_get_userbyid(p.proowner),'config',p.proconfig)::text details
 from (select 1) seed left join pg_proc p on p.oid=to_regprocedure('public.confirm_ai_attendance(uuid,uuid)')
union all
select 'opening_proof',case when to_regprocedure('public.attendance_opening_applied(uuid,uuid)') is not null and (case when not exists(select 1 from pg_proc where pronamespace='public'::regnamespace and proname='attendance_opening_applied') then 'PASS' when (select count(*) from pg_proc where pronamespace='public'::regnamespace and proname='attendance_opening_applied')=1 and exists(select 1 from pg_proc p where oid=to_regprocedure('public.attendance_opening_applied(uuid,uuid)') and md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10)))='15e3b4f08a4af4d34f9d0b5bdee4eaed' and not p.prosecdef and p.provolatile='s' and p.prorettype='boolean'::regtype and not p.proretset and p.prolang=(select oid from pg_language where lanname='sql') and p.proconfig=ARRAY['search_path=""']::text[] and pg_get_userbyid(p.proowner)='postgres' and has_function_privilege('service_role',p.oid,'EXECUTE') and not has_function_privilege('anon',p.oid,'EXECUTE') and not has_function_privilege('authenticated',p.oid,'EXECUTE') and not exists(select 1 from aclexplode(coalesce(p.proacl,acldefault('f',p.proowner))) a where a.grantee=0 and a.privilege_type='EXECUTE')) then 'PASS' else 'FAIL' end)='PASS' then 'PASS' else 'FAIL' end,'Installed proof required'
union all
select 'opening_auth_active',case when not exists(select 1 from pg_proc where pronamespace='public'::regnamespace and proname='opening_auth_active') then 'FAIL' when (select count(*) from pg_proc where pronamespace='public'::regnamespace and proname='opening_auth_active')=1 and exists(select 1 from pg_proc p where oid=to_regprocedure('public.opening_auth_active(uuid,boolean)') and md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10)))='cc1268203d9b345e1f66d2b0072bed75' and p.prosecdef=true and not p.proretset and p.prolang=(select oid from pg_language where lanname='plpgsql') and p.provolatile='v' and p.prorettype='boolean'::regtype and p.proconfig=ARRAY['search_path=""']::text[] and pg_get_userbyid(p.proowner)='postgres' and has_function_privilege('service_role',p.oid,'EXECUTE') and not has_function_privilege('anon',p.oid,'EXECUTE') and not has_function_privilege('authenticated',p.oid,'EXECUTE') and not exists(select 1 from aclexplode(coalesce(p.proacl,acldefault('f',p.proowner))) a where a.grantee not in(p.proowner,'service_role'::regrole) and a.privilege_type='EXECUTE')) then 'PASS' else 'FAIL' end,'Exact reviewed protocol source or expected missing'
union all
select 'opening_actor_active',case when not exists(select 1 from pg_proc where pronamespace='public'::regnamespace and proname='opening_actor_active') then 'FAIL' when (select count(*) from pg_proc where pronamespace='public'::regnamespace and proname='opening_actor_active')=1 and exists(select 1 from pg_proc p where oid=to_regprocedure('public.opening_actor_active(uuid,text,boolean)') and md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10)))='361dc2ef090b60f38b7e5c9e51af5681' and p.prosecdef=false and not p.proretset and p.prolang=(select oid from pg_language where lanname='sql') and p.provolatile='s' and p.prorettype='boolean'::regtype and p.proconfig=ARRAY['search_path=""']::text[] and pg_get_userbyid(p.proowner)='postgres' and has_function_privilege('service_role',p.oid,'EXECUTE') and not has_function_privilege('anon',p.oid,'EXECUTE') and not has_function_privilege('authenticated',p.oid,'EXECUTE') and not exists(select 1 from aclexplode(coalesce(p.proacl,acldefault('f',p.proowner))) a where a.grantee not in(p.proowner,'service_role'::regrole) and a.privilege_type='EXECUTE')) then 'PASS' else 'FAIL' end,'Exact reviewed protocol source or expected missing'
union all
select 'opening_enabled',case when not exists(select 1 from pg_proc where pronamespace='public'::regnamespace and proname='opening_enabled') then 'FAIL' when (select count(*) from pg_proc where pronamespace='public'::regnamespace and proname='opening_enabled')=1 and exists(select 1 from pg_proc p where oid=to_regprocedure('public.opening_enabled()') and md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10)))='07b82747afc1890dae2e4d3f3ab275e0' and p.prosecdef=false and not p.proretset and p.prolang=(select oid from pg_language where lanname='sql') and p.provolatile='s' and p.prorettype='boolean'::regtype and p.proconfig=ARRAY['search_path=""']::text[] and pg_get_userbyid(p.proowner)='postgres' and has_function_privilege('service_role',p.oid,'EXECUTE') and not has_function_privilege('anon',p.oid,'EXECUTE') and not has_function_privilege('authenticated',p.oid,'EXECUTE') and not exists(select 1 from aclexplode(coalesce(p.proacl,acldefault('f',p.proowner))) a where a.grantee not in(p.proowner,'service_role'::regrole) and a.privilege_type='EXECUTE')) then 'PASS' else 'FAIL' end,'Exact reviewed protocol source or expected missing'
union all
select 'opening_report_protected',case when not exists(select 1 from pg_proc where pronamespace='public'::regnamespace and proname='opening_report_protected') then 'FAIL' when (select count(*) from pg_proc where pronamespace='public'::regnamespace and proname='opening_report_protected')=1 and exists(select 1 from pg_proc p where oid=to_regprocedure('public.opening_report_protected(uuid)') and md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10)))='2a6cf2210758accebf14e4e78c47fefa' and p.prosecdef=false and not p.proretset and p.prolang=(select oid from pg_language where lanname='sql') and p.provolatile='s' and p.prorettype='boolean'::regtype and p.proconfig=ARRAY['search_path=""']::text[] and pg_get_userbyid(p.proowner)='postgres' and has_function_privilege('service_role',p.oid,'EXECUTE') and not has_function_privilege('anon',p.oid,'EXECUTE') and not has_function_privilege('authenticated',p.oid,'EXECUTE') and not exists(select 1 from aclexplode(coalesce(p.proacl,acldefault('f',p.proowner))) a where a.grantee not in(p.proowner,'service_role'::regrole) and a.privilege_type='EXECUTE')) then 'PASS' else 'FAIL' end,'Exact reviewed protocol source or expected missing'
union all
select 'opening_inbox_fence',case when not exists(select 1 from pg_proc where pronamespace='public'::regnamespace and proname='opening_inbox_fence') then 'FAIL' when (select count(*) from pg_proc where pronamespace='public'::regnamespace and proname='opening_inbox_fence')=1 and exists(select 1 from pg_proc p where oid=to_regprocedure('public.opening_inbox_fence()') and md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10)))='9aabbda42c081ac295c070a6a755f1e1' and p.prosecdef=false and not p.proretset and p.prolang=(select oid from pg_language where lanname='plpgsql') and p.provolatile='v' and p.prorettype='trigger'::regtype and p.proconfig=ARRAY['search_path=""']::text[] and pg_get_userbyid(p.proowner)='postgres' and has_function_privilege('service_role',p.oid,'EXECUTE') and not has_function_privilege('anon',p.oid,'EXECUTE') and not has_function_privilege('authenticated',p.oid,'EXECUTE') and not exists(select 1 from aclexplode(coalesce(p.proacl,acldefault('f',p.proowner))) a where a.grantee not in(p.proowner,'service_role'::regrole) and a.privilege_type='EXECUTE')) then 'PASS' else 'FAIL' end,'Exact reviewed protocol source or expected missing'
union all
select 'opening_receipt_fence',case when not exists(select 1 from pg_proc where pronamespace='public'::regnamespace and proname='opening_receipt_fence') then 'FAIL' when (select count(*) from pg_proc where pronamespace='public'::regnamespace and proname='opening_receipt_fence')=1 and exists(select 1 from pg_proc p where oid=to_regprocedure('public.opening_receipt_fence()') and md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10)))='e1c65f14148e4a8fb4f31780ac7a2bbe' and p.prosecdef=false and not p.proretset and p.prolang=(select oid from pg_language where lanname='plpgsql') and p.provolatile='v' and p.prorettype='trigger'::regtype and p.proconfig=ARRAY['search_path=""']::text[] and pg_get_userbyid(p.proowner)='postgres' and has_function_privilege('service_role',p.oid,'EXECUTE') and not has_function_privilege('anon',p.oid,'EXECUTE') and not has_function_privilege('authenticated',p.oid,'EXECUTE') and not exists(select 1 from aclexplode(coalesce(p.proacl,acldefault('f',p.proowner))) a where a.grantee not in(p.proowner,'service_role'::regrole) and a.privilege_type='EXECUTE')) then 'PASS' else 'FAIL' end,'Exact reviewed protocol source or expected missing'
union all
select 'opening_decision_fence',case when not exists(select 1 from pg_proc where pronamespace='public'::regnamespace and proname='opening_decision_fence') then 'FAIL' when (select count(*) from pg_proc where pronamespace='public'::regnamespace and proname='opening_decision_fence')=1 and exists(select 1 from pg_proc p where oid=to_regprocedure('public.opening_decision_fence()') and md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10)))='bd773c4b24c47015df844b0a91768cd3' and p.prosecdef=false and not p.proretset and p.prolang=(select oid from pg_language where lanname='plpgsql') and p.provolatile='v' and p.prorettype='trigger'::regtype and p.proconfig=ARRAY['search_path=""']::text[] and pg_get_userbyid(p.proowner)='postgres' and has_function_privilege('service_role',p.oid,'EXECUTE') and not has_function_privilege('anon',p.oid,'EXECUTE') and not has_function_privilege('authenticated',p.oid,'EXECUTE') and not exists(select 1 from aclexplode(coalesce(p.proacl,acldefault('f',p.proowner))) a where a.grantee not in(p.proowner,'service_role'::regrole) and a.privilege_type='EXECUTE')) then 'PASS' else 'FAIL' end,'Exact reviewed protocol source or expected missing'
union all
select 'opening_decision_seal',case when not exists(select 1 from pg_proc where pronamespace='public'::regnamespace and proname='opening_decision_seal') then 'FAIL' when (select count(*) from pg_proc where pronamespace='public'::regnamespace and proname='opening_decision_seal')=1 and exists(select 1 from pg_proc p where oid=to_regprocedure('public.opening_decision_seal()') and md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10)))='3eb0348f93d2003fe3d82c13bc26c9bf' and p.prosecdef=false and not p.proretset and p.prolang=(select oid from pg_language where lanname='plpgsql') and p.provolatile='v' and p.prorettype='trigger'::regtype and p.proconfig=ARRAY['search_path=""']::text[] and pg_get_userbyid(p.proowner)='postgres' and has_function_privilege('service_role',p.oid,'EXECUTE') and not has_function_privilege('anon',p.oid,'EXECUTE') and not has_function_privilege('authenticated',p.oid,'EXECUTE') and not exists(select 1 from aclexplode(coalesce(p.proacl,acldefault('f',p.proowner))) a where a.grantee not in(p.proowner,'service_role'::regrole) and a.privilege_type='EXECUTE')) then 'PASS' else 'FAIL' end,'Exact reviewed protocol source or expected missing'
union all
select 'opening_transport_failed',case when not exists(select 1 from pg_proc where pronamespace='public'::regnamespace and proname='opening_transport_failed') then 'FAIL' when (select count(*) from pg_proc where pronamespace='public'::regnamespace and proname='opening_transport_failed')=1 and exists(select 1 from pg_proc p where oid=to_regprocedure('public.opening_transport_failed()') and md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10)))='a840e5b1cd5f9aefe264758a56a07089' and p.prosecdef=false and not p.proretset and p.prolang=(select oid from pg_language where lanname='plpgsql') and p.provolatile='v' and p.prorettype='trigger'::regtype and p.proconfig=ARRAY['search_path=""']::text[] and pg_get_userbyid(p.proowner)='postgres' and has_function_privilege('service_role',p.oid,'EXECUTE') and not has_function_privilege('anon',p.oid,'EXECUTE') and not has_function_privilege('authenticated',p.oid,'EXECUTE') and not exists(select 1 from aclexplode(coalesce(p.proacl,acldefault('f',p.proowner))) a where a.grantee not in(p.proowner,'service_role'::regrole) and a.privilege_type='EXECUTE')) then 'PASS' else 'FAIL' end,'Exact reviewed protocol source or expected missing'
union all
select 'claim_whatsapp_opening_receipt',case when not exists(select 1 from pg_proc where pronamespace='public'::regnamespace and proname='claim_whatsapp_opening_receipt') then 'FAIL' when (select count(*) from pg_proc where pronamespace='public'::regnamespace and proname='claim_whatsapp_opening_receipt')=1 and exists(select 1 from pg_proc p where oid=to_regprocedure('public.claim_whatsapp_opening_receipt()') and md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10)))='b8da9ba696f44b96c4ae48516072a491' and p.prosecdef=false and not p.proretset and p.prolang=(select oid from pg_language where lanname='plpgsql') and p.provolatile='v' and p.prorettype='jsonb'::regtype and p.proconfig=ARRAY['search_path=""']::text[] and pg_get_userbyid(p.proowner)='postgres' and has_function_privilege('service_role',p.oid,'EXECUTE') and not has_function_privilege('anon',p.oid,'EXECUTE') and not has_function_privilege('authenticated',p.oid,'EXECUTE') and not exists(select 1 from aclexplode(coalesce(p.proacl,acldefault('f',p.proowner))) a where a.grantee not in(p.proowner,'service_role'::regrole) and a.privilege_type='EXECUTE')) then 'PASS' else 'FAIL' end,'Exact reviewed protocol source or expected missing'
union all
select 'authorize_whatsapp_opening_receipt',case when not exists(select 1 from pg_proc where pronamespace='public'::regnamespace and proname='authorize_whatsapp_opening_receipt') then 'FAIL' when (select count(*) from pg_proc where pronamespace='public'::regnamespace and proname='authorize_whatsapp_opening_receipt')=1 and exists(select 1 from pg_proc p where oid=to_regprocedure('public.authorize_whatsapp_opening_receipt(uuid,uuid)') and md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10)))='e1b257a4e391b9985f9a55ba0d29ff77' and p.prosecdef=false and not p.proretset and p.prolang=(select oid from pg_language where lanname='sql') and p.provolatile='s' and p.prorettype='boolean'::regtype and p.proconfig=ARRAY['search_path=""']::text[] and pg_get_userbyid(p.proowner)='postgres' and has_function_privilege('service_role',p.oid,'EXECUTE') and not has_function_privilege('anon',p.oid,'EXECUTE') and not has_function_privilege('authenticated',p.oid,'EXECUTE') and not exists(select 1 from aclexplode(coalesce(p.proacl,acldefault('f',p.proowner))) a where a.grantee not in(p.proowner,'service_role'::regrole) and a.privilege_type='EXECUTE')) then 'PASS' else 'FAIL' end,'Exact reviewed protocol source or expected missing'
union all
select 'ack_whatsapp_opening_receipt',case when not exists(select 1 from pg_proc where pronamespace='public'::regnamespace and proname='ack_whatsapp_opening_receipt') then 'FAIL' when (select count(*) from pg_proc where pronamespace='public'::regnamespace and proname='ack_whatsapp_opening_receipt')=1 and exists(select 1 from pg_proc p where oid=to_regprocedure('public.ack_whatsapp_opening_receipt(uuid,uuid,text,boolean,int)') and md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10)))='c2614ba9c648bba53e3ce5262828aebc' and p.prosecdef=false and not p.proretset and p.prolang=(select oid from pg_language where lanname='plpgsql') and p.provolatile='v' and p.prorettype='boolean'::regtype and p.proconfig=ARRAY['search_path=""']::text[] and pg_get_userbyid(p.proowner)='postgres' and has_function_privilege('service_role',p.oid,'EXECUTE') and not has_function_privilege('anon',p.oid,'EXECUTE') and not has_function_privilege('authenticated',p.oid,'EXECUTE') and not exists(select 1 from aclexplode(coalesce(p.proacl,acldefault('f',p.proowner))) a where a.grantee not in(p.proowner,'service_role'::regrole) and a.privilege_type='EXECUTE')) then 'PASS' else 'FAIL' end,'Exact reviewed protocol source or expected missing'
union all
select 'claim_whatsapp_opening_decision',case when not exists(select 1 from pg_proc where pronamespace='public'::regnamespace and proname='claim_whatsapp_opening_decision') then 'FAIL' when (select count(*) from pg_proc where pronamespace='public'::regnamespace and proname='claim_whatsapp_opening_decision')=1 and exists(select 1 from pg_proc p where oid=to_regprocedure('public.claim_whatsapp_opening_decision()') and md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10)))='bef4a2b0453316119d4f6db0831ce741' and p.prosecdef=false and not p.proretset and p.prolang=(select oid from pg_language where lanname='plpgsql') and p.provolatile='v' and p.prorettype='jsonb'::regtype and p.proconfig=ARRAY['search_path=""']::text[] and pg_get_userbyid(p.proowner)='postgres' and has_function_privilege('service_role',p.oid,'EXECUTE') and not has_function_privilege('anon',p.oid,'EXECUTE') and not has_function_privilege('authenticated',p.oid,'EXECUTE') and not exists(select 1 from aclexplode(coalesce(p.proacl,acldefault('f',p.proowner))) a where a.grantee not in(p.proowner,'service_role'::regrole) and a.privilege_type='EXECUTE')) then 'PASS' else 'FAIL' end,'Exact reviewed protocol source or expected missing'
union all
select 'execute_whatsapp_opening_decision',case when not exists(select 1 from pg_proc where pronamespace='public'::regnamespace and proname='execute_whatsapp_opening_decision') then 'FAIL' when (select count(*) from pg_proc where pronamespace='public'::regnamespace and proname='execute_whatsapp_opening_decision')=1 and exists(select 1 from pg_proc p where oid=to_regprocedure('public.execute_whatsapp_opening_decision(uuid,uuid)') and md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10)))='25b38687bb3f45a38153a9aa14d1d7e0' and p.prosecdef=false and not p.proretset and p.prolang=(select oid from pg_language where lanname='plpgsql') and p.provolatile='v' and p.prorettype='jsonb'::regtype and p.proconfig=ARRAY['search_path=""','statement_timeout=20s']::text[] and pg_get_userbyid(p.proowner)='postgres' and has_function_privilege('service_role',p.oid,'EXECUTE') and not has_function_privilege('anon',p.oid,'EXECUTE') and not has_function_privilege('authenticated',p.oid,'EXECUTE') and not exists(select 1 from aclexplode(coalesce(p.proacl,acldefault('f',p.proowner))) a where a.grantee not in(p.proowner,'service_role'::regrole) and a.privilege_type='EXECUTE')) then 'PASS' else 'FAIL' end,'Exact reviewed protocol source or expected missing'
union all
select 'set_whatsapp_opening_control',case when not exists(select 1 from pg_proc where pronamespace='public'::regnamespace and proname='set_whatsapp_opening_control') then 'FAIL' when (select count(*) from pg_proc where pronamespace='public'::regnamespace and proname='set_whatsapp_opening_control')=1 and exists(select 1 from pg_proc p where oid=to_regprocedure('public.set_whatsapp_opening_control(uuid,boolean)') and md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10)))='068d9cea8475bbaf699abb65789dd33f' and p.prosecdef=false and not p.proretset and p.prolang=(select oid from pg_language where lanname='plpgsql') and p.provolatile='v' and p.prorettype='jsonb'::regtype and p.proconfig=ARRAY['search_path=""']::text[] and pg_get_userbyid(p.proowner)='postgres' and has_function_privilege('service_role',p.oid,'EXECUTE') and not has_function_privilege('anon',p.oid,'EXECUTE') and not has_function_privilege('authenticated',p.oid,'EXECUTE') and not exists(select 1 from aclexplode(coalesce(p.proacl,acldefault('f',p.proowner))) a where a.grantee not in(p.proowner,'service_role'::regrole) and a.privilege_type='EXECUTE')) then 'PASS' else 'FAIL' end,'Exact reviewed protocol source or expected missing'
union all
select 'schema.'||v.t||'.'||v.n,case when a.attname is not null and format_type(a.atttypid,a.atttypmod)=v.typ and (not v.nn or a.attnotnull) then 'PASS' else 'FAIL' end,jsonb_build_object('expected',v.typ,'actual',format_type(a.atttypid,a.atttypmod),'required_not_null',v.nn)::text from (values ('ai_action_audit','actor_id','uuid',false),('ai_action_audit','action','text',false),('ai_action_audit','target_id','uuid',false),('ai_action_audit','outcome','text',false),('ai_attendance_audit','id','bigint',true),('ai_attendance_audit','import_id','uuid',true),('ai_attendance_audit','actor_id','uuid',true),('ai_attendance_audit','assignment_id','uuid',true),('ai_attendance_audit','before_values','jsonb',false),('ai_attendance_audit','after_values','jsonb',true),('ai_attendance_audit','occurred_at','timestamp with time zone',true),('ai_attendance_imports','id','uuid',true),('ai_attendance_imports','actor_id','uuid',true),('ai_attendance_imports','actor_role','text',true),('ai_attendance_imports','event_id','uuid',true),('ai_attendance_imports','fingerprint','text',true),('ai_attendance_imports','payload','jsonb',true),('ai_attendance_imports','expected','jsonb',true),('ai_attendance_imports','allow_new','boolean',true),('ai_attendance_imports','created_at','timestamp with time zone',true),('ai_attendance_imports','expires_at','timestamp with time zone',true),('ai_attendance_imports','status','text',true),('employees','id','uuid',true),('employees','full_name','text',true),('employees','active','boolean',true),('employees','default_hourly_rate','numeric(10,2)',true),('event_assignments','id','uuid',true),('event_assignments','event_id','uuid',true),('event_assignments','employee_id','uuid',true),('event_assignments','role','text',true),('event_assignments','is_manager','boolean',true),('event_assignments','created_at','timestamp with time zone',true),('event_assignments','event_role','text',true),('event_assignments','pay_type','text',true),('event_assignments','hourly_rate','numeric(10,2)',false),('event_assignments','fixed_pay','numeric(10,2)',false),('event_assignments','work_start','timestamp with time zone',false),('event_assignments','work_end','timestamp with time zone',false),('event_assignments','notes','text',false),('event_assignments','updated_at','timestamp with time zone',true),('profiles','id','uuid',true),('profiles','role','text',true),('whatsapp_attendance_audit','id','bigint',true),('whatsapp_attendance_audit','actor_id','uuid',false),('whatsapp_attendance_audit','inbox_id','uuid',false),('whatsapp_attendance_audit','action','text',true),('whatsapp_attendance_audit','occurred_at','timestamp with time zone',true),('whatsapp_attendance_decisions','id','uuid',true),('whatsapp_attendance_decisions','provider_message_id','text',true),('whatsapp_attendance_decisions','inbox_id','uuid',true),('whatsapp_attendance_decisions','phone','text',true),('whatsapp_attendance_decisions','actor_id','uuid',true),('whatsapp_attendance_decisions','decision','text',true),('whatsapp_attendance_decisions','token','uuid',true),('whatsapp_attendance_decisions','message_at','timestamp with time zone',true),('whatsapp_attendance_decisions','received_at','timestamp with time zone',true),('whatsapp_attendance_decisions','status','text',true),('whatsapp_attendance_decisions','attempts','integer',true),('whatsapp_attendance_decisions','lease_token','uuid',false),('whatsapp_attendance_decisions','lease_until','timestamp with time zone',false),('whatsapp_attendance_decisions','result','jsonb',false),('whatsapp_attendance_decisions','source_type','text',false),('whatsapp_attendance_decisions','reply_context_message_id','text',false),('whatsapp_attendance_inbox','id','uuid',true),('whatsapp_attendance_inbox','provider_message_id','text',true),('whatsapp_attendance_inbox','phone','text',true),('whatsapp_attendance_inbox','actor_id','uuid',true),('whatsapp_attendance_inbox','phone_number_id','text',true),('whatsapp_attendance_inbox','message_text','text',true),('whatsapp_attendance_inbox','message_at','timestamp with time zone',true),('whatsapp_attendance_inbox','received_at','timestamp with time zone',true),('whatsapp_attendance_inbox','status','text',true),('whatsapp_attendance_inbox','attempts','integer',true),('whatsapp_attendance_inbox','available_at','timestamp with time zone',true),('whatsapp_attendance_inbox','lease_token','uuid',false),('whatsapp_attendance_inbox','lease_until','timestamp with time zone',false),('whatsapp_attendance_inbox','extracted','jsonb',false),('whatsapp_attendance_inbox','preview','jsonb',false),('whatsapp_attendance_inbox','proposal_id','uuid',false),('whatsapp_attendance_inbox','reviewed_by','uuid',false),('whatsapp_attendance_inbox','approved_at','timestamp with time zone',false),('whatsapp_attendance_inbox','event_id','uuid',false),('whatsapp_attendance_inbox','error_code','text',false),('whatsapp_attendance_inbox','confirmation_token','uuid',false),('whatsapp_attendance_inbox','confirmation_proposal','uuid',false),('whatsapp_attendance_inbox','confirmation_expires_at','timestamp with time zone',false),('whatsapp_attendance_inbox','confirmation_code','text',false),('whatsapp_attendance_inbox','approval_result','jsonb',false),('whatsapp_attendance_inbox','report_type','text',true),('whatsapp_attendance_receipts','id','uuid',true),('whatsapp_attendance_receipts','inbox_id','uuid',true),('whatsapp_attendance_receipts','phone','text',true),('whatsapp_attendance_receipts','message_at','timestamp with time zone',true),('whatsapp_attendance_receipts','status','text',true),('whatsapp_attendance_receipts','attempts','integer',true),('whatsapp_attendance_receipts','available_at','timestamp with time zone',true),('whatsapp_attendance_receipts','lease_token','uuid',false),('whatsapp_attendance_receipts','lease_until','timestamp with time zone',false),('whatsapp_attendance_receipts','provider_message_id','text',false),('whatsapp_attendance_receipts','error_code','text',false),('whatsapp_attendance_receipts','sent_at','timestamp with time zone',false),('whatsapp_attendance_receipts','kind','text',true),('whatsapp_attendance_receipts','dedupe_key','text',true),('whatsapp_attendance_receipts','body','text',false),('whatsapp_attendance_receipts','message_payload','jsonb',false),('whatsapp_attendance_receipts','part_index','integer',true),('whatsapp_attendance_receipts','created_at','timestamp with time zone',true),('whatsapp_attendance_senders','phone','text',true),('whatsapp_attendance_senders','user_id','uuid',true),('whatsapp_attendance_senders','enabled','boolean',true),('whatsapp_attendance_senders','auto_save','boolean',true),('whatsapp_attendance_senders','updated_by','uuid',true),('whatsapp_attendance_senders','updated_at','timestamp with time zone',true)) v(t,n,typ,nn) left join pg_attribute a on a.attrelid=to_regclass('public.'||v.t) and a.attname=v.n and not a.attisdropped
union all
select 'unique.profiles.0',case when exists(select 1 from pg_index i where i.indrelid=to_regclass('public.profiles') and i.indisunique and i.indisvalid and i.indisready and i.indpred is null and i.indexprs is null and array(select a.attname::text from unnest(i.indkey) with ordinality k(num,ord) join pg_attribute a on a.attrelid=i.indrelid and a.attnum=k.num where k.ord<=i.indnkeyatts order by k.ord)=ARRAY['id']::text[]) then 'PASS' else 'FAIL' end,'id'
union all
select 'unique.employees.1',case when exists(select 1 from pg_index i where i.indrelid=to_regclass('public.employees') and i.indisunique and i.indisvalid and i.indisready and i.indpred is null and i.indexprs is null and array(select a.attname::text from unnest(i.indkey) with ordinality k(num,ord) join pg_attribute a on a.attrelid=i.indrelid and a.attnum=k.num where k.ord<=i.indnkeyatts order by k.ord)=ARRAY['id']::text[]) then 'PASS' else 'FAIL' end,'id'
union all
select 'unique.event_assignments.2',case when exists(select 1 from pg_index i where i.indrelid=to_regclass('public.event_assignments') and i.indisunique and i.indisvalid and i.indisready and i.indpred is null and i.indexprs is null and array(select a.attname::text from unnest(i.indkey) with ordinality k(num,ord) join pg_attribute a on a.attrelid=i.indrelid and a.attnum=k.num where k.ord<=i.indnkeyatts order by k.ord)=ARRAY['id']::text[]) then 'PASS' else 'FAIL' end,'id'
union all
select 'unique.ai_attendance_imports.3',case when exists(select 1 from pg_index i where i.indrelid=to_regclass('public.ai_attendance_imports') and i.indisunique and i.indisvalid and i.indisready and i.indpred is null and i.indexprs is null and array(select a.attname::text from unnest(i.indkey) with ordinality k(num,ord) join pg_attribute a on a.attrelid=i.indrelid and a.attnum=k.num where k.ord<=i.indnkeyatts order by k.ord)=ARRAY['id']::text[]) then 'PASS' else 'FAIL' end,'id'
union all
select 'unique.ai_attendance_audit.4',case when exists(select 1 from pg_index i where i.indrelid=to_regclass('public.ai_attendance_audit') and i.indisunique and i.indisvalid and i.indisready and i.indpred is null and i.indexprs is null and array(select a.attname::text from unnest(i.indkey) with ordinality k(num,ord) join pg_attribute a on a.attrelid=i.indrelid and a.attnum=k.num where k.ord<=i.indnkeyatts order by k.ord)=ARRAY['id']::text[]) then 'PASS' else 'FAIL' end,'id'
union all
select 'unique.whatsapp_attendance_senders.5',case when exists(select 1 from pg_index i where i.indrelid=to_regclass('public.whatsapp_attendance_senders') and i.indisunique and i.indisvalid and i.indisready and i.indpred is null and i.indexprs is null and array(select a.attname::text from unnest(i.indkey) with ordinality k(num,ord) join pg_attribute a on a.attrelid=i.indrelid and a.attnum=k.num where k.ord<=i.indnkeyatts order by k.ord)=ARRAY['phone']::text[]) then 'PASS' else 'FAIL' end,'phone'
union all
select 'unique.whatsapp_attendance_inbox.6',case when exists(select 1 from pg_index i where i.indrelid=to_regclass('public.whatsapp_attendance_inbox') and i.indisunique and i.indisvalid and i.indisready and i.indpred is null and i.indexprs is null and array(select a.attname::text from unnest(i.indkey) with ordinality k(num,ord) join pg_attribute a on a.attrelid=i.indrelid and a.attnum=k.num where k.ord<=i.indnkeyatts order by k.ord)=ARRAY['id']::text[]) then 'PASS' else 'FAIL' end,'id'
union all
select 'unique.whatsapp_attendance_inbox.7',case when exists(select 1 from pg_index i where i.indrelid=to_regclass('public.whatsapp_attendance_inbox') and i.indisunique and i.indisvalid and i.indisready and i.indpred is null and i.indexprs is null and array(select a.attname::text from unnest(i.indkey) with ordinality k(num,ord) join pg_attribute a on a.attrelid=i.indrelid and a.attnum=k.num where k.ord<=i.indnkeyatts order by k.ord)=ARRAY['provider_message_id']::text[]) then 'PASS' else 'FAIL' end,'provider_message_id'
union all
select 'unique.whatsapp_attendance_receipts.8',case when exists(select 1 from pg_index i where i.indrelid=to_regclass('public.whatsapp_attendance_receipts') and i.indisunique and i.indisvalid and i.indisready and i.indpred is null and i.indexprs is null and array(select a.attname::text from unnest(i.indkey) with ordinality k(num,ord) join pg_attribute a on a.attrelid=i.indrelid and a.attnum=k.num where k.ord<=i.indnkeyatts order by k.ord)=ARRAY['id']::text[]) then 'PASS' else 'FAIL' end,'id'
union all
select 'unique.whatsapp_attendance_audit.9',case when exists(select 1 from pg_index i where i.indrelid=to_regclass('public.whatsapp_attendance_audit') and i.indisunique and i.indisvalid and i.indisready and i.indpred is null and i.indexprs is null and array(select a.attname::text from unnest(i.indkey) with ordinality k(num,ord) join pg_attribute a on a.attrelid=i.indrelid and a.attnum=k.num where k.ord<=i.indnkeyatts order by k.ord)=ARRAY['id']::text[]) then 'PASS' else 'FAIL' end,'id'
union all
select 'unique.whatsapp_attendance_receipts.10',case when exists(select 1 from pg_index i where i.indrelid=to_regclass('public.whatsapp_attendance_receipts') and i.indisunique and i.indisvalid and i.indisready and i.indpred is null and i.indexprs is null and array(select a.attname::text from unnest(i.indkey) with ordinality k(num,ord) join pg_attribute a on a.attrelid=i.indrelid and a.attnum=k.num where k.ord<=i.indnkeyatts order by k.ord)=ARRAY['dedupe_key']::text[]) then 'PASS' else 'FAIL' end,'dedupe_key'
union all
select 'unique.whatsapp_attendance_decisions.11',case when exists(select 1 from pg_index i where i.indrelid=to_regclass('public.whatsapp_attendance_decisions') and i.indisunique and i.indisvalid and i.indisready and i.indpred is null and i.indexprs is null and array(select a.attname::text from unnest(i.indkey) with ordinality k(num,ord) join pg_attribute a on a.attrelid=i.indrelid and a.attnum=k.num where k.ord<=i.indnkeyatts order by k.ord)=ARRAY['id']::text[]) then 'PASS' else 'FAIL' end,'id'
union all
select 'unique.whatsapp_attendance_decisions.12',case when exists(select 1 from pg_index i where i.indrelid=to_regclass('public.whatsapp_attendance_decisions') and i.indisunique and i.indisvalid and i.indisready and i.indpred is null and i.indexprs is null and array(select a.attname::text from unnest(i.indkey) with ordinality k(num,ord) join pg_attribute a on a.attrelid=i.indrelid and a.attnum=k.num where k.ord<=i.indnkeyatts order by k.ord)=ARRAY['provider_message_id']::text[]) then 'PASS' else 'FAIL' end,'provider_message_id'
union all
select 'required_constraint.event_assignments.0',case when exists(select 1 from pg_constraint k where k.conrelid=to_regclass('public.event_assignments') and k.convalidated and pg_get_constraintdef(k.oid)='CHECK ((((pay_type = ''hourly''::text) AND (hourly_rate IS NOT NULL) AND (hourly_rate >= (0)::numeric) AND (fixed_pay IS NULL)) OR ((pay_type = ''fixed''::text) AND (fixed_pay IS NOT NULL) AND (fixed_pay >= (0)::numeric) AND (hourly_rate IS NULL))))') then 'PASS' else 'FAIL' end,'CHECK ((((pay_type = ''hourly''::text) AND (hourly_rate IS NOT NULL) AND (hourly_rate >= (0)::numeric) AND (fixed_pay IS NULL)) OR ((pay_type = ''fixed''::text) AND (fixed_pay IS NOT NULL) AND (fixed_pay >= (0)::numeric) AND (hourly_rate IS NULL))))'
union all
select 'required_constraint.event_assignments.1',case when exists(select 1 from pg_constraint k where k.conrelid=to_regclass('public.event_assignments') and k.convalidated and pg_get_constraintdef(k.oid)='CHECK ((pay_type = ANY (ARRAY[''hourly''::text, ''fixed''::text])))') then 'PASS' else 'FAIL' end,'CHECK ((pay_type = ANY (ARRAY[''hourly''::text, ''fixed''::text])))'
union all
select 'required_constraint.event_assignments.2',case when exists(select 1 from pg_constraint k where k.conrelid=to_regclass('public.event_assignments') and k.convalidated and pg_get_constraintdef(k.oid)='CHECK ((event_role = ANY (ARRAY[''bartender''::text, ''manager''::text])))') then 'PASS' else 'FAIL' end,'CHECK ((event_role = ANY (ARRAY[''bartender''::text, ''manager''::text])))'
union all
select 'required_constraint.event_assignments.3',case when exists(select 1 from pg_constraint k where k.conrelid=to_regclass('public.event_assignments') and k.convalidated and pg_get_constraintdef(k.oid)='FOREIGN KEY (employee_id) REFERENCES employees(id)') then 'PASS' else 'FAIL' end,'FOREIGN KEY (employee_id) REFERENCES employees(id)'
union all
select 'required_constraint.event_assignments.4',case when exists(select 1 from pg_constraint k where k.conrelid=to_regclass('public.event_assignments') and k.convalidated and pg_get_constraintdef(k.oid)='FOREIGN KEY (event_id) REFERENCES events(id) ON DELETE CASCADE') then 'PASS' else 'FAIL' end,'FOREIGN KEY (event_id) REFERENCES events(id) ON DELETE CASCADE'
union all
select 'required_constraint.ai_attendance_imports.5',case when exists(select 1 from pg_constraint k where k.conrelid=to_regclass('public.ai_attendance_imports') and k.convalidated and pg_get_constraintdef(k.oid)='FOREIGN KEY (event_id) REFERENCES events(id)') then 'PASS' else 'FAIL' end,'FOREIGN KEY (event_id) REFERENCES events(id)'
union all
select 'required_constraint.ai_attendance_imports.6',case when exists(select 1 from pg_constraint k where k.conrelid=to_regclass('public.ai_attendance_imports') and k.convalidated and pg_get_constraintdef(k.oid)='FOREIGN KEY (actor_id) REFERENCES auth.users(id)') then 'PASS' else 'FAIL' end,'FOREIGN KEY (actor_id) REFERENCES auth.users(id)'
union all
select 'required_constraint.ai_attendance_imports.7',case when exists(select 1 from pg_constraint k where k.conrelid=to_regclass('public.ai_attendance_imports') and k.convalidated and pg_get_constraintdef(k.oid)='CHECK ((status = ANY (ARRAY[''pending''::text, ''succeeded''::text, ''stale''::text, ''expired''::text])))') then 'PASS' else 'FAIL' end,'CHECK ((status = ANY (ARRAY[''pending''::text, ''succeeded''::text, ''stale''::text, ''expired''::text])))'
union all
select 'required_constraint.ai_attendance_imports.8',case when exists(select 1 from pg_constraint k where k.conrelid=to_regclass('public.ai_attendance_imports') and k.convalidated and pg_get_constraintdef(k.oid)='CHECK ((actor_role = ANY (ARRAY[''owner''::text, ''manager''::text])))') then 'PASS' else 'FAIL' end,'CHECK ((actor_role = ANY (ARRAY[''owner''::text, ''manager''::text])))'
union all
select 'required_constraint.ai_attendance_audit.9',case when exists(select 1 from pg_constraint k where k.conrelid=to_regclass('public.ai_attendance_audit') and k.convalidated and pg_get_constraintdef(k.oid)='FOREIGN KEY (actor_id) REFERENCES auth.users(id)') then 'PASS' else 'FAIL' end,'FOREIGN KEY (actor_id) REFERENCES auth.users(id)'
union all
select 'required_constraint.ai_attendance_audit.10',case when exists(select 1 from pg_constraint k where k.conrelid=to_regclass('public.ai_attendance_audit') and k.convalidated and pg_get_constraintdef(k.oid)='FOREIGN KEY (import_id) REFERENCES ai_attendance_imports(id)') then 'PASS' else 'FAIL' end,'FOREIGN KEY (import_id) REFERENCES ai_attendance_imports(id)'
union all
select 'required_constraint.whatsapp_attendance_decisions.11',case when exists(select 1 from pg_constraint k where k.conrelid=to_regclass('public.whatsapp_attendance_decisions') and k.convalidated and pg_get_constraintdef(k.oid)='FOREIGN KEY (actor_id) REFERENCES auth.users(id)') then 'PASS' else 'FAIL' end,'FOREIGN KEY (actor_id) REFERENCES auth.users(id)'
union all
select 'required_constraint.whatsapp_attendance_decisions.12',case when exists(select 1 from pg_constraint k where k.conrelid=to_regclass('public.whatsapp_attendance_decisions') and k.convalidated and pg_get_constraintdef(k.oid)='FOREIGN KEY (inbox_id) REFERENCES whatsapp_attendance_inbox(id)') then 'PASS' else 'FAIL' end,'FOREIGN KEY (inbox_id) REFERENCES whatsapp_attendance_inbox(id)'
union all
select 'required_constraint.whatsapp_attendance_decisions.13',case when exists(select 1 from pg_constraint k where k.conrelid=to_regclass('public.whatsapp_attendance_decisions') and k.convalidated and pg_get_constraintdef(k.oid)='CHECK ((decision = ANY (ARRAY[''confirm''::text, ''cancel''::text])))') then 'PASS' else 'FAIL' end,'CHECK ((decision = ANY (ARRAY[''confirm''::text, ''cancel''::text])))'
union all
select 'required_constraint.whatsapp_attendance_senders.14',case when exists(select 1 from pg_constraint k where k.conrelid=to_regclass('public.whatsapp_attendance_senders') and k.convalidated and pg_get_constraintdef(k.oid)='FOREIGN KEY (updated_by) REFERENCES auth.users(id)') then 'PASS' else 'FAIL' end,'FOREIGN KEY (updated_by) REFERENCES auth.users(id)'
union all
select 'required_constraint.whatsapp_attendance_senders.15',case when exists(select 1 from pg_constraint k where k.conrelid=to_regclass('public.whatsapp_attendance_senders') and k.convalidated and pg_get_constraintdef(k.oid)='FOREIGN KEY (user_id) REFERENCES auth.users(id)') then 'PASS' else 'FAIL' end,'FOREIGN KEY (user_id) REFERENCES auth.users(id)'
union all
select 'required_constraint.whatsapp_attendance_senders.16',case when exists(select 1 from pg_constraint k where k.conrelid=to_regclass('public.whatsapp_attendance_senders') and k.convalidated and pg_get_constraintdef(k.oid)='CHECK ((phone ~ ''^[1-9][0-9]{7,14}$''::text))') then 'PASS' else 'FAIL' end,'CHECK ((phone ~ ''^[1-9][0-9]{7,14}$''::text))'
union all
select 'required_constraint.whatsapp_attendance_audit.17',case when exists(select 1 from pg_constraint k where k.conrelid=to_regclass('public.whatsapp_attendance_audit') and k.convalidated and pg_get_constraintdef(k.oid)='FOREIGN KEY (inbox_id) REFERENCES whatsapp_attendance_inbox(id)') then 'PASS' else 'FAIL' end,'FOREIGN KEY (inbox_id) REFERENCES whatsapp_attendance_inbox(id)'
union all
select 'required_constraint.whatsapp_attendance_audit.18',case when exists(select 1 from pg_constraint k where k.conrelid=to_regclass('public.whatsapp_attendance_audit') and k.convalidated and pg_get_constraintdef(k.oid)='FOREIGN KEY (actor_id) REFERENCES auth.users(id)') then 'PASS' else 'FAIL' end,'FOREIGN KEY (actor_id) REFERENCES auth.users(id)'
union all
select 'required_constraint.whatsapp_attendance_receipts.19',case when exists(select 1 from pg_constraint k where k.conrelid=to_regclass('public.whatsapp_attendance_receipts') and k.convalidated and pg_get_constraintdef(k.oid)='FOREIGN KEY (inbox_id) REFERENCES whatsapp_attendance_inbox(id)') then 'PASS' else 'FAIL' end,'FOREIGN KEY (inbox_id) REFERENCES whatsapp_attendance_inbox(id)'
union all
select 'required_constraint.whatsapp_attendance_inbox.20',case when exists(select 1 from pg_constraint k where k.conrelid=to_regclass('public.whatsapp_attendance_inbox') and k.convalidated and pg_get_constraintdef(k.oid)='FOREIGN KEY (confirmation_proposal) REFERENCES ai_attendance_imports(id)') then 'PASS' else 'FAIL' end,'FOREIGN KEY (confirmation_proposal) REFERENCES ai_attendance_imports(id)'
union all
select 'required_constraint.whatsapp_attendance_inbox.21',case when exists(select 1 from pg_constraint k where k.conrelid=to_regclass('public.whatsapp_attendance_inbox') and k.convalidated and pg_get_constraintdef(k.oid)='FOREIGN KEY (event_id) REFERENCES events(id)') then 'PASS' else 'FAIL' end,'FOREIGN KEY (event_id) REFERENCES events(id)'
union all
select 'required_constraint.whatsapp_attendance_inbox.22',case when exists(select 1 from pg_constraint k where k.conrelid=to_regclass('public.whatsapp_attendance_inbox') and k.convalidated and pg_get_constraintdef(k.oid)='FOREIGN KEY (reviewed_by) REFERENCES auth.users(id)') then 'PASS' else 'FAIL' end,'FOREIGN KEY (reviewed_by) REFERENCES auth.users(id)'
union all
select 'required_constraint.whatsapp_attendance_inbox.23',case when exists(select 1 from pg_constraint k where k.conrelid=to_regclass('public.whatsapp_attendance_inbox') and k.convalidated and pg_get_constraintdef(k.oid)='FOREIGN KEY (proposal_id) REFERENCES ai_attendance_imports(id)') then 'PASS' else 'FAIL' end,'FOREIGN KEY (proposal_id) REFERENCES ai_attendance_imports(id)'
union all
select 'required_constraint.whatsapp_attendance_inbox.24',case when exists(select 1 from pg_constraint k where k.conrelid=to_regclass('public.whatsapp_attendance_inbox') and k.convalidated and pg_get_constraintdef(k.oid)='FOREIGN KEY (actor_id) REFERENCES auth.users(id)') then 'PASS' else 'FAIL' end,'FOREIGN KEY (actor_id) REFERENCES auth.users(id)'
union all
select 'required_constraint.whatsapp_attendance_inbox.25',case when exists(select 1 from pg_constraint k where k.conrelid=to_regclass('public.whatsapp_attendance_inbox') and k.convalidated and pg_get_constraintdef(k.oid)='CHECK ((status = ANY (ARRAY[''pending''::text, ''processing''::text, ''review''::text, ''approved''::text, ''failed''::text, ''rejected''::text])))') then 'PASS' else 'FAIL' end,'CHECK ((status = ANY (ARRAY[''pending''::text, ''processing''::text, ''review''::text, ''approved''::text, ''failed''::text, ''rejected''::text])))'
union all
select 'required_constraint.whatsapp_attendance_inbox.26',case when exists(select 1 from pg_constraint k where k.conrelid=to_regclass('public.whatsapp_attendance_inbox') and k.convalidated and pg_get_constraintdef(k.oid)='CHECK (((length(message_text) >= 1) AND (length(message_text) <= 12000)))') then 'PASS' else 'FAIL' end,'CHECK (((length(message_text) >= 1) AND (length(message_text) <= 12000)))'
union all
select 'privilege.employees.SELECT',case when to_regclass('public.employees') is not null and has_table_privilege('service_role',to_regclass('public.employees'),'SELECT') then 'PASS' else 'FAIL' end,'Required by existing invoker functions'
union all
select 'privilege.profiles.SELECT',case when to_regclass('public.profiles') is not null and has_table_privilege('service_role',to_regclass('public.profiles'),'SELECT') then 'PASS' else 'FAIL' end,'Required by existing invoker functions'
union all
select 'privilege.event_assignments.SELECT',case when to_regclass('public.event_assignments') is not null and has_table_privilege('service_role',to_regclass('public.event_assignments'),'SELECT') then 'PASS' else 'FAIL' end,'Required by existing invoker functions'
union all
select 'privilege.event_assignments.INSERT',case when to_regclass('public.event_assignments') is not null and has_table_privilege('service_role',to_regclass('public.event_assignments'),'INSERT') then 'PASS' else 'FAIL' end,'Required by existing invoker functions'
union all
select 'privilege.event_assignments.UPDATE',case when to_regclass('public.event_assignments') is not null and has_table_privilege('service_role',to_regclass('public.event_assignments'),'UPDATE') then 'PASS' else 'FAIL' end,'Required by existing invoker functions'
union all
select 'privilege.ai_attendance_imports.SELECT',case when to_regclass('public.ai_attendance_imports') is not null and has_table_privilege('service_role',to_regclass('public.ai_attendance_imports'),'SELECT') then 'PASS' else 'FAIL' end,'Required by existing invoker functions'
union all
select 'privilege.ai_attendance_imports.INSERT',case when to_regclass('public.ai_attendance_imports') is not null and has_table_privilege('service_role',to_regclass('public.ai_attendance_imports'),'INSERT') then 'PASS' else 'FAIL' end,'Required by existing invoker functions'
union all
select 'privilege.ai_attendance_imports.UPDATE',case when to_regclass('public.ai_attendance_imports') is not null and has_table_privilege('service_role',to_regclass('public.ai_attendance_imports'),'UPDATE') then 'PASS' else 'FAIL' end,'Required by existing invoker functions'
union all
select 'privilege.ai_attendance_audit.SELECT',case when to_regclass('public.ai_attendance_audit') is not null and has_table_privilege('service_role',to_regclass('public.ai_attendance_audit'),'SELECT') then 'PASS' else 'FAIL' end,'Required by existing invoker functions'
union all
select 'privilege.ai_attendance_audit.INSERT',case when to_regclass('public.ai_attendance_audit') is not null and has_table_privilege('service_role',to_regclass('public.ai_attendance_audit'),'INSERT') then 'PASS' else 'FAIL' end,'Required by existing invoker functions'
union all
select 'privilege.ai_action_audit.INSERT',case when to_regclass('public.ai_action_audit') is not null and has_table_privilege('service_role',to_regclass('public.ai_action_audit'),'INSERT') then 'PASS' else 'FAIL' end,'Required by existing invoker functions'
union all
select 'privilege.whatsapp_attendance_senders.SELECT',case when to_regclass('public.whatsapp_attendance_senders') is not null and has_table_privilege('service_role',to_regclass('public.whatsapp_attendance_senders'),'SELECT') then 'PASS' else 'FAIL' end,'Required by existing invoker functions'
union all
select 'privilege.whatsapp_attendance_inbox.SELECT',case when to_regclass('public.whatsapp_attendance_inbox') is not null and has_table_privilege('service_role',to_regclass('public.whatsapp_attendance_inbox'),'SELECT') then 'PASS' else 'FAIL' end,'Required by existing invoker functions'
union all
select 'privilege.whatsapp_attendance_inbox.UPDATE',case when to_regclass('public.whatsapp_attendance_inbox') is not null and has_table_privilege('service_role',to_regclass('public.whatsapp_attendance_inbox'),'UPDATE') then 'PASS' else 'FAIL' end,'Required by existing invoker functions'
union all
select 'privilege.whatsapp_attendance_receipts.SELECT',case when to_regclass('public.whatsapp_attendance_receipts') is not null and has_table_privilege('service_role',to_regclass('public.whatsapp_attendance_receipts'),'SELECT') then 'PASS' else 'FAIL' end,'Required by existing invoker functions'
union all
select 'privilege.whatsapp_attendance_receipts.INSERT',case when to_regclass('public.whatsapp_attendance_receipts') is not null and has_table_privilege('service_role',to_regclass('public.whatsapp_attendance_receipts'),'INSERT') then 'PASS' else 'FAIL' end,'Required by existing invoker functions'
union all
select 'privilege.whatsapp_attendance_receipts.UPDATE',case when to_regclass('public.whatsapp_attendance_receipts') is not null and has_table_privilege('service_role',to_regclass('public.whatsapp_attendance_receipts'),'UPDATE') then 'PASS' else 'FAIL' end,'Required by existing invoker functions'
union all
select 'privilege.whatsapp_attendance_decisions.SELECT',case when to_regclass('public.whatsapp_attendance_decisions') is not null and has_table_privilege('service_role',to_regclass('public.whatsapp_attendance_decisions'),'SELECT') then 'PASS' else 'FAIL' end,'Required by existing invoker functions'
union all
select 'privilege.whatsapp_attendance_decisions.UPDATE',case when to_regclass('public.whatsapp_attendance_decisions') is not null and has_table_privilege('service_role',to_regclass('public.whatsapp_attendance_decisions'),'UPDATE') then 'PASS' else 'FAIL' end,'Required by existing invoker functions'
union all
select 'privilege.whatsapp_attendance_audit.INSERT',case when to_regclass('public.whatsapp_attendance_audit') is not null and has_table_privilege('service_role',to_regclass('public.whatsapp_attendance_audit'),'INSERT') then 'PASS' else 'FAIL' end,'Required by existing invoker functions'
union all
select 'service_role.schemas_rls',case when exists(select 1 from pg_roles where rolname='service_role' and rolbypassrls) and has_schema_privilege('service_role','public','USAGE') then 'PASS' else 'FAIL' end,'Existing service BYPASSRLS and public USAGE required'
union all
select 'sequence.ai_attendance_audit',case when pg_get_serial_sequence('public.ai_attendance_audit','id') is not null and has_sequence_privilege('service_role',pg_get_serial_sequence('public.ai_attendance_audit','id'),'USAGE') then 'PASS' else 'FAIL' end,'Audit identity sequence available'
union all
select 'sequence.whatsapp_attendance_audit',case when pg_get_serial_sequence('public.whatsapp_attendance_audit','id') is not null and has_sequence_privilege('service_role',pg_get_serial_sequence('public.whatsapp_attendance_audit','id'),'USAGE') then 'PASS' else 'FAIL' end,'Audit identity sequence available'
union all
select 'constraint.receipts',case when exists(select 1 from pg_constraint where conrelid=to_regclass('public.whatsapp_attendance_receipts') and conname='whatsapp_attendance_receipts_status_check' and convalidated and pg_get_constraintdef(oid)=$new$CHECK ((status = ANY (ARRAY['pending'::text, 'processing'::text, 'sent'::text, 'delivered'::text, 'read'::text, 'failed'::text, 'expired'::text, 'opening_pending'::text, 'opening_processing'::text, 'opening_failed'::text])))$new$) and (select count(*) from pg_constraint where conrelid=to_regclass('public.whatsapp_attendance_receipts') and contype='c' and conkey @> ARRAY[(select attnum from pg_attribute where attrelid=to_regclass('public.whatsapp_attendance_receipts') and attname='status')]::smallint[])=1 then 'PASS' else 'FAIL' end,'Exact legacy or protected-state constraint required'
union all
select 'constraint.decisions',case when exists(select 1 from pg_constraint where conrelid=to_regclass('public.whatsapp_attendance_decisions') and conname='whatsapp_attendance_decisions_status_check' and convalidated and pg_get_constraintdef(oid)=$new$CHECK ((status = ANY (ARRAY['pending'::text, 'processing'::text, 'done'::text, 'failed'::text, 'opening_pending'::text, 'opening_processing'::text, 'opening_failed'::text])))$new$) and (select count(*) from pg_constraint where conrelid=to_regclass('public.whatsapp_attendance_decisions') and contype='c' and conkey @> ARRAY[(select attnum from pg_attribute where attrelid=to_regclass('public.whatsapp_attendance_decisions') and attname='status')]::smallint[])=1 then 'PASS' else 'FAIL' end,'Exact legacy or protected-state constraint required'
union all
select 'table.opening_control',case when to_regclass('public.whatsapp_opening_control') is null then 'FAIL' when exists(select 1 from pg_class c where c.oid=to_regclass('public.whatsapp_opening_control') and c.relkind='r' and c.relrowsecurity and pg_get_userbyid(c.relowner)='postgres'
 and (select array_agg(a.attname||':'||format_type(a.atttypid,a.atttypmod)||':'||a.attnotnull::text order by a.attnum) from pg_attribute a where a.attrelid=c.oid and a.attnum>0 and not a.attisdropped)=ARRAY['singleton:boolean:true','enabled:boolean:true','installed_at:timestamp with time zone:true']
 and exists(select 1 from pg_constraint where conrelid=c.oid and contype='p' and conkey=ARRAY[1]::smallint[])
 and exists(select 1 from pg_constraint where conrelid=c.oid and contype='c' and convalidated and pg_get_constraintdef(oid)='CHECK (singleton)')
 and has_table_privilege('service_role',c.oid,'SELECT') and has_table_privilege('service_role',c.oid,'UPDATE')
 and not exists(select 1 from aclexplode(coalesce(c.relacl,acldefault('r',c.relowner))) a where a.grantee<>c.relowner and (a.grantee<>'service_role'::regrole or a.privilege_type not in ('SELECT','UPDATE')))) then 'PASS' else 'FAIL' end,'Private RLS metadata, reviewed columns and ACL or expected missing'
union all
select 'table.opening_legacy',case when to_regclass('public.whatsapp_opening_legacy') is null then 'FAIL' when exists(select 1 from pg_class c where c.oid=to_regclass('public.whatsapp_opening_legacy') and c.relkind='r' and c.relrowsecurity and pg_get_userbyid(c.relowner)='postgres'
 and (select array_agg(a.attname||':'||format_type(a.atttypid,a.atttypmod)||':'||a.attnotnull::text order by a.attnum) from pg_attribute a where a.attrelid=c.oid and a.attnum>0 and not a.attisdropped)=ARRAY['inbox_id:uuid:true','proposal_id:uuid:true']
 and exists(select 1 from pg_constraint where conrelid=c.oid and contype='p' and conkey=ARRAY[1]::smallint[])
 and (select count(*) from pg_constraint where conrelid=c.oid and contype='f' and convalidated and confdeltype='a' and confrelid in('public.whatsapp_attendance_inbox'::regclass,'public.ai_attendance_imports'::regclass))=2
 and has_table_privilege('service_role',c.oid,'SELECT') and not has_table_privilege('service_role',c.oid,'UPDATE')
 and not exists(select 1 from aclexplode(coalesce(c.relacl,acldefault('r',c.relowner))) a where a.grantee<>c.relowner and (a.grantee<>'service_role'::regrole or a.privilege_type not in ('SELECT')))) then 'PASS' else 'FAIL' end,'Private RLS metadata, reviewed columns and ACL or expected missing'
union all
select 'metadata_pair',case when (to_regclass('public.whatsapp_opening_control') is null)=(to_regclass('public.whatsapp_opening_legacy') is null) then 'PASS' else 'FAIL' end,'No partial metadata pair allowed'
union all
select 'unversioned_payloads',case when to_regclass('public.whatsapp_opening_control') is not null or not exists(select 1 from public.ai_attendance_imports i cross join lateral jsonb_array_elements(i.payload) r where r ? 'opening') then 'PASS' else 'FAIL' end,'No preexisting unreviewed opening payloads on first installation'
union all
select 'trigger.inbox_fence',case when not exists(select 1 from pg_trigger where tgrelid=to_regclass('public.whatsapp_attendance_inbox') and tgname='whatsapp_opening_inbox_fence') then 'FAIL' when exists(select 1 from pg_trigger where tgrelid=to_regclass('public.whatsapp_attendance_inbox') and tgname='whatsapp_opening_inbox_fence' and tgenabled='O' and tgtype=19 and tgfoid=to_regprocedure('public.opening_inbox_fence()') and tgdeferrable=false and tginitdeferred=false and tgnargs=0 and tgattr::text=(select string_agg(a.attnum::text,' ' order by n.ord) from unnest(ARRAY['proposal_id','confirmation_proposal','preview','status']) with ordinality n(name,ord) join pg_attribute a on a.attrelid=to_regclass('public.whatsapp_attendance_inbox') and a.attname=n.name)) then 'PASS' else 'FAIL' end,'Exact enabled protocol trigger or expected missing'
union all
select 'trigger.receipt_fence',case when not exists(select 1 from pg_trigger where tgrelid=to_regclass('public.whatsapp_attendance_receipts') and tgname='whatsapp_opening_receipt_fence') then 'FAIL' when exists(select 1 from pg_trigger where tgrelid=to_regclass('public.whatsapp_attendance_receipts') and tgname='whatsapp_opening_receipt_fence' and tgenabled='O' and tgtype=23 and tgfoid=to_regprocedure('public.opening_receipt_fence()') and tgdeferrable=false and tginitdeferred=false and tgnargs=0 and tgattr::text='') then 'PASS' else 'FAIL' end,'Exact enabled protocol trigger or expected missing'
union all
select 'trigger.decision_fence',case when not exists(select 1 from pg_trigger where tgrelid=to_regclass('public.whatsapp_attendance_decisions') and tgname='whatsapp_opening_decision_fence') then 'FAIL' when exists(select 1 from pg_trigger where tgrelid=to_regclass('public.whatsapp_attendance_decisions') and tgname='whatsapp_opening_decision_fence' and tgenabled='O' and tgtype=23 and tgfoid=to_regprocedure('public.opening_decision_fence()') and tgdeferrable=false and tginitdeferred=false and tgnargs=0 and tgattr::text='') then 'PASS' else 'FAIL' end,'Exact enabled protocol trigger or expected missing'
union all
select 'trigger.decision_seal',case when not exists(select 1 from pg_trigger where tgrelid=to_regclass('public.whatsapp_attendance_decisions') and tgname='whatsapp_opening_decision_seal') then 'FAIL' when exists(select 1 from pg_trigger where tgrelid=to_regclass('public.whatsapp_attendance_decisions') and tgname='whatsapp_opening_decision_seal' and tgenabled='O' and tgtype=5 and tgfoid=to_regprocedure('public.opening_decision_seal()') and tgdeferrable=true and tginitdeferred=true and tgnargs=0 and tgattr::text='') then 'PASS' else 'FAIL' end,'Exact enabled protocol trigger or expected missing'
union all
select 'trigger.transport_failed',case when not exists(select 1 from pg_trigger where tgrelid=to_regclass('public.whatsapp_attendance_receipts') and tgname='whatsapp_opening_transport_failed') then 'FAIL' when exists(select 1 from pg_trigger where tgrelid=to_regclass('public.whatsapp_attendance_receipts') and tgname='whatsapp_opening_transport_failed' and tgenabled='O' and tgtype=17 and tgfoid=to_regprocedure('public.opening_transport_failed()') and tgdeferrable=false and tginitdeferred=false and tgnargs=0 and tgattr::text='') then 'PASS' else 'FAIL' end,'Exact enabled protocol trigger or expected missing'
union all
select 'auth.'||n,case when exists(select 1 from information_schema.columns where table_schema='auth' and table_name='users' and column_name=n and data_type='timestamp with time zone') then 'PASS' else 'FAIL' end,'Auth activity fields required' from (values ('banned_until'),('deleted_at')) names(n)
union all
select 'legacy_interface.public.claim_whatsapp_attendance(boolean)',case when p.oid is not null and p.prorettype='jsonb'::regtype and not p.proretset and not p.prosecdef and p.prolang=(select oid from pg_language where lanname='plpgsql') and p.provolatile='v' and p.proconfig=ARRAY['search_path=""']::text[] and pg_get_userbyid(p.proowner)='postgres' and md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10))) in ('e899d01490b7fafc5c5ee2b16cf232e3','167604d06753b5279d1bd16e001aa850') and (select count(*) from pg_proc where pronamespace='public'::regnamespace and proname='claim_whatsapp_attendance')=1 and has_function_privilege('service_role',p.oid,'EXECUTE') and not exists(select 1 from aclexplode(coalesce(p.proacl,acldefault('f',p.proowner))) a where a.grantee not in(p.proowner,'service_role'::regrole) and a.privilege_type='EXECUTE') then 'PASS' else 'FAIL' end,jsonb_build_object('actual_md5',md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10))),'supported_md5',ARRAY['e899d01490b7fafc5c5ee2b16cf232e3','167604d06753b5279d1bd16e001aa850'],'config',p.proconfig)::text from (select 1) seed left join pg_proc p on p.oid=to_regprocedure('public.claim_whatsapp_attendance(boolean)')
union all
select 'legacy_interface.public.claim_whatsapp_attendance_decision()',case when p.oid is not null and p.prorettype='jsonb'::regtype and not p.proretset and not p.prosecdef and p.prolang=(select oid from pg_language where lanname='plpgsql') and p.provolatile='v' and p.proconfig=ARRAY['search_path=""']::text[] and pg_get_userbyid(p.proowner)='postgres' and md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10))) in ('2d22a4ca8829495e4d107698352914db','f11fcbb00497b1d5c5e8a34a70392afe') and (select count(*) from pg_proc where pronamespace='public'::regnamespace and proname='claim_whatsapp_attendance_decision')=1 and has_function_privilege('service_role',p.oid,'EXECUTE') and not exists(select 1 from aclexplode(coalesce(p.proacl,acldefault('f',p.proowner))) a where a.grantee not in(p.proowner,'service_role'::regrole) and a.privilege_type='EXECUTE') then 'PASS' else 'FAIL' end,jsonb_build_object('actual_md5',md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10))),'supported_md5',ARRAY['2d22a4ca8829495e4d107698352914db','f11fcbb00497b1d5c5e8a34a70392afe'],'config',p.proconfig)::text from (select 1) seed left join pg_proc p on p.oid=to_regprocedure('public.claim_whatsapp_attendance_decision()')
union all
select 'legacy_interface.public.execute_whatsapp_attendance_decision(uuid,uuid)',case when p.oid is not null and p.prorettype='jsonb'::regtype and not p.proretset and not p.prosecdef and p.prolang=(select oid from pg_language where lanname='plpgsql') and p.provolatile='v' and p.proconfig=ARRAY['search_path=""','statement_timeout=20s']::text[] and pg_get_userbyid(p.proowner)='postgres' and md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10))) in ('8554685c371540ccf9d13122194a2858','5d9bf12e466a315d6d9be24cfa9cde0f') and (select count(*) from pg_proc where pronamespace='public'::regnamespace and proname='execute_whatsapp_attendance_decision')=1 and has_function_privilege('service_role',p.oid,'EXECUTE') and not exists(select 1 from aclexplode(coalesce(p.proacl,acldefault('f',p.proowner))) a where a.grantee not in(p.proowner,'service_role'::regrole) and a.privilege_type='EXECUTE') then 'PASS' else 'FAIL' end,jsonb_build_object('actual_md5',md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10))),'supported_md5',ARRAY['8554685c371540ccf9d13122194a2858','5d9bf12e466a315d6d9be24cfa9cde0f'],'config',p.proconfig)::text from (select 1) seed left join pg_proc p on p.oid=to_regprocedure('public.execute_whatsapp_attendance_decision(uuid,uuid)')
union all
select 'legacy_interface.public.ack_whatsapp_attendance_receipt(uuid,uuid,text,boolean,integer)',case when p.oid is not null and p.prorettype='boolean'::regtype and not p.proretset and not p.prosecdef and p.prolang=(select oid from pg_language where lanname='plpgsql') and p.provolatile='v' and p.proconfig=ARRAY['search_path=""']::text[] and pg_get_userbyid(p.proowner)='postgres' and md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10))) in ('a207e2cab780440ca40df3f5a5dff419') and (select count(*) from pg_proc where pronamespace='public'::regnamespace and proname='ack_whatsapp_attendance_receipt')=1 and has_function_privilege('service_role',p.oid,'EXECUTE') and not exists(select 1 from aclexplode(coalesce(p.proacl,acldefault('f',p.proowner))) a where a.grantee not in(p.proowner,'service_role'::regrole) and a.privilege_type='EXECUTE') then 'PASS' else 'FAIL' end,jsonb_build_object('actual_md5',md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10))),'supported_md5',ARRAY['a207e2cab780440ca40df3f5a5dff419'],'config',p.proconfig)::text from (select 1) seed left join pg_proc p on p.oid=to_regprocedure('public.ack_whatsapp_attendance_receipt(uuid,uuid,text,boolean,integer)')
union all select 'control_state',case when count(*)=1 then 'PASS' else 'FAIL' end,coalesce(jsonb_agg(jsonb_build_object('enabled',enabled))::text,'missing') from public.whatsapp_opening_control where singleton) verified where status='FAIL';
 if failures is not null then raise exception 'Opening postflight failed: %; rollback',failures;end if;
end;$postflight$;
notify pgrst,'reload schema';
commit;
