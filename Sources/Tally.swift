import Foundation

/// The part of a day that's tallied, from `start` to `stop`. `started` is
/// the moment Start work now was chosen, which sets the choices in the Work
/// started at submenu.
struct WorkDay: Codable, Equatable {
    var start: Date
    var stop: Date
    var started: Date? = nil
}

/// An answer to a check-in: the period from `from` to `to`, and the part of
/// it spent on work, from 0 (all private) to 1 (all work).
struct Answer: Codable, Equatable {
    var from: Date
    var to: Date
    var work: Double
}

/// Work and private time, in seconds.
struct Split: Equatable {
    var work: TimeInterval = 0
    var `private`: TimeInterval = 0
    var total: TimeInterval { work + `private` }
    /// The part of the total that's work, or nil when nothing is logged.
    var workShare: Double? { total > 0 ? work / total : nil }
    /// The split as shown: work rounded to the minute, private the rest of
    /// the rounded total, so the shown parts add up to the shown total.
    var shown: Split {
        let total = minutes(self.total)
        let work = minutes(self.work)
        return Split(work: Double(work * 60), private: Double((total - work) * 60))
    }
}

/// The work and private time of the answers between `start` and `end`. An
/// answer counts only for the part of its period inside that range, split by
/// its work fraction.
func tally(_ answers: [Answer], from start: Date, to end: Date) -> Split {
    var split = Split()
    for answer in answers {
        let overlap = min(answer.to, end).timeIntervalSince(max(answer.from, start))
        guard overlap > 0 else { continue }
        split.work += overlap * answer.work
        split.private += overlap * (1 - answer.work)
    }
    return split
}

/// Today's work day after Start work now at `now`, or nil when there's
/// nothing to start: during the work day, or at 23:59. Without a work day
/// it starts at that minute and stops at 18:00, or at 23:59 when started
/// later, so it never runs past midnight. Before the work day it starts at
/// that minute and keeps the stop. After the stop it resumes: the start
/// stays and the stop moves to 18:00 or 23:59, so the time away becomes
/// part of the work day and is asked about.
func startedWorkDay(at now: Date, today: WorkDay?, calendar: Calendar) -> WorkDay? {
    let minute = calendar.dateInterval(of: .minute, for: now)!.start
    let stops = [
        calendar.date(bySettingHour: 18, minute: 0, second: 0, of: now),
        calendar.date(bySettingHour: 23, minute: 59, second: 0, of: now),
    ].compactMap { $0 }
    if let today, today.start <= minute {
        guard today.stop <= minute, let stop = stops.first(where: { $0 > minute }) else { return nil }
        var resumed = today
        resumed.stop = stop
        return resumed
    }
    guard let stop = ([today?.stop].compactMap { $0 } + stops).first(where: { $0 > minute }) else { return nil }
    return WorkDay(start: minute, stop: stop, started: now)
}

/// `day` after Stop work now at `now`: stopped at that minute. Nil when it
/// wouldn't change anything useful: outside the work day, or in its first
/// minute.
func stoppedWorkDay(_ day: WorkDay, at now: Date, calendar: Calendar) -> WorkDay? {
    let stop = calendar.dateInterval(of: .minute, for: now)!.start
    guard stop > day.start, now < day.stop else { return nil }
    var stopped = day
    stopped.stop = stop
    return stopped
}

/// The quarter hours from two hours before `time` to two hours after, on
/// `time`'s date: the choices in the Work ends at submenu.
func quarterHours(around time: Date, calendar: Calendar) -> [Date] {
    let parts = calendar.dateComponents([.hour, .minute], from: time)
    let quarter = parts.hour! * 60 + parts.minute! / 15 * 15
    return quarterHoursBetween(quarter - 2 * 60, through: quarter + 2 * 60, on: time, calendar: calendar)
}

/// The choices in the Work started at submenu for a work day started at
/// `started`, the moment Start work now was chosen: the quarter hours from
/// 08:00, or from that moment's whole hour when that's earlier, to the whole
/// hour an hour or more after it. Started at 11:00 that's 08:00 … 12:00, at
/// 07:30 it's 07:00 … 09:00. Moving the start doesn't change them.
func startChoices(startedAt started: Date, calendar: Calendar) -> [Date] {
    let parts = calendar.dateComponents([.hour, .minute], from: started)
    let hour = parts.hour!
    let last = (parts.minute! > 0 ? hour + 2 : hour + 1) * 60
    return quarterHoursBetween(min(8, hour) * 60, through: last, on: started, calendar: calendar)
}

/// The quarter hours between two clock times, in minutes since midnight, on
/// `date`'s date. Counted in clock time, so a daylight saving change doesn't
/// shift them, and kept to that date.
private func quarterHoursBetween(_ first: Int, through last: Int, on date: Date, calendar: Calendar) -> [Date] {
    stride(from: first, through: last, by: 15)
        .filter { (0..<24 * 60).contains($0) }
        .compactMap { calendar.date(bySettingHour: $0 / 60, minute: $0 % 60, second: 0, of: date) }
}

/// The stretch of the work day a check-in ending at `end` asks about: from
/// the first moment no answer covers to `end`, the stop or the next answer,
/// whichever comes first. Nil when there's nothing to ask. A start moved
/// earlier after answering opens a stretch before the first answer, which
/// is asked about first.
func nextPeriod(_ answers: [Answer], in day: WorkDay, until end: Date) -> (from: Date, to: Date)? {
    var from = day.start
    var to = min(end, day.stop)
    for answer in answers.sorted(by: { $0.from < $1.from }) where answer.to > from && answer.from < day.stop {
        if answer.from > from {
            to = min(to, answer.from)
            break
        }
        from = answer.to
    }
    return to > from ? (from, to) : nil
}

/// The parts of `from`–`to` that no answer covers, in order.
func uncovered(_ answers: [Answer], from: Date, to: Date) -> [(from: Date, to: Date)] {
    var parts: [(from: Date, to: Date)] = []
    var cursor = from
    for answer in answers.sorted(by: { $0.from < $1.from }) where answer.to > cursor && answer.from < to {
        if answer.from > cursor {
            parts.append((cursor, answer.from))
        }
        cursor = answer.to
    }
    if to > cursor {
        parts.append((cursor, to))
    }
    return parts
}

/// The moments a check-in comes: every whole hour after the start, and the
/// stop. 09:00 … 18:00 for a work day of 08:00–18:00.
func checkInTimes(in day: WorkDay, calendar: Calendar) -> [Date] {
    var times: [Date] = []
    var hour = calendar.date(byAdding: .hour, value: 1, to: calendar.dateInterval(of: .hour, for: day.start)!.start)!
    while hour < day.stop {
        times.append(hour)
        hour = calendar.date(byAdding: .hour, value: 1, to: hour)!
    }
    times.append(day.stop)
    return times
}

/// The time of the work day up to `now` that no answer covers.
func unanswered(_ answers: [Answer], in day: WorkDay, at now: Date) -> TimeInterval {
    let end = min(now, day.stop)
    guard end > day.start else { return 0 }
    return end.timeIntervalSince(day.start) - tally(answers, from: day.start, to: end).total
}

/// Whole minutes, rounded.
private func minutes(_ seconds: TimeInterval) -> Int {
    Int((seconds / 60).rounded())
}

/// "2:10": hours and minutes, for the tally.
func formatHours(_ seconds: TimeInterval) -> String {
    let total = minutes(seconds)
    return "\(total / 60):" + String(format: "%02d", total % 60)
}

/// "40 min", "2 h", "1 h 20 min": a duration in words.
func formatDuration(_ seconds: TimeInterval) -> String {
    let total = minutes(seconds)
    switch (total / 60, total % 60) {
    case (0, let minutes): return "\(minutes) min"
    case (let hours, 0): return "\(hours) h"
    case (let hours, let minutes): return "\(hours) h \(minutes) min"
    }
}

/// "09:15": a time of day, in the Mac's time format.
func clock(_ date: Date) -> String {
    date.formatted(date: .omitted, time: .shortened)
}

/// "10:40 – 12:07": a check-in's period.
func periodText(from: Date, to: Date) -> String {
    "\(clock(from)) – \(clock(to))"
}

/// The check-in's heading for a period of this length: "1:17 of untracked
/// time".
func untracked(_ seconds: TimeInterval) -> String {
    "\(formatHours(seconds)) of untracked time"
}
