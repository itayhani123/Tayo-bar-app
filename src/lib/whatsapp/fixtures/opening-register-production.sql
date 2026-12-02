-- Exact user-supplied Production function; CRLF retained in prosrc.
CREATE OR REPLACE FUNCTION public.register_ai_attendance(p_actor uuid,p_role text,p_event uuid,p_payload jsonb,p_expected jsonb,p_fingerprint text,p_allow_new boolean) RETURNS jsonb LANGUAGE plpgsql SET search_path TO '' SET statement_timeout TO '8s' AS $function$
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
$function$;
