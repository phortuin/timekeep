import AppKit

/// Runs the minute clock: moves the store's time on and brings a check-in
/// when one is due.
@MainActor
final class CheckIns {
    private let store: Store
    private let notifier = Notifier()
    /// The latest check-in time shown, as a notification or in the check-in
    /// panel, so each check-in comes once. Kept across launches, so a restart
    /// doesn't repeat it; one missed while the app wasn't running still comes
    /// at launch, on the same day.
    private var shown: Date? {
        get { UserDefaults.standard.object(forKey: "shownCheckIn") as? Date }
        set { UserDefaults.standard.set(newValue, forKey: "shownCheckIn") }
    }
    private var timer: Timer?

    /// `open` opens the check-in panel for the check-in ending at the date:
    /// what clicking the notification does.
    init(store: Store, open: @escaping (Date) -> Void) {
        self.store = store
        notifier.onAnswer = { [weak self] from, end, work in
            self?.store.answer(from: from, to: end, work: work)
            self?.notifier.clear()
        }
        notifier.onOpen = open
        notifier.requestPermission { [weak self] in
            self?.tick()
        }
        // On every whole minute, so a check-in comes at :00 and not up to a
        // minute later.
        let next = store.calendar.dateInterval(of: .minute, for: .now)!.end
        let timer = Timer(fire: next, interval: 60, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
        NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        tick()
    }

    /// Notes that the check-in panel shows the check-in ending at `end`, so
    /// the minute clock doesn't post it as well.
    func showing(until end: Date) {
        shown = max(shown ?? .distantPast, end)
    }

    /// Takes the check-in notification away once the check-in is answered.
    func answered() {
        notifier.clear()
    }

    private func tick() {
        store.now = .now
        // A stretch under a minute isn't worth asking about: what's left of a
        // check-in answered just before the hour.
        guard let day = store.today,
              let due = checkInTimes(in: day, calendar: store.calendar).last(where: { $0 <= store.now }),
              due > shown ?? .distantPast,
              let period = store.period(until: due),
              period.to.timeIntervalSince(period.from) >= 60
        else { return }
        notifier.post(title: untracked(period.to.timeIntervalSince(period.from)), detail: periodText(from: period.from, to: period.to), from: period.from, end: period.to) { [weak self] shown in
            if shown {
                self?.showing(until: due)
            }
        }
    }
}
