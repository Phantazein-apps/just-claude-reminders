import EventKit
import Foundation

struct HelperError: Error { let message: String }

let store = EKEventStore()

func fail(_ message: String) -> Never {
  FileHandle.standardError.write(message.data(using: .utf8)!)
  exit(1)
}

func emit(_ value: Any) {
  let data = try! JSONSerialization.data(withJSONObject: value, options: [.sortedKeys])
  FileHandle.standardOutput.write(data)
}

func ensureAccess() throws {
  let status = EKEventStore.authorizationStatus(for: .reminder)
  if #available(macOS 14.0, *) {
    if status == .fullAccess { return }
  } else if status == .authorized {
    return
  }
  if status == .denied || status == .restricted {
    throw HelperError(message: "Permission denied. Enable access in System Settings → Privacy & Security → Reminders.")
  }
  let sem = DispatchSemaphore(value: 0)
  var granted = false
  var reqError: Error?
  let done: (Bool, Error?) -> Void = { ok, err in
    granted = ok
    reqError = err
    sem.signal()
  }
  if #available(macOS 14.0, *) {
    store.requestFullAccessToReminders(completion: done)
  } else {
    store.requestAccess(to: .reminder, completion: done)
  }
  sem.wait()
  if !granted {
    throw HelperError(message: "Reminders access not granted. \(reqError?.localizedDescription ?? "Enable access in System Settings → Privacy & Security → Reminders.")")
  }
}

// MARK: - Dates

// Local offset (e.g. +01:00) rather than Z, so dates read naturally in the user's timezone.
let isoFull: ISO8601DateFormatter = {
  let f = ISO8601DateFormatter()
  f.formatOptions = [.withInternetDateTime]
  f.timeZone = TimeZone.current
  return f
}()

let isoFrac: ISO8601DateFormatter = {
  let f = ISO8601DateFormatter()
  f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
  return f
}()

func localFormatter(_ format: String) -> DateFormatter {
  let f = DateFormatter()
  f.locale = Locale(identifier: "en_US_POSIX")
  f.timeZone = TimeZone.current
  f.dateFormat = format
  return f
}

let localFormats = ["yyyy-MM-dd'T'HH:mm:ss", "yyyy-MM-dd'T'HH:mm", "yyyy-MM-dd HH:mm:ss", "yyyy-MM-dd HH:mm"].map(localFormatter)

func parseDate(_ s: String) throws -> Date {
  if let d = isoFull.date(from: s) ?? isoFrac.date(from: s) { return d }
  for f in localFormats { if let d = f.date(from: s) { return d } }
  throw HelperError(message: "Invalid date: \(s). Use ISO 8601, e.g. 2026-04-11 or 2026-04-11T09:00:00")
}

func isDateOnly(_ s: String) -> Bool {
  s.count == 10 && s.range(of: #"^\d{4}-\d{2}-\d{2}$"#, options: .regularExpression) != nil
}

func dueComponents(_ s: String) throws -> DateComponents {
  if isDateOnly(s) {
    let parts = s.split(separator: "-").map { Int($0)! }
    return DateComponents(year: parts[0], month: parts[1], day: parts[2])
  }
  let d = try parseDate(s)
  return Calendar.current.dateComponents([.year, .month, .day, .hour, .minute, .second, .timeZone], from: d)
}

func formatDue(_ c: DateComponents?) -> Any {
  guard let c = c, let y = c.year, let m = c.month, let d = c.day else { return NSNull() }
  if c.hour == nil {
    return String(format: "%04d-%02d-%02d", y, m, d)
  }
  var cal = Calendar(identifier: .gregorian)
  cal.timeZone = c.timeZone ?? TimeZone.current
  guard let date = cal.date(from: c) else { return NSNull() }
  return isoFull.string(from: date)
}

func formatDate(_ d: Date?) -> Any {
  guard let d = d else { return NSNull() }
  return isoFull.string(from: d)
}

// MARK: - Serialization

func hexColor(_ cg: CGColor?) -> Any {
  guard let cg = cg, let rgb = cg.converted(to: CGColorSpace(name: CGColorSpace.sRGB)!, intent: .defaultIntent, options: nil),
        let comps = rgb.components, comps.count >= 3 else { return NSNull() }
  return String(format: "#%02X%02X%02X", Int(round(comps[0] * 255)), Int(round(comps[1] * 255)), Int(round(comps[2] * 255)))
}

func serializeList(_ c: EKCalendar) -> [String: Any] {
  [
    "id": c.calendarIdentifier,
    "name": c.title,
    "color": hexColor(c.cgColor),
    "account": c.source.title,
    "writable": c.allowsContentModifications,
  ]
}

func remindMeDate(_ r: EKReminder) -> Date? {
  r.alarms?.compactMap { $0.absoluteDate }.sorted().first
}

func serializeReminder(_ r: EKReminder) -> [String: Any] {
  [
    "id": r.calendarItemIdentifier,
    "name": r.title ?? "",
    "body": r.notes ?? NSNull(),
    "completed": r.isCompleted,
    "completionDate": formatDate(r.completionDate),
    "dueDate": formatDue(r.dueDateComponents),
    "remindMeDate": formatDate(remindMeDate(r)),
    "priority": r.priority,
    "list": r.calendar?.title ?? NSNull(),
    "listId": r.calendar?.calendarIdentifier ?? NSNull(),
  ]
}

// MARK: - Lookup

func reminderLists() -> [EKCalendar] {
  store.calendars(for: .reminder)
}

func findList(name: String?, id: String?) throws -> EKCalendar? {
  if let id = id, !id.isEmpty {
    guard let c = store.calendar(withIdentifier: id), c.allowedEntityTypes.contains(.reminder) else {
      throw HelperError(message: "List not found: \(id)")
    }
    return c
  }
  guard let name = name, !name.isEmpty else { return nil }
  let lists = reminderLists()
  if let exact = lists.first(where: { $0.title == name }) { return exact }
  let folded = lists.filter { $0.title.compare(name, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame }
  if let c = folded.first { return c }
  throw HelperError(message: "List not found: \(name). Available lists: \(lists.map { $0.title }.joined(separator: ", "))")
}

func normalizeId(_ id: String) -> String {
  for prefix in ["x-apple-reminder://", "x-apple-reminderkit://REMCDReminder/"] where id.hasPrefix(prefix) {
    return String(id.dropFirst(prefix.count))
  }
  return id
}

func findReminder(_ id: String) throws -> EKReminder {
  guard let r = store.calendarItem(withIdentifier: normalizeId(id)) as? EKReminder else {
    throw HelperError(message: "Reminder not found: \(id)")
  }
  return r
}

func fetchReminders(in lists: [EKCalendar]?) -> [EKReminder] {
  let sem = DispatchSemaphore(value: 0)
  var out: [EKReminder] = []
  store.fetchReminders(matching: store.predicateForReminders(in: lists)) { rems in
    out = rems ?? []
    sem.signal()
  }
  sem.wait()
  return out
}

// MARK: - Commands

func str(_ a: [String: Any], _ k: String) -> String? { a[k] as? String }
func int(_ a: [String: Any], _ k: String) -> Int? { (a[k] as? NSNumber)?.intValue }
func bool(_ a: [String: Any], _ k: String) -> Bool? { (a[k] as? NSNumber)?.boolValue }

func applyFields(_ r: EKReminder, _ a: [String: Any]) throws {
  if let t = str(a, "title") { r.title = t }
  if a.keys.contains("notes") { r.notes = str(a, "notes") }
  if a.keys.contains("dueDate") {
    if let s = str(a, "dueDate"), !s.isEmpty { r.dueDateComponents = try dueComponents(s) } else { r.dueDateComponents = nil }
  }
  if a.keys.contains("remindMeDate") {
    r.alarms?.filter { $0.absoluteDate != nil }.forEach { r.removeAlarm($0) }
    if let s = str(a, "remindMeDate"), !s.isEmpty { r.addAlarm(EKAlarm(absoluteDate: try parseDate(s))) }
  }
  if let p = int(a, "priority") { r.priority = p }
}

func run(_ cmd: String, _ a: [String: Any]) throws -> Any {
  switch cmd {
  case "lists":
    return reminderLists().map(serializeList)

  case "get":
    let list = try findList(name: str(a, "listName"), id: str(a, "listId"))
    var rems = fetchReminders(in: list.map { [$0] })
    if let c = bool(a, "completed") { rems = rems.filter { $0.isCompleted == c } }
    if let q = str(a, "search")?.lowercased(), !q.isEmpty {
      rems = rems.filter { ($0.title ?? "").lowercased().contains(q) || ($0.notes ?? "").lowercased().contains(q) }
    }
    rems.sort { ($0.creationDate ?? .distantPast) < ($1.creationDate ?? .distantPast) }
    let limit = int(a, "limit") ?? 50
    let offset = int(a, "offset") ?? 0
    let start = min(offset, rems.count)
    let end = min(start + limit, rems.count)
    return [
      "items": rems[start..<end].map(serializeReminder),
      "total_available": rems.count,
      "offset": offset,
      "limit": limit,
      "has_more": end < rems.count,
    ] as [String: Any]

  case "get-one":
    return serializeReminder(try findReminder(str(a, "id") ?? ""))

  case "create":
    let r = EKReminder(eventStore: store)
    guard let cal = try findList(name: str(a, "listName"), id: str(a, "listId")) ?? store.defaultCalendarForNewReminders() else {
      throw HelperError(message: "No default reminders list. Pass listName.")
    }
    r.calendar = cal
    try applyFields(r, a)
    try store.save(r, commit: true)
    return serializeReminder(r)

  case "update":
    let r = try findReminder(str(a, "id") ?? "")
    try applyFields(r, a)
    if let cal = try findList(name: str(a, "listName"), id: str(a, "listId")) { r.calendar = cal }
    try store.save(r, commit: true)
    return ["success": true, "id": r.calendarItemIdentifier, "name": r.title ?? ""]

  case "complete":
    let r = try findReminder(str(a, "id") ?? "")
    r.isCompleted = bool(a, "completed") ?? true
    try store.save(r, commit: true)
    return ["success": true, "id": r.calendarItemIdentifier, "name": r.title ?? ""]

  case "delete":
    let r = try findReminder(str(a, "id") ?? "")
    let out: [String: Any] = ["success": true, "id": r.calendarItemIdentifier, "name": r.title ?? ""]
    try store.remove(r, commit: true)
    return out

  default:
    throw HelperError(message: "Unknown command: \(cmd)")
  }
}

let args = CommandLine.arguments
guard args.count >= 2 else { fail("usage: reminders-helper <command> [json]") }
var input: [String: Any] = [:]
if args.count >= 3, let data = args[2].data(using: .utf8), !data.isEmpty {
  guard let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { fail("Invalid JSON arguments") }
  input = obj
}

do {
  try ensureAccess()
  emit(try run(args[1], input))
} catch let e as HelperError {
  fail(e.message)
} catch {
  fail(error.localizedDescription)
}
