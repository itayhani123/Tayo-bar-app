-- Keep the new maintenance-capable worker until protected queues are terminal.
-- Resolve active opening approvals before restoring the two save functions.
-- This never reverts already approved pay or employee defaults. Proof helper is retained for audit/read compatibility.
begin;set local lock_timeout='3s';set local statement_timeout='30s';
select pg_advisory_xact_lock(hashtextextended('tayo.opening.upgrade',0));
do $$begin if exists(
 select 1 from public.ai_attendance_imports i where i.status='pending'
 and exists(select 1 from jsonb_array_elements(i.payload) r where r ? 'opening')
 and (
  (i.expires_at>clock_timestamp() and (
   not exists(select 1 from public.whatsapp_attendance_inbox q where q.proposal_id=i.id or q.confirmation_proposal=i.id)
   or exists(select 1 from public.whatsapp_attendance_inbox q where (q.proposal_id=i.id or q.confirmation_proposal=i.id)
    and q.status in ('processing','review') and (q.confirmation_expires_at is null or q.confirmation_expires_at>clock_timestamp()))
  ))
  or exists(select 1 from public.whatsapp_attendance_inbox q join public.whatsapp_attendance_decisions d on d.inbox_id=q.id
   where q.proposal_id=i.id and q.confirmation_proposal=i.id and q.status='review' and d.token=q.confirmation_token
    and d.decision='confirm' and d.status in ('pending','processing','opening_pending','opening_processing') and d.source_type='interactive.button_reply'
    and ((q.confirmation_expires_at is not null and d.received_at<=q.confirmation_expires_at)
      or (q.confirmation_expires_at is null and d.received_at>clock_timestamp()-interval '1 hour')))
 )
) then raise exception 'Resolve pending opening approvals first';end if;end;$$;
update public.whatsapp_opening_control set enabled=false where singleton;
do $undo$ declare p pg_proc;target_body text;target_hash text;begin
select * into p from pg_proc where oid=to_regprocedure('public.register_ai_attendance(uuid,text,uuid,jsonb,jsonb,text,boolean)');
if md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10))) not in ('af79664ef92713c966756a46847dab63','789275960c1f857292d6e4e2c0543958') or not (not p.prosecdef and not p.proretset and p.prorettype='jsonb'::regtype and p.prolang=(select oid from pg_language where lanname='plpgsql') and p.provolatile='v' and pg_get_userbyid(p.proowner)='postgres'
    and has_function_privilege('service_role',p.oid,'EXECUTE')
    and not has_function_privilege('anon',p.oid,'EXECUTE') and not has_function_privilege('authenticated',p.oid,'EXECUTE')
    and not exists(select 1 from aclexplode(coalesce(p.proacl,acldefault('f',p.proowner))) acl where acl.grantee not in (p.proowner,'service_role'::regrole) and acl.privilege_type='EXECUTE')) or p.proconfig is distinct from ARRAY['search_path=""','statement_timeout=8s']::text[] then raise exception 'Unrecognized rollback source';end if;
if md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10)))='af79664ef92713c966756a46847dab63' then target_body:=$target$
declare p public.ai_attendance_imports;
begin
  if not exists(select 1 from public.profiles where id=p_actor and role=p_role and role in ('owner','manager')) then raise exception 'Unauthorized' using errcode='42501'; end if;
  perform pg_advisory_xact_lock(hashtextextended(p_actor::text||p_fingerprint,0));
  select * into p from public.ai_attendance_imports i where actor_id=p_actor and actor_role=p_role and fingerprint=p_fingerprint and (
    (status='succeeded' and not exists(
      select 1 from jsonb_array_elements(p_payload) r where not exists(
        select 1 from public.event_assignments a where a.event_id=p_event and a.employee_id=(r->>'employee_id')::uuid
          and a.work_start=(r->>'work_start')::timestamptz and a.work_end=(r->>'work_end')::timestamptz
      )
    )) or (status='pending' and expires_at>now() and expected=p_expected and allow_new=p_allow_new)
  ) order by created_at desc limit 1;
  if p.id is null then
    if (select count(*) from public.ai_attendance_imports where actor_id=p_actor and created_at>now()-interval '1 hour')>=100 then raise exception 'Too many previews'; end if;
    insert into public.ai_attendance_imports(actor_id,actor_role,event_id,fingerprint,payload,expected,allow_new) values(p_actor,p_role,p_event,p_fingerprint,p_payload,p_expected,p_allow_new) returning * into p;
  end if;
  return jsonb_build_object('id',p.id,'expires_at',p.expires_at);
end;
$target$;target_hash:='1c0711fc87404751e3f6c4c9e1db8d1a';end if;
if md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10)))='789275960c1f857292d6e4e2c0543958' then target_body:=$target$
declare p public.ai_attendance_imports;
begin
  if not exists(select 1 from public.profiles where id=p_actor and role=p_role and role in ('owner','manager')) then raise exception 'Unauthorized' using errcode='42501'; end if;
  perform pg_advisory_xact_lock(hashtextextended(p_actor::text||p_fingerprint,0));
  select * into p from public.ai_attendance_imports where actor_id=p_actor and fingerprint=p_fingerprint and (status='succeeded' or (status='pending' and expires_at>now() and expected=p_expected)) order by created_at desc limit 1;
  if p.id is null then
    if (select count(*) from public.ai_attendance_imports where actor_id=p_actor and created_at>now()-interval '1 hour')>=100 then raise exception 'Too many previews'; end if;
    insert into public.ai_attendance_imports(actor_id,actor_role,event_id,fingerprint,payload,expected,allow_new) values(p_actor,p_role,p_event,p_fingerprint,p_payload,p_expected,p_allow_new) returning * into p;
  end if;
  return jsonb_build_object('id',p.id,'expires_at',p.expires_at);
end;
$target$;target_hash:='2506ca86b4e327937182a74099363aeb';end if;
if target_body is null then raise exception 'Unrecognized rollback mapping';end if;
execute replace(pg_get_functiondef(p.oid),p.prosrc,target_body);
select * into p from pg_proc where oid=to_regprocedure('public.register_ai_attendance(uuid,text,uuid,jsonb,jsonb,text,boolean)');
if md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10)))<>target_hash then raise exception 'Rollback postcondition failed';end if;
end;$undo$;
do $undo$ declare p pg_proc;target_body text;target_hash text;begin
select * into p from pg_proc where oid=to_regprocedure('public.confirm_ai_attendance(uuid,uuid)');
if md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10))) not in ('809732adf8ca6aefcf7d7734e1af8cd1') or not (not p.prosecdef and not p.proretset and p.prorettype='jsonb'::regtype and p.prolang=(select oid from pg_language where lanname='plpgsql') and p.provolatile='v' and pg_get_userbyid(p.proowner)='postgres'
    and has_function_privilege('service_role',p.oid,'EXECUTE')
    and not has_function_privilege('anon',p.oid,'EXECUTE') and not has_function_privilege('authenticated',p.oid,'EXECUTE')
    and not exists(select 1 from aclexplode(coalesce(p.proacl,acldefault('f',p.proowner))) acl where acl.grantee not in (p.proowner,'service_role'::regrole) and acl.privilege_type='EXECUTE')) or p.proconfig is distinct from ARRAY['search_path=""','statement_timeout=12s']::text[] then raise exception 'Unrecognized rollback source';end if;
if md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10)))='809732adf8ca6aefcf7d7734e1af8cd1' then target_body:=$target$
declare p public.ai_attendance_imports; live_role text; ids uuid[]; r jsonb; a public.event_assignments; old_value jsonb; eid uuid; s timestamptz; e timestamptz; d date;
begin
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
    if exists(select 1 from jsonb_object_keys(r) k where not(k=any(array['employee_id','work_start','work_end','minutes','note']))) then raise exception 'Forbidden field'; end if;
    eid := (r->>'employee_id')::uuid; s := (r->>'work_start')::timestamptz; e := (r->>'work_end')::timestamptz;
    if d is null or s is null or e is null or e<=s or e-s>interval '16 hours' or (s at time zone 'Asia/Jerusalem')::date<>d or (e at time zone 'Asia/Jerusalem')::date not in (d,d+1) or ((e at time zone 'Asia/Jerusalem')::date=d+1 and (e at time zone 'Asia/Jerusalem')::time>='12:00') then raise exception 'Invalid times'; end if;
    if not exists(select 1 from public.employees where id=eid and active) then raise exception 'Inactive employee'; end if;
    if (select count(*) from public.event_assignments where event_id=p.event_id and employee_id=eid)>1 then raise exception 'Duplicate assignments'; end if;
    if exists(select 1 from public.event_assignments where employee_id=eid and event_id<>p.event_id and work_start<e and (work_end is null or work_end>s)) then raise exception 'Overlapping attendance'; end if;
    select * into a from public.event_assignments where event_id=p.event_id and employee_id=eid;
    old_value := case when a.id is null then null else jsonb_build_object('work_start',a.work_start,'work_end',a.work_end,'notes',a.notes) end;
    if a.id is null then
      if not p.allow_new then raise exception 'Assignment approval required'; end if;
      insert into public.event_assignments(event_id,employee_id,event_role,role,is_manager,pay_type,hourly_rate,fixed_pay,work_start,work_end,notes)
      select p.event_id,eid,'bartender','bartender',false,'hourly',default_hourly_rate,null,s,e,nullif(r->>'note','') from public.employees where id=eid returning * into a;
    else
      update public.event_assignments set work_start=s,work_end=e,notes=case when coalesce(r->>'note','')='' or coalesce(notes,'') like '%'||(r->>'note')||'%' then notes else concat_ws('; ',nullif(notes,''),r->>'note') end where id=a.id returning * into a;
    end if;
    insert into public.ai_attendance_audit(import_id,actor_id,assignment_id,before_values,after_values) values(p.id,p_actor,a.id,old_value,jsonb_build_object('work_start',a.work_start,'work_end',a.work_end,'notes',a.notes));
  end loop;
  update public.ai_attendance_imports set status='succeeded' where id=p.id;
  insert into public.ai_action_audit(actor_id,action,target_id,outcome) values(p_actor,'import_attendance',p.event_id,'succeeded');
  return jsonb_build_object('status','succeeded','eventId',p.event_id,'replayed',false);
end;
$target$;target_hash:='79060efacca695d7f86f90ba751ac628';end if;
if target_body is null then raise exception 'Unrecognized rollback mapping';end if;
execute replace(pg_get_functiondef(p.oid),p.prosrc,target_body);
select * into p from pg_proc where oid=to_regprocedure('public.confirm_ai_attendance(uuid,uuid)');
if md5(btrim(replace(p.prosrc,chr(13),''),chr(32)||chr(9)||chr(10)))<>target_hash then raise exception 'Rollback postcondition failed';end if;
end;$undo$;
notify pgrst,'reload schema';commit;
