import { cleanAttendanceName, normalizeAttendanceName, type AttendanceExtraction } from "./attendance";
import { AttendanceInputError } from "./attendance-input";

const marker = /(?<![\p{L}\p{N}])פתיחה(?![\p{L}\p{N}])/u;
const annotation = /(?:[-–—־]\s*)?(?<![\p{L}\p{N}])פתיחה(?![\p{L}\p{N}])(?:\s*[-–—־])?/gu;

// Only the original report can authorize the per-employee flag. Model notes,
// including historical notes, are never a source of pay instructions.
export function openingEntries(text: string, extracted: AttendanceExtraction): AttendanceExtraction {
  const names = new Set<string>();
  for (const line of text.split(/\r?\n/).filter(line => marker.test(line))) {
    if (/(?<![\p{L}\p{N}])(?:לא|בלי|ללא|אולי|האם|ביטול|לבטל)(?![\p{L}\p{N}]).*פתיחה|\?.*פתיחה|פתיחה\s*\?/u.test(line))
      throw new AttendanceInputError("סימון הפתיחה אינו חד־משמעי. שלחו דיווח מתוקן לכל עובד; לא נשמרו שעות או שכר.");
    const name = normalizeAttendanceName(line.replace(/\d{1,2}:\d{2}/g, " ").replace(annotation, " ").replace(/[–—:]/g, " "));
    const matches = new Set(extracted.entries.filter(entry => cleanAttendanceName(entry.name).name === name).map(entry => cleanAttendanceName(entry.name).name));
    if (!name || matches.size !== 1)
      throw new AttendanceInputError("לא ברור לאיזה עובד שייכת הפתיחה. כתבו שם עובד, פתיחה ושעות באותה שורה.");
    names.add(name);
  }
  return { ...extracted, entries: extracted.entries.map(entry => {
    const legacy = {name:entry.name,direction:entry.direction,time:entry.time,note:entry.note};
    return names.has(cleanAttendanceName(entry.name).name) ? {...legacy,opening:true} : legacy;
  }) };
}
