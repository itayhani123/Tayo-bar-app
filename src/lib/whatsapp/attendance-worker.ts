import { openingEntries } from "@/features/ai-assistant/opening-shift";
import {EVENT_SELECTION_POLICY,eventSelectionParts} from "./event-selection";
import {attendanceExtractionSchema} from "@/features/ai-assistant/attendance";
import type { SupabaseClient } from "@supabase/supabase-js";
import { extractAttendance, previewAttendance, previewWhatsAppAttendance, WHATSAPP_ATTENDANCE_POLICY, AttendanceDatabaseError } from "@/features/ai-assistant/attendance-service";
import { AttendanceDeliveryError } from "./attendance-delivery";
import {AttendanceInputError} from "@/features/ai-assistant/attendance-input";
import { attendanceSummary, splitAttendanceMessage, type AttendanceReplyButton } from "./attendance-messages";
import {classifyAttendanceFailure,type AttendanceProcessingStage} from "./attendance-failures";
import {processInventoryReport} from "@/features/inventory/whatsapp";
import {INVENTORY_POLICY} from "@/features/inventory/domain";
import {classifyWhatsAppReport,reportClarification} from "./report-routing";

export type InboxJob = { extracted?:unknown;preview?:{eventSelection?:{state?:string;eventId?:string;token?:string;expiresAt?:string}}; id: string; report_type?:string;provider_message_id?:string; actor_id: string; phone: string; message_text: string; message_at: string; lease_token: string; attempts: number };
type ReceiptJob = { status?:string; id: string; inbox_id: string; phone: string; message_at: string; lease_token: string; attempts: number; kind?: string; body?: string; part_index?: number; message_payload?: {requires_payroll_access?:boolean;policy?:string;token?:string;parts?:string[];buttons?:AttendanceReplyButton[]} };
async function claimOpening(db:SupabaseClient,name:string,signal:AbortSignal){
  const result=await db.rpc(name).abortSignal(signal);
  if(result.error){
    if(["PGRST202","42883"].includes(result.error.code))return null;
    // The legacy claimant cannot see protected rows. Keep ordinary attendance
    // and inventory running even when the optional protected queue is unhealthy.
    console.error("Opening queue unavailable",{code:"OPENING_CLAIM_FAILED",databaseCode:result.error.code});
    return null;
  }
  return result.data;
}
const openingTurns=new WeakMap<SupabaseClient,{receipt:number;decision:number}>();
async function claimReportJob(db:SupabaseClient,kind:"receipt"|"decision",signal:AbortSignal){
 const turn=openingTurns.get(db)??{receipt:0,decision:0};openingTurns.set(db,turn);
 const preferOpening=(turn[kind]++%2)===1;
 const openingName=kind==="receipt"?"claim_whatsapp_opening_receipt":"claim_whatsapp_opening_decision";
 if(preferOpening){const data=await claimOpening(db,openingName,signal);if(data)return{data,error:null,opening:true};}
 const legacy=await db.rpc(kind==="receipt"?"claim_whatsapp_attendance":"claim_whatsapp_attendance_decision",kind==="receipt"?{p_receipt:true}:undefined).abortSignal(signal);
 if(legacy.error||legacy.data)return{...legacy,opening:false};
 if(!preferOpening){const data=await claimOpening(db,openingName,signal);if(data)return{data,error:null,opening:true};}
 return{...legacy,opening:false};
}
export const receiptText = "דיווח הנוכחות שלך אושר, וכל שעות העבודה נשמרו באירוע בהצלחה. ניתן לראות את הפרטים באפליקציית Tayo Bar.";
export async function processAttendanceInbox(db: SupabaseClient, signal: AbortSignal, deps: { extract?: typeof extractAttendance; preview?: typeof previewAttendance; inventory?:typeof processInventoryReport } = {}) {
  const claimed = await db.rpc("claim_whatsapp_attendance", { p_receipt: false }).abortSignal(signal);
  if (claimed.error) throw new Error("INBOX_CLAIM_FAILED");
  const job = claimed.data as InboxJob | null; if (!job) return 0;
  console.info("WhatsApp attendance worker",{stage:"claimed",reportId:job.id,messageId:job.provider_message_id,attempt:job.attempts,policy:WHATSAPP_ATTENDANCE_POLICY});
  let stage:AttendanceProcessingStage="sender_lookup";
  try {
    const [sender, profile] = await Promise.all([
      db.from("whatsapp_attendance_senders").select("user_id,enabled,auto_save").eq("phone",job.phone).single(),
      db.from("profiles").select("role").eq("id",job.actor_id).single(),
    ]);
    if (sender.error || profile.error) throw new AttendanceDatabaseError(sender.error?"whatsapp_attendance_senders":"profiles",(sender.error??profile.error)?.code);
    if (!sender.data?.enabled || sender.data.user_id!==job.actor_id || !["owner","manager"].includes(profile.data?.role)) {
      await db.from("whatsapp_attendance_inbox").update({ status: "rejected", error_code: "SENDER_REVOKED", lease_until: null }).eq("id",job.id).eq("lease_token",job.lease_token); return 1;
    }
    stage="extraction";
    const reportType=classifyWhatsAppReport(job.message_text);
    console.info("WhatsApp report routing",{stage:"classification",reportId:job.id,messageId:job.provider_message_id,storedType:job.report_type,reportType,attempt:job.attempts});
    if(reportType==="clarification")throw new AttendanceInputError(reportClarification);
    const domain=reportType==="attendance"?"attendance":"inventory";
    if(domain!==job.report_type&&(domain==="inventory"||job.report_type!==undefined)){
      // Repair old classifications only for this claimed lease, before preparing
      // any proposal. Never reset queues or touch already reviewed reports.
      const routed=await db.from("whatsapp_attendance_inbox").update({report_type:domain}).eq("id",job.id).eq("status","processing").eq("lease_token",job.lease_token).select("id").maybeSingle();
      if(routed.error)throw new AttendanceDatabaseError("route_whatsapp_report",routed.error.code);
      if(!routed.data)return 1;
    }
    if(domain==="inventory"){await (deps.inventory??processInventoryReport)(db,job,signal,undefined,next=>{stage=next;});return 1;}
    const selectedEventId=job.preview?.eventSelection?.state==="selected"?job.preview.eventSelection.eventId:undefined;
    const extracted = openingEntries(job.message_text, selectedEventId?attendanceExtractionSchema.parse(job.extracted):await (deps.extract ?? extractAttendance)(job.message_text,signal));
    // This only prepares existing employees for assignment. The signed, actor-bound
    // WhatsApp confirmation is still mandatory before the atomic write.
    const storedExtraction={...extracted,entries:extracted.entries.map(({name,direction,time,note})=>({name,direction,time,note}))};
    stage="preview";
    const preview = await previewWhatsAppAttendance(db,job.actor_id,profile.data.role,extracted,selectedEventId?{eventId:selectedEventId,rows:[]}:undefined,signal,deps.preview,job.id);
    stage="pending_approval";
    if(!preview.eventId&&preview.events.length>1){
      if(preview.events.length>20)throw new AttendanceInputError("נמצאו יותר מ־20 אירועים. ציינו תאריך מלא, סוג אירוע ושם לקוח כדי לצמצם את האפשרויות.");
      const prepared=await db.rpc("prepare_whatsapp_event_selection",{p_inbox:job.id,p_lease:job.lease_token,p_extracted:storedExtraction,p_preview:preview,p_parts:eventSelectionParts(preview),p_ids:preview.events.map(e=>e.id)}).abortSignal(signal);
      if(prepared.error){if(prepared.error.message==="EVENT_SELECTION_REQUIRES_NEW_REPORT")throw new AttendanceInputError("?????? ??? ??? ???? ????? ????. ???? ????? ??? ??? ????? ????? ??? ????? ????? ????.");throw new AttendanceDatabaseError("prepare_whatsapp_event_selection",prepared.error.code);}
      return 1;
    }
    const result = await db.rpc("complete_whatsapp_attendance_analysis", { p_inbox:job.id,p_lease:job.lease_token,p_extracted:storedExtraction,p_preview:preview,p_parts:attendanceSummary(preview) }).abortSignal(signal);
    if(result.error){
      const failure=new AttendanceDatabaseError("complete_whatsapp_attendance_analysis",result.error.code);
      if(result.error.code==="22023"&&result.error.message==="WHATSAPP_WORKER_VERSION_MISMATCH")failure.message="WHATSAPP_WORKER_VERSION_MISMATCH";
      throw failure;
    }
    console.info("WhatsApp attendance worker",{stage:"prepared",reportId:job.id,messageId:job.provider_message_id,committed:result.data===true,rows:preview.rows.length,issues:preview.issues.length});
    return 1;
  } catch(error) {
    let failureError=error;
    if(error instanceof AttendanceInputError){
      stage="correction";
      const corrected=await db.rpc("request_whatsapp_attendance_correction",{p_inbox:job.id,p_lease:job.lease_token,p_message:error.message}).abortSignal(signal);
      if(corrected.error)failureError=new AttendanceDatabaseError("request_whatsapp_attendance_correction",corrected.error.code);
      else{console.info("WhatsApp attendance worker",{stage:"correction_queued",reportId:job.id,messageId:job.provider_message_id});return 1;}
    }
    const failure=classifyAttendanceFailure(failureError,stage),terminal=!failure.retryable||job.attempts>=5;
    console.error("WhatsApp attendance processing failed",{...failure,reportId:job.id,messageId:job.provider_message_id,attempt:job.attempts,terminal,policy:WHATSAPP_ATTENDANCE_POLICY});
    const result = await db.from("whatsapp_attendance_inbox").update({ status: terminal ? "failed" : "pending", error_code: failure.code, available_at: new Date(Date.now()+Math.min(3600,30*2**job.attempts)*1000).toISOString(), lease_until: null }).eq("id",job.id).eq("status","processing").eq("lease_token",job.lease_token).select("id").maybeSingle();
    if (result.error) {console.error("WhatsApp attendance failure persistence failed",{...classifyAttendanceFailure(new AttendanceDatabaseError("persist_failure",result.error.code),stage),reportId:job.id,attempt:job.attempts});throw new Error("INBOX_RETRY_FAILED");}
    if(!result.data){console.info("WhatsApp attendance lease superseded",{reportId:job.id,attempt:job.attempts});return 1;}
    if(terminal){
      const queued=await db.rpc("queue_whatsapp_attendance_failure",{p_inbox:job.id,p_lease:job.lease_token});
      if(queued.error){console.error("WhatsApp attendance failure notification failed",{...classifyAttendanceFailure(new AttendanceDatabaseError("queue_whatsapp_attendance_failure",queued.error.code),stage),reportId:job.id,attempt:job.attempts});throw new Error("FAILURE_FEEDBACK_FAILED");}
    }
    return 1;
  }
}
export async function processAttendanceReceipt(db: SupabaseClient, send: (phone: string, text: string, useTemplate: boolean, buttons?: AttendanceReplyButton[], kind?:string) => Promise<string>, signal: AbortSignal, hasTemplate: boolean, hasUpdateTemplate = false) {
  const claimed = await claimReportJob(db,"receipt",signal);
  if (claimed.error) throw new Error("RECEIPT_CLAIM_FAILED");
  const job = claimed.data as ReceiptJob | null; if (!job) return 0;
  const payroll=claimed.opening||job.status==="opening_processing"||job.message_payload?.requires_payroll_access===true;
  try {
    if(payroll&&job.message_payload?.requires_payroll_access!==true)throw new AttendanceDeliveryError("PAYROLL_METADATA_MISSING",false);
    if(job.kind==="summary"&&![WHATSAPP_ATTENDANCE_POLICY,INVENTORY_POLICY].includes(job.message_payload?.policy||""))throw new AttendanceDeliveryError("SUMMARY_POLICY_OUTDATED",false);
    if(job.kind==="summary"&&!job.message_payload?.buttons?.length)throw new AttendanceDeliveryError("INTERACTIVE_REQUIRED",false);
    if(job.kind){
      const report=await db.from("whatsapp_attendance_inbox").select("actor_id,status,report_type,preview").eq("id",job.inbox_id).single();
      if(report.error)throw report.error;
      if(job.kind==="summary"&&((report.data.report_type==="inventory")!==(job.message_payload?.policy===INVENTORY_POLICY)))throw new AttendanceDeliveryError("SUMMARY_POLICY_OUTDATED",false);
      if(job.message_payload?.policy===EVENT_SELECTION_POLICY){
        const choice=report.data.preview?.eventSelection;
        if(report.data.status!=="review"||choice?.state!=="awaiting"||choice.token!==job.message_payload.token||Date.parse(choice.expiresAt)<=Date.now()){
          const expired=await db.from("whatsapp_attendance_receipts").update({status:"expired",error_code:"EVENT_SELECTION_SUPERSEDED",lease_until:null}).eq("id",job.id).eq("lease_token",job.lease_token);if(expired.error)throw expired.error;return 1;
        }
      }
      const sender=await db.from("whatsapp_attendance_senders").select("user_id,enabled").eq("phone",job.phone).single();
      const profile=await db.from("profiles").select("role").eq("id",report.data.actor_id).single();
      if(sender.error||profile.error)throw new Error("DELIVERY_AUTH_UNAVAILABLE");
      if(!sender.data.enabled||sender.data.user_id!==report.data.actor_id||!["owner","manager"].includes(profile.data.role)||(job.kind==="summary"&&report.data.status!=="review")){
        const expired=await db.from("whatsapp_attendance_receipts").update({status:"expired",error_code:"DELIVERY_SUPERSEDED_OR_UNAUTHORIZED",lease_until:null}).eq("id",job.id).eq("lease_token",job.lease_token);if(expired.error)throw expired.error;return 1;
      }
    }
    const latest = await db.rpc("whatsapp_attendance_service_window",{p_phone:job.phone}).abortSignal(signal);
    if (latest.error) throw new Error("WINDOW_LOOKUP_FAILED");
    const lastAt=Date.parse(latest.data as string);
    const outsideWindow = !Number.isFinite(lastAt)||Date.now()-lastAt>23.9*3600000;
    if((job.kind==="summary"||job.message_payload?.policy===EVENT_SELECTION_POLICY)&&outsideWindow)throw new AttendanceDeliveryError("INTERACTIVE_WINDOW_CLOSED",false);
    const templateAvailable=job.kind&&job.kind!=="result"?hasUpdateTemplate:hasTemplate;
    if (outsideWindow && !templateAvailable) {
      const expired = await db.from("whatsapp_attendance_receipts").update({ status: "expired", error_code: "APPROVED_TEMPLATE_REQUIRED", lease_until: null }).eq("id",job.id).eq("lease_token",job.lease_token);
      if (expired.error) throw new Error("RECEIPT_SAVE_FAILED"); return 1;
    }
    const parts=job.message_payload?.parts??splitAttendanceMessage(job.body||receiptText);
    const index=job.part_index??0;
    const final=outsideWindow||index>=parts.length-1;
    if(payroll){
      // This is deliberately the last awaited I/O before invoking Meta. No
      // mutable preview participates in deciding whether this message has pay.
      const access=await db.rpc("authorize_whatsapp_opening_receipt",{p_id:job.id,p_lease:job.lease_token}).abortSignal(signal);
      if(access.error)throw new AttendanceDeliveryError("PAYROLL_AUTH_UNAVAILABLE",true);
      if(access.data!==true||outsideWindow)throw new AttendanceDeliveryError("PAYROLL_ACCESS_REVOKED",false);
    }
    signal.throwIfAborted();
    const providerId = await send(job.phone,parts[index]||receiptText,outsideWindow,final&&!outsideWindow?job.message_payload?.buttons:undefined,job.kind);
    const updated = await db.rpc(payroll?"ack_whatsapp_opening_receipt":"ack_whatsapp_attendance_receipt",{p_receipt:job.id,p_lease:job.lease_token,p_provider:providerId,p_final:final,p_next_index:final?parts.length:index+1}).abortSignal(signal);
    if (updated.error) throw new Error("RECEIPT_SAVE_FAILED");
    if(updated.data!==true)throw new AttendanceDeliveryError("DELIVERY_ACK_NOT_COMMITTED",true);
    console.info("WhatsApp attendance delivery",{stage:"acknowledged",reportId:job.inbox_id,receiptId:job.id,messageId:providerId,final,committed:updated.data===true});
  } catch(error) {
    const delivery=error instanceof AttendanceDeliveryError?error:null;
    const code=delivery?.code??"RECEIPT_SEND_FAILED";
    const terminal=job.attempts>=5 || delivery?.retryable===false;
    const result = await db.from("whatsapp_attendance_receipts").update({ status: payroll?(terminal?"opening_failed":"opening_pending"):(terminal?"failed":"pending"), error_code: code, available_at: new Date(Date.now()+60*2**job.attempts*1000).toISOString(), lease_until: null }).eq("id",job.id).eq("lease_token",job.lease_token);
    if (result.error) throw new Error("RECEIPT_RETRY_FAILED");
    console.error("WhatsApp attendance delivery failed",{code,reportId:job.inbox_id,receiptId:job.id,attempt:job.attempts,...(delivery?.httpStatus?{httpStatus:delivery.httpStatus}:{}),...(delivery?.metaCode?{metaCode:delivery.metaCode}:{})});
  }
  return 1;
}

export async function processAttendanceDecision(db:SupabaseClient,signal:AbortSignal){
 const claimed=await claimReportJob(db,"decision",signal);
 if(claimed.error)throw new Error("DECISION_CLAIM_FAILED");
 const job=claimed.data as {id:string;lease_token:string}|null;if(!job)return 0;
 const result=await db.rpc(claimed.opening?"execute_whatsapp_opening_decision":"execute_whatsapp_attendance_decision",{p_id:job.id,p_lease:job.lease_token}).abortSignal(signal);
 if(result.error){console.error("WhatsApp attendance decision outcome unverified",{code:"DECISION_RECHECK_REQUIRED"});throw new Error("DECISION_RECHECK_REQUIRED");}
 console.info("WhatsApp attendance decision",{decisionId:job.id,status:(result.data as {status?:string})?.status});
 return 1;
}
