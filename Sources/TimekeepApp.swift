import SwiftUI

@main
struct TimekeepApp: App {
    @NSApplicationDelegateAdaptor private var delegate: AppDelegate

    var body: some Scene {
        // The app lives in the menu bar item that AppDelegate sets up. An app
        // needs a scene; this one is never shown.
        Settings { EmptyView() }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var menuBarItem: MenuBarItem?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Nothing starts while the app hosts the unit tests, so a test run
        // shows nothing and posts no check-ins.
        guard ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil else { return }
        menuBarItem = MenuBarItem(store: Store())
    }
}
