begin;
select pg_advisory_xact_lock(hashtextextended('tayo.opening.upgrade',0));

-- Access is tied to the proposal's original role. Existing Owner receipts
-- continue to require Owner access even if the sender is now a Manager.
create function public.opening_manager_proposal_active(p_actor uuid,p_phone text,p_proposal uuid)
returns boolean language sql stable security invoker set search_path='' as $$
 select exists(select 1 from public.ai_attendance_imports i
  join public.profiles p on p.id=i.actor_id
  where i.id=p_proposal and i.actor_id=p_actor and i.actor_role='manager' and p.role='manager'
    and public.opening_actor_active(p_actor,p_phone,false));
$$;
revoke all on function public.opening_manager_proposal_active(uuid,text,uuid) from public,anon,authenticated;
grant execute on function public.opening_manager_proposal_active(uuid,text,uuid) to service_role;

-- Patch only reviewed 035 function bodies, preserving OIDs, ACLs and settings.
do $migration$
declare
 signature text;
 source text;
 definition text;
 patched text;
 before_hash text;
 after_hash text;
 expected_hash text;
begin
 for signature,before_hash,after_hash in values
  ('public.confirm_ai_attendance(uuid,uuid)','809732adf8ca6aefcf7d7734e1af8cd1','eaec045afa6fdb1319e825caaa6d4cb9'),
  ('public.authorize_whatsapp_opening_receipt(uuid,uuid)','e1b257a4e391b9985f9a55ba0d29ff77','8440c352fc468c66a4403ab9bd83aa0f'),
  ('public.ack_whatsapp_opening_receipt(uuid,uuid,text,boolean,int)','c2614ba9c648bba53e3ce5262828aebc','1626a2239e731b568f9d83985bbe70b6'),
  ('public.execute_whatsapp_opening_decision(uuid,uuid)','25b38687bb3f45a38153a9aa14d1d7e0','2bdb33e56dd318d874dd2b633f166060'),
  ('public.attendance_opening_applied(uuid,uuid)','15e3b4f08a4af4d34f9d0b5bdee4eaed','c95b951b0b272400061759adc95139d2'),
  ('public.register_ai_attendance(uuid,text,uuid,jsonb,jsonb,text,boolean)','af79664ef92713c966756a46847dab63','5d3bcb72c62cbb141700824c953f0bb9')
 loop
  select replace(prosrc,chr(13),''),replace(pg_get_functiondef(oid),chr(13),'')
    into source,definition from pg_proc where oid=to_regprocedure(signature);
  expected_hash:=md5(btrim(source,chr(32)||chr(9)||chr(10)));
  if signature='public.register_ai_attendance(uuid,text,uuid,jsonb,jsonb,text,boolean)' and expected_hash='789275960c1f857292d6e4e2c0543958' then
   before_hash:='789275960c1f857292d6e4e2c0543958'; after_hash:='ee3923b747554c79abb17708580e0186';
  end if;
  if expected_hash is distinct from before_hash then
   raise exception 'Unexpected function body for %',signature;
  end if;

  patched:=source;
  case signature
   when 'public.confirm_ai_attendance(uuid,uuid)' then
    patched:=replace(patched,$fragment$      if live_role <> 'owner' or r->'opening'$fragment$,replace($fragment$      if live_role='manager' and not exists(
        select 1 from public.whatsapp_attendance_inbox q
        where q.proposal_id=p.id and q.confirmation_proposal=p.id and q.actor_id=p_actor
          and q.report_type='attendance' and q.status='review'
          and q.message_text ~ '(^|[^א-תA-Za-z0-9])פתיחה($|[^א-תA-Za-z0-9])'
      ) then raise exception 'Invalid opening authorization';end if;
      if r->'opening'$fragment$,chr(13),''));
    patched:=replace(patched,$fragment$not public.opening_actor_active(p_actor,q.phone,true)$fragment$,$fragment$not public.opening_actor_active(p_actor,q.phone,live_role='owner')$fragment$);
   when 'public.authorize_whatsapp_opening_receipt(uuid,uuid)' then
    patched:=replace(patched,$fragment$public.opening_actor_active(q.actor_id,r.phone,true)$fragment$,replace($fragment$(public.opening_actor_active(q.actor_id,r.phone,true)
  or public.opening_manager_proposal_active(q.actor_id,r.phone,q.proposal_id))$fragment$,chr(13),''));
   when 'public.ack_whatsapp_opening_receipt(uuid,uuid,text,boolean,int)' then
    patched:=replace(patched,$fragment$public.opening_actor_active(q.actor_id,r.phone,true)$fragment$,replace($fragment$(public.opening_actor_active(q.actor_id,r.phone,true)
  or public.opening_manager_proposal_active(q.actor_id,r.phone,q.proposal_id))$fragment$,chr(13),''));
   when 'public.execute_whatsapp_opening_decision(uuid,uuid)' then
    patched:=replace(patched,$fragment$if not public.opening_actor_active(d.actor_id,d.phone,d.decision='confirm') then$fragment$,replace($fragment$if not (public.opening_actor_active(d.actor_id,d.phone,d.decision='confirm')
  or (d.decision='confirm' and public.opening_manager_proposal_active(d.actor_id,d.phone,q.proposal_id))) then$fragment$,chr(13),''));
   when 'public.attendance_opening_applied(uuid,uuid)' then
    patched:=replace(patched,$fragment$809732adf8ca6aefcf7d7734e1af8cd1$fragment$,$fragment$eaec045afa6fdb1319e825caaa6d4cb9$fragment$);
    patched:=replace(patched,$fragment$af79664ef92713c966756a46847dab63$fragment$,$fragment$5d3bcb72c62cbb141700824c953f0bb9$fragment$);
    patched:=replace(patched,$fragment$789275960c1f857292d6e4e2c0543958$fragment$,$fragment$ee3923b747554c79abb17708580e0186$fragment$);
   else
    patched:=replace(patched,'809732adf8ca6aefcf7d7734e1af8cd1','eaec045afa6fdb1319e825caaa6d4cb9');
  end case;
  if md5(btrim(patched,chr(32)||chr(9)||chr(10))) is distinct from after_hash then
   raise exception 'Unexpected patched function body for %',signature;
  end if;
  execute replace(definition,source,patched);
  if (select md5(btrim(replace(prosrc,chr(13),''),chr(32)||chr(9)||chr(10)))
      from pg_proc where oid=to_regprocedure(signature)) is distinct from after_hash then
   raise exception 'Function patch did not take effect for %',signature;
  end if;
 end loop;
end;
$migration$;

notify pgrst,'reload schema';
commit;
