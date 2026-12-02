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
