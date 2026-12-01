import Foundation
import Observation

/// The answers and the changed work days, saved as JSON in Application
/// Support, and today's tally from them.
@Observable
@MainActor
final class Store {
    private(set) var answers: [Answer] = []
    /// Work days that were started, stopped or edited, by date ("2026-12-01").
    /// Other days have the default work day.
    private(set) var workDays: [String: WorkDay] = [:]
    /// Moved on every minute, so everything that depends on the time updates.
    var now = Date.now
    let calendar = Calendar.autoupdatingCurrent

    private struct Saved: Codable {
        var answers: [Answer]
        var workDays: [String: WorkDay]
    }

    /// False when the saved file couldn't be read or moved aside: then it's
    /// never overwritten, and new answers aren't saved.
    private var mayOverwrite = true

    private let file = URL.applicationSupportDirectory
        .appending(path: "Timekeep", directoryHint: .isDirectory)
        .appending(path: "timekeep.json")

    init() {
        guard FileManager.default.fileExists(atPath: file.path) else { return }
        do {
            let saved = try Self.decoder.decode(Saved.self, from: Data(contentsOf: file))
            answers = saved.answers
            workDays = saved.workDays
        } catch {
            // Starting empty would overwrite the file on the next save, so
            // the unreadable one is kept next to it.
            let aside = file.deletingPathExtension().appendingPathExtension("unreadable-\(Int(Date.now.timeIntervalSince1970)).json")
            do {
                try FileManager.default.moveItem(at: file, to: aside)
            } catch {
                mayOverwrite = false
                NSLog("Timekeep can't read or move \(file.path), and won't save over it: \(error)")
            }
        }
    }

    var today: WorkDay? { workDay(on: now) }

    func workDay(on date: Date) -> WorkDay? {
        workDays[key(date)] ?? defaultWorkDay(on: date, calendar: calendar)
    }

    var split: Split {
        guard let today else { return Split() }
        return tally(answers, from: today.start, to: today.stop)
    }

    var unansweredTime: TimeInterval {
        guard let today else { return 0 }
        return unanswered(answers, in: today, at: now)
    }

    var isWorking: Bool {
        guard let today else { return false }
        return today.start <= now && now < today.stop
    }

    /// The period a check-in ending at `end` asks about, or nil when there's
    /// nothing to ask: outside the work day, or already answered. It never
    /// runs past now.
    func period(until end: Date) -> (from: Date, to: Date)? {
        guard let day = workDay(on: end) else { return nil }
        return nextPeriod(answers, in: day, until: min(end, now))
    }

    func answer(until end: Date, work: Double) {
        guard let period = period(until: end) else { return }
        answers.append(Answer(from: period.from, to: period.to, work: work))
        save()
    }

    /// Answers the stretch a check-in notification showed, from `from` to
    /// `to`: the parts of it still unanswered, inside its work day and not
    /// past now.
    func answer(from: Date, to: Date, work: Double) {
        guard let day = workDay(on: to) else { return }
        let parts = uncovered(answers, from: max(from, day.start), to: min(to, day.stop, now))
        guard !parts.isEmpty else { return }
        answers += parts.map { Answer(from: $0.from, to: $0.to, work: work) }
        save()
    }

    /// Starts today's work day now, also on a weekend: see `startedWorkDay`.
    func startWorkNow() {
        change(startedWorkDay(at: now, stop: today?.stop, calendar: calendar))
    }

    /// Stops today's work day now; false when there was nothing to stop.
    func stopWorkNow() -> Bool {
        guard let today, let stopped = stoppedWorkDay(today, at: now, calendar: calendar) else { return false }
        change(stopped)
        return true
    }

    /// Moves the start of `day` to `time`, a time on the same date before
    /// the stop.
    func setStart(_ time: Date, of day: WorkDay) {
        guard calendar.isDate(time, inSameDayAs: day.start), time < day.stop else { return }
        change(WorkDay(start: time, stop: day.stop))
    }

    /// Moves the stop of `day` to `time`, a time on the same date after the
    /// start.
    func setStop(_ time: Date, of day: WorkDay) {
        guard calendar.isDate(time, inSameDayAs: day.start), time > day.start else { return }
        change(WorkDay(start: day.start, stop: time))
    }

    private func change(_ day: WorkDay) {
        workDays[key(day.start)] = day
        save()
    }

    private func key(_ date: Date) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year!, parts.month!, parts.day!)
    }

    private func save() {
        guard mayOverwrite else { return }
        do {
            try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try Self.encoder.encode(Saved(answers: answers, workDays: workDays)).write(to: file, options: .atomic)
        } catch {
            NSLog("Timekeep could not save: \(error)")
        }
    }

    private static let encoder = {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }()

    private static let decoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }()
}
