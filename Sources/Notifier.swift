import UserNotifications

/// Posts the check-in notification and passes on its quick buttons and clicks.
@MainActor
final class Notifier: NSObject, UNUserNotificationCenterDelegate {
    /// A quick button was pressed: the stretch the notification showed, from
    /// the first date to the second, answered with the work fraction.
    var onAnswer: (Date, Date, Double) -> Void = { _, _, _ in }
    /// The notification itself was clicked: open the check-in panel for the
    /// check-in ending at the date.
    var onOpen: (Date) -> Void = { _ in }

    private let center = UNUserNotificationCenter.current()
    nonisolated private static let checkIn = "checkIn"
    nonisolated private static let from = "from"
    nonisolated private static let end = "end"
    nonisolated private static let quickButtons: [(id: String, title: String, work: Double)] = [
        ("allPrivate", "All private", 0),
        ("half", "Half", 0.5),
        ("allWork", "All work", 1),
    ]

    override init() {
        super.init()
        center.delegate = self
        let actions = Self.quickButtons.map { UNNotificationAction(identifier: $0.id, title: $0.title) }
        center.setNotificationCategories([
            UNNotificationCategory(identifier: Self.checkIn, actions: actions, intentIdentifiers: []),
        ])
    }

    /// Asks for permission to notify, then calls `answered` on the main
    /// actor, whatever the answer.
    func requestPermission(then answered: @escaping @Sendable @MainActor () -> Void) {
        center.requestAuthorization(options: [.alert, .sound]) { _, _ in
            Task { @MainActor in answered() }
        }
    }

    /// Shows a check-in for the stretch from `from` to `end` now, in place of
    /// the one before: an ignored check-in rolls on into this one. Calls
    /// `shown` with whether it was shown: false when notifications aren't
    /// allowed (yet).
    func post(title: String, detail: String, from: Date, end: Date, then shown: @escaping @Sendable @MainActor (Bool) -> Void) {
        center.getNotificationSettings { settings in
            let allowed = settings.authorizationStatus == .authorized
            Task { @MainActor in
                if allowed {
                    self.show(title: title, detail: detail, from: from, end: end)
                }
                shown(allowed)
            }
        }
    }

    private func show(title: String, detail: String, from: Date, end: Date) {
        clear()
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = detail
        content.sound = .default
        content.categoryIdentifier = Self.checkIn
        content.userInfo = [
            Self.from: from.timeIntervalSinceReferenceDate,
            Self.end: end.timeIntervalSinceReferenceDate,
        ]
        // A new identifier each time: macOS silently updates a notification
        // still in Notification Center that has the same one, without a
        // banner or sound.
        center.add(UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil))
    }

    func clear() {
        center.removeAllDeliveredNotifications()
    }

    // macOS hides notifications from the frontmost app, which this app is
    // while the check-in panel is open.
    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            didReceive response: UNNotificationResponse) async {
        let info = response.notification.request.content.userInfo
        guard let fromSeconds = info[Self.from] as? Double, let endSeconds = info[Self.end] as? Double else { return }
        let from = Date(timeIntervalSinceReferenceDate: fromSeconds)
        let end = Date(timeIntervalSinceReferenceDate: endSeconds)
        if response.actionIdentifier == UNNotificationDefaultActionIdentifier {
            await open(end)
        } else if let button = Self.quickButtons.first(where: { $0.id == response.actionIdentifier }) {
            await answer(from, end, button.work)
        }
    }

    private func open(_ end: Date) {
        onOpen(end)
    }

    private func answer(_ from: Date, _ end: Date, _ work: Double) {
        onAnswer(from, end, work)
    }
}
