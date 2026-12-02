import AppKit
import SwiftUI

/// The menu bar item: the day totals as its image, the menu, and the popover
/// under it that shows the check-in panel or the today panel. One thing is
/// open at a time: the popover closes when you click elsewhere, and when the
/// menu opens.
@MainActor
final class MenuBarItem: NSObject, NSMenuDelegate {
    private let store: Store
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let menu = NSMenu()
    private let popover = NSPopover()
    private var checkIns: CheckIns?
    /// The totals the image shows; nil for the clock.
    private var drawn: Split?

    init(store: Store) {
        self.store = store
        super.init()
        menu.delegate = self
        menu.autoenablesItems = false
        item.menu = menu
        popover.behavior = .transient
        checkIns = CheckIns(store: store) { [weak self] end in
            self?.showCheckIn(until: end)
        }
        updateImage()
    }

    /// Sets the day totals, or a clock on a day without a work day, and sets
    /// them again whenever what they show changes.
    private func updateImage() {
        withObservationTracking {
            // Read every minute through `today`, but drawn only when the
            // totals change.
            let split = store.today == nil ? nil : store.split.shown
            guard split != drawn || item.button?.image == nil else { return }
            drawn = split
            if let split {
                item.button?.image = dayTotalsImage(split)
                item.button?.setAccessibilityLabel("\(formatHours(split.work)) work, \(formatHours(split.private)) private today")
            } else {
                item.button?.image = NSImage(systemSymbolName: "clock", accessibilityDescription: nil)
                item.button?.setAccessibilityLabel("Timekeep, no work day today")
            }
        } onChange: { [weak self] in
            Task { @MainActor in self?.updateImage() }
        }
    }

    // MARK: Menu

    func menuWillOpen(_ menu: NSMenu) {
        popover.performClose(nil)
    }

    /// Builds the menu each time it opens, so it shows the work day as it is.
    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        store.now = .now
        let checkIn = entry("Check in", #selector(checkInNow))
        checkIn.isEnabled = store.period(until: store.now) != nil
        checkIn.image = NSImage(systemSymbolName: "clock", accessibilityDescription: nil)
        // macOS 27 hides menu item images unless asked to show them.
        checkIn.preferredImageVisibility = .visible
        menu.addItem(checkIn)
        menu.addItem(.separator())
        if let today = store.today {
            let starts = startChoices(startedAt: today.started ?? today.start, calendar: store.calendar).filter { $0 < today.stop }
            menu.addItem(times("\(store.now < today.start ? "Work starts at" : "Work started at") \(clock(today.start))", starts, current: today.start, #selector(setStart(_:))))
            let stops = quarterHours(around: today.stop, calendar: store.calendar).filter { $0 > today.start }
            menu.addItem(times("\(store.now >= today.stop ? "Work ended at" : "Work ends at") \(clock(today.stop))", stops, current: today.stop, #selector(setStop(_:))))
            if store.isWorking {
                menu.addItem(entry("Stop work now", #selector(stopWorkNow)))
            } else if startedWorkDay(at: store.now, today: today, calendar: store.calendar) != nil {
                let title = store.now >= today.stop ? "Resume work" : "Start work now"
                menu.addItem(entry(title, #selector(startWorkNow)))
            }
        } else {
            menu.addItem(entry("Start work now", #selector(startWorkNow)))
        }
        menu.addItem(.separator())
        menu.addItem(entry("Today’s stats", #selector(showToday)))
        menu.addItem(.separator())
        menu.addItem(entry("About Timekeep", #selector(about)))
        menu.addItem(entry("Quit", #selector(quit), key: "q"))
    }

    private func entry(_ title: String, _ action: Selector, key: String = "") -> NSMenuItem {
        let entry = NSMenuItem(title: title, action: action, keyEquivalent: key)
        entry.target = self
        return entry
    }

    /// A submenu of times to choose from, with a checkmark on the current one.
    private func times(_ title: String, _ times: [Date], current: Date, _ action: Selector) -> NSMenuItem {
        let submenu = NSMenu()
        for time in times {
            let choice = entry(clock(time), action)
            choice.representedObject = time
            choice.state = time == current ? .on : .off
            submenu.addItem(choice)
        }
        let parent = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        parent.submenu = submenu
        return parent
    }

    @objc private func checkInNow() {
        store.now = .now
        showCheckIn(until: store.now)
    }

    @objc private func setStart(_ sender: NSMenuItem) {
        guard let time = sender.representedObject as? Date, let today = store.today else { return }
        store.setStart(time, of: today)
    }

    @objc private func setStop(_ sender: NSMenuItem) {
        guard let time = sender.representedObject as? Date, let today = store.today else { return }
        store.setStop(time, of: today)
    }

    @objc private func stopWorkNow() {
        guard store.stopWorkNow(), let stop = store.today?.stop else { return }
        showCheckIn(until: stop)
    }

    @objc private func startWorkNow() {
        store.startWorkNow()
    }

    @objc private func showToday() {
        show(TodayView(store: store) { [weak self] in
            self?.popover.performClose(nil)
        })
    }

    @objc private func about() {
        NSApp.activate()
        NSApp.orderFrontStandardAboutPanel(nil)
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }

    // MARK: Popover

    /// Opens the check-in panel for the check-in ending at `end`, when it
    /// has something to ask.
    private func showCheckIn(until end: Date) {
        guard store.period(until: end) != nil else { return }
        checkIns?.showing(until: end)
        show(CheckInView(store: store, end: end) { [weak self] saved in
            self?.popover.performClose(nil)
            if saved {
                self?.checkIns?.answered()
            }
        })
    }

    /// Shows `view` in the popover under the menu bar item, in place of what
    /// it showed before.
    private func show(_ view: some View) {
        guard let button = item.button else { return }
        let controller = NSHostingController(rootView: view)
        controller.sizingOptions = .preferredContentSize
        popover.contentViewController = controller
        NSApp.activate()
        if !popover.isShown {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        }
        popover.contentViewController?.view.window?.makeKey()
    }
}
