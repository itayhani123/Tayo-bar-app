-- Reviewed target: migration 028 plus the supplied Production buttons-unavailable wording.
create or replace function public.execute_whatsapp_attendance_decision(p_id uuid,p_lease uuid) returns jsonb
language plpgsql security invoker set search_path='' set statement_timeout='20s' as $$
declare d public.whatsapp_attendance_decisions; q public.whatsapp_attendance_inbox; role_name text; decision_result jsonb; feedback text;
begin
 if exists(select 1 from public.whatsapp_attendance_decisions decision_row join public.whatsapp_attendance_inbox inbox_row on inbox_row.id=decision_row.inbox_id where decision_row.id=p_id and inbox_row.report_type='inventory') then return public.execute_inventory_decision(p_id,p_lease);end if;
 select * into d from public.whatsapp_attendance_decisions where id=p_id for update;
 if d.id is null or d.lease_token is distinct from p_lease then return jsonb_build_object('status','stale'); end if;
 if d.status='done' then return d.result; end if;
 if d.status<>'processing' or d.lease_until<=now() then return jsonb_build_object('status','stale'); end if;
 select * into q from public.whatsapp_attendance_inbox where id=d.inbox_id for update;
 select p.role into role_name from public.whatsapp_attendance_senders s join public.profiles p on p.id=s.user_id where s.phone=d.phone and s.user_id=d.actor_id and s.enabled for share of s,p;
 if role_name is null or role_name not in ('owner','manager') or q.actor_id<>d.actor_id or q.phone<>d.phone then
  decision_result:=jsonb_build_object('status','forbidden'); feedback:='⚠️ ההרשאה לדיווח אינה פעילה. פנו לבעלים.';
 elsif q.status='approved' then decision_result:=jsonb_build_object('status','succeeded','replayed',true); feedback:='✅ הדיווח כבר נשמר. לא בוצע עדכון נוסף. לשינוי השעות פתחו את האירוע באפליקציה.';
 elsif q.status='rejected' then decision_result:=jsonb_build_object('status','cancelled'); feedback:='❌ הדיווח בוטל. לא נשמרו שעות.';
 elsif q.confirmation_token is distinct from d.token or q.status<>'review' then
  decision_result:=jsonb_build_object('status','report_changed'); feedback:='⚠️ הכפתור שייך לסיכום ישן או לדיווח שהשתנה. שלחו דיווח חדש לבדיקה.';
 elsif q.confirmation_expires_at is not null and d.received_at>q.confirmation_expires_at then
  decision_result:=jsonb_build_object('status','expired'); feedback:='⚠️ חלפו 10 דקות משליחת הסיכום. לא נשמרו שעות מהאישור הזה. שלחו שוב את הדיווח לקבלת כפתורים חדשים.';
 elsif d.source_type='interactive.button_reply' and d.received_at>clock_timestamp()-interval '1 hour' and exists(
  select 1 from public.whatsapp_attendance_receipts r where r.inbox_id=q.id and r.kind='summary'
   and r.status in ('pending','processing') and r.message_payload->>'policy'='buttons_attendance_v2'
   and r.message_payload->>'confirmation_token'=d.token::text
 ) then
  -- A fast reply can precede the sender worker's delivery-ack commit. Keep the
  -- decision durable; never report failure or consume crash retries for waiting.
  update public.whatsapp_attendance_decisions set status='pending',attempts=greatest(attempts-1,0),lease_until=null where id=d.id;
  return jsonb_build_object('status','awaiting_delivery');
 elsif q.preview->>'confirmationPolicy' is distinct from 'buttons_attendance_v2' then
  decision_result:=jsonb_build_object('status','report_changed'); feedback:='⚠️ הסיכום נוצר בגרסה קודמת. שלחו שוב את הדיווח לקבלת כפתורים חדשים.';
 elsif not exists(
  select 1 from public.whatsapp_attendance_receipts r where r.inbox_id=q.id and r.kind='summary'
   and r.status in ('sent','delivered','read') and r.provider_message_id is not null
   and r.message_payload->>'policy'='buttons_attendance_v2'
   and r.message_payload->>'confirmation_token'=d.token::text
   and (d.reply_context_message_id is null or d.reply_context_message_id=r.provider_message_id)
   and d.source_type='interactive.button_reply' and q.confirmation_expires_at is not null
 ) then
  decision_result:=jsonb_build_object('status','buttons_unavailable'); feedback:='⚠️ האישור ב־WhatsApp אינו זמין כרגע. פתחו את הדיווח באפליקציה ובקשו לשלוח כפתורים מחדש.';
 elsif d.decision='cancel' then
  perform public.review_whatsapp_attendance(d.actor_id,q.id,'reject');
  decision_result:=jsonb_build_object('status','cancelled'); feedback:='❌ הדיווח בוטל. לא נשמרו שעות.';
 elsif role_name<>'owner' and coalesce((select numeric_value from public.business_settings where key='whatsapp_attendance_owner_approval_required'),0)=1 then
  decision_result:=jsonb_build_object('status','forbidden'); feedback:='ℹ️ לפי הגדרות העסק נדרש אישור בעלים. פנו לבעלים באפליקציה.';
 elsif q.proposal_id is null or q.confirmation_proposal is distinct from q.proposal_id
  or coalesce(jsonb_array_length(q.preview->'issues'),1)>0
  or coalesce(jsonb_array_length(q.preview->'rows'),0)=0
  or exists(select 1 from jsonb_array_elements(q.preview->'rows') r where r->>'employeeId' is null or jsonb_array_length(r->'issues')>0) then
  decision_result:=jsonb_build_object('status','needs_correction'); feedback:='⚠️ לא ניתן לשמור את הדיווח. בדקו את השמות והשעות ושלחו דיווח מתוקן.';
 else
  begin
   -- Intake time is stamped by PostgreSQL, not by the browser or the sender.
   -- A timely click may wait in the durable queue past its original deadline.
   -- Only this report's isolated pending proposal receives processing grace.
   perform id from public.ai_attendance_imports where id=q.proposal_id for update;
   lock table public.event_assignments in share row exclusive mode;
   if exists(select 1 from public.ai_attendance_imports i where i.id=q.proposal_id and i.status='succeeded' and exists(
    select 1 from jsonb_array_elements(i.payload) r where (select count(*) from public.event_assignments a
     where a.event_id=i.event_id and a.employee_id=(r->>'employee_id')::uuid
      and a.work_start=(r->>'work_start')::timestamptz and a.work_end=(r->>'work_end')::timestamptz)<>1
   )) then
    decision_result:=jsonb_build_object('status','stale');
   elsif exists(select 1 from public.whatsapp_attendance_inbox other where other.id<>q.id and (other.proposal_id=q.proposal_id or other.confirmation_proposal=q.proposal_id))
    and exists(select 1 from public.ai_attendance_imports where id=q.proposal_id and status='pending') then
    decision_result:=jsonb_build_object('status','stale');
   else
    update public.ai_attendance_imports set expires_at=greatest(expires_at,clock_timestamp()+interval '2 minutes')
     where id=q.proposal_id and actor_id=d.actor_id and status='pending';
    decision_result:=public.approve_whatsapp_attendance(d.actor_id,q.id,q.proposal_id,false);
   end if;
  exception when others then decision_result:=jsonb_build_object('status','failed'); end;
  if decision_result->>'status'='succeeded' then
   update public.whatsapp_attendance_receipts set message_at=greatest(message_at,d.message_at) where inbox_id=q.id and kind='result';
  else
   feedback:='⚠️ לא ניתן לשמור את הדיווח. '||case decision_result->>'status' when 'stale' then 'השעות או השיבוץ השתנו מאז הסיכום. שלחו שוב את הדיווח לבדיקה.' when 'expired' then 'תוקף האישור פג. שלחו שוב את הדיווח.' when 'forbidden' then 'אין הרשאה לאישור זה. פנו לבעלים.' else 'השמירה נכשלה. לא נשמרו שעות או שיבוצים חלקיים. נסו שוב או פנו לבעלים.' end;
   update public.whatsapp_attendance_inbox set status='failed',error_code='WHATSAPP_CONFIRMATION_'||upper(decision_result->>'status') where id=q.id and status='review';
  end if;
 end if;
 if feedback is not null then
  insert into public.whatsapp_attendance_receipts(inbox_id,phone,message_at,kind,dedupe_key,body)
  values(q.id,d.phone,d.message_at,'feedback','decision:'||d.id,feedback) on conflict(dedupe_key) do nothing;
 end if;
 update public.whatsapp_attendance_decisions set status='done',result=decision_result,lease_until=null where id=d.id;
 insert into public.whatsapp_attendance_audit(actor_id,inbox_id,action) values(d.actor_id,q.id,'whatsapp_'||d.decision||'_'||(decision_result->>'status'));
 return decision_result;
end; $$;
