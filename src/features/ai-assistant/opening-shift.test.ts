import assert from "node:assert/strict";
import test from "node:test";
import { openingEntries } from "./opening-shift";
import { attendanceRangeEntries } from "./attendance-input";
import { attendanceTimes, buildAttendanceRows, cleanAttendanceName, type AttendanceExtraction } from "./attendance";
import { attendanceSummary } from "@/lib/whatsapp/attendance-messages";
import { getAssignmentSalary } from "@/features/event-staffing/calculations";
import type { EventAssignment } from "@/features/event-staffing/types";
import {formatMoney} from "@/lib/hebrew";

const text = "דניאל פתיחה 16:00-02:00\nרועי 18:00-02:00 פתיחה\nנועה 18:00-02:00";
const extraction = (message = text): AttendanceExtraction => ({venue:null,day:null,month:null,year:null,weekday:null,entries:attendanceRangeEntries(message)!});
test("opening is scoped to the named employee, before/after times and across midnight",()=>{
  const result=openingEntries(text,extraction());
  const employees=["דניאל","רועי","נועה"].map((full_name,i)=>({id:String(i),full_name}));
  const rows=buildAttendanceRows(result,employees,[],"2026-11-12");
  assert.deepEqual(rows.map(row=>[row.name,!!row.opening,row.minutes]),[["דניאל",true,600],["רועי",true,480],["נועה",false,480]]);
});
test("model flags and free notes cannot authorize opening; duplicate markers are one boolean",()=>{
  const e=extraction("דניאל 16:00-02:00");e.entries.forEach(entry=>{entry.opening=true;entry.note="פתיחה";});
  assert.ok(openingEntries("דניאל 16:00-02:00",e).entries.every(entry=>!entry.opening));
  assert.ok(openingEntries("דניאל פתיחה פתיחה 16:00-02:00",extraction("דניאל 16:00-02:00")).entries.every(entry=>entry.opening));
  assert.equal(cleanAttendanceName("פתיחאל").name,"פתיחאל");
});
test("negative, ambiguous and unattached markers require clarification",()=>{
  for(const line of ["דניאל לא פתיחה 16:00-02:00","דניאל אולי פתיחה 16:00-02:00","פתיחה","דניאל ורועי פתיחה 16:00-02:00","דניאל פתיחה? 16:00-02:00"])
    assert.throws(()=>openingEntries(line,extraction()));
});
test("rate affects the entire overnight shift using existing money units and calculations",()=>{
  for(const base of [50,55,60,52.5]){
    const times=attendanceTimes("2026-11-12","16:00","02:00");
    const rate=base+5;
    assert.equal(getAssignmentSalary({payType:"hourly",hourlyRate:rate,workStart:times.work_start,workEnd:times.work_end} as EventAssignment),rate*10);
  }
  const times=attendanceTimes("2026-11-12","20:00","01:15");
  const salary=getAssignmentSalary({payType:"hourly",hourlyRate:57.5,workStart:times.work_start,workEnd:times.work_end} as EventAssignment);
  assert.equal(salary,301.875);assert.match(formatMoney(salary!),/301\.88/);
});
test("confirmation explicitly names premium and final hourly rate",()=>{
  const rows=buildAttendanceRows(extraction("דניאל 16:00-02:00"),[{id:"1",full_name:"דניאל"}],[],"2026-11-12");
  rows[0].opening=true;rows[0].openingRate=57.5;
  const message=attendanceSummary({extracted:extraction(),events:[{id:"e",event_date:"2026-11-12",venue_id:null,venueName:"אולם",client_name:"לקוח"}],eventId:"e",employees:[],rows,issues:[]}).join("\n");
  assert.match(message,/משמרת פתיחה/);assert.match(message,/5\.00 ₪/);assert.match(message,/57\.50 ₪/);
});
