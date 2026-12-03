# Timekeep — project notes

A menu bar app for macOS 27 that keeps a tally of how a working day splits
into work and private time, by asking every hour. The menu bar item, its
menu and the popover are AppKit (`NSStatusItem`, `NSMenu`, `NSPopover`); what
the popover shows is SwiftUI. No Dock icon. Built from `project.yml` with
XcodeGen; the `.xcodeproj` is generated and not in git. Signed to run
locally (no Apple ID). Set up like `../menubar-timer`.

## Vocabulary

- **Work day**: the part of a day that's tallied. A day has none, on
  weekdays too, until **Start work now** is chosen: it starts the work day
  at that minute and stops it at 18:00, or at 23:59 when started later, so
  a work day never runs past midnight. Chosen before the work day, it keeps
  the stop. After the stop it's **Resume work**: the start stays and the
  stop moves to 18:00 or 23:59, so the time away is asked about. Changed
  with **Stop work now** (during it, from its second minute: also opens the
  check-in panel for the last stretch), and the **Work started at** and
  **Work ends at** submenus. Work started at offers the quarter hours from
  08:00 (or from that moment's whole hour when earlier) to the whole hour
  an hour or more after the moment Start work now was chosen: started at
  11:00, 08:00 … 12:00. Moving the start doesn't change the list. Work ends
  at offers the quarter hours two hours either side of the stop. A work
  day is kept for its date only. Time outside it never counts.
- **Check-in**: "1:37 of untracked time" (bold) over "10:40 – 12:07",
  asking how that time was spent. It comes on every whole hour after the
  start and at the stop (09:00 … 18:00 for 08:00–18:00), and when Stop
  work now is chosen, and can be asked for with **Check in** (up to the
  current moment). Each check-in comes once, also across restarts; one
  missed while the app wasn't running comes at launch, on the same day. A
  new day starts fresh: what's left unanswered on an earlier day is never
  asked about again. A stretch under a minute is never asked about: with
  nothing else to ask, no check-in comes, Stop work now opens no panel and
  Check in is greyed out.
- **Period**: what a check-in asks about: the first stretch of the work day
  of a minute or longer that no answer covers, up to the check-in (or the
  next answer, or now). An ignored check-in rolls on: the next one's period
  covers both. Moving the start earlier after answering opens a stretch
  before the first answer, which the next check-in asks about first. A
  period never leaves its work day and never runs past now.
- **Check-in notification**: the check-in as a notification, with the time
  it covers, and quick buttons All private / Half / All work. A quick button
  answers the stretch the notification showed, the parts of it still
  unanswered, even if the work day changed since. Clicking the notification
  opens the check-in panel. A new one replaces the old one. A check-in only
  counts as shown once macOS shows it, so none are lost before permission
  is granted or while notifications are off.
- **Check-in panel**: shown in the popover under the day totals: the slider,
  Later (Esc) and Save (Return). The work day isn't set here. The popover
  shows one panel at a time and closes when you click elsewhere or open the
  menu, so only one thing is ever open.
- **Slider**: the standard macOS slider over the whole period. Its filled
  part, left edge to knob, is work and the rest private, like the line in
  the day totals: dragging right gives work more. 13 tick marks it snaps to
  (steps of a twelfth, 5 minutes of an hour) and a grey fill instead of the
  accent colour. Above it "Work 0:40" on the left and "Private 0:20" on the
  right, in plain text and fixed-width digits so they don't shift while
  sliding.
- **Today panel**: shown in the same popover, opened with **Today’s stats**
  in the menu: today's work day, Work, Private, Total and Unanswered.
- **Tally**: today's Work, Private and Total, in the today panel, with
  **Unanswered** when part of the work day so far has no answer. An answer
  counts only for the part of its period inside the work day, so moving the
  start or stop later recounts it. Shown in whole minutes, work rounded and
  private the rest of the rounded total, so the parts add up.
- **Day totals**: the menu bar image. Today's work time on the left
  (heavier), private time on the right (lighter), and a line under both
  split in the same proportion: work solid, private faint. Only what's
  logged counts, not how far the work day is: with 2:30 work and 1:30
  private logged at 16:00 it shows `2:30   1:30` over a line 5/8 solid. On
  a day without a work day it's the **menu bar icon**: the app icon's
  slashed square, work solid and private faint.
- **Menu**: **Check in** (with a clock icon), then **Work started at
  09:15 ▸** (**Work starts at** before the start) and **Work ends at
  18:00 ▸** (**Work ended at** once the stop has passed), then **Stop work now** during the work day, **Start work
  now** before it or **Resume work** after it (not at 23:59, when there's
  nothing left to resume), then **Today’s stats** (the today panel), About,
  Quit. On a day without a work day the two submenus give way to Start
  work now. Only Check in has an icon (see the decision log, Menu). No
  numbers in the menu itself.

## Code

- `Tally.swift` has the pure functions, covered by `Tests/TallyTests.swift`:
  `tally` (clipping answers to a range), `startedWorkDay` and
  `stoppedWorkDay`, `startChoices` and `quarterHours`, `nextPeriod`,
  `uncovered`,
  `checkInTimes`, `unanswered`, `Split.shown` and the texts (`clock`,
  `periodText`, `untracked`).
- `Store` holds the answers and the work days, saved as JSON in
  `~/Library/Application Support/Timekeep/timekeep.json`. A file that can't
  be read is moved aside; if that fails too, nothing is saved over it.
- `CheckIns` runs the minute clock (on whole minutes, and on wake) and posts
  a check-in when one is due, from the running app rather than scheduled
  with macOS ahead of time. The latest check-in shown, as a notification or
  in the check-in panel, is kept in user defaults.
- `Notifier` posts the check-in notification and passes on its buttons.
- `MenuBarItem` is the AppKit menu bar item: its image (redrawn only when
  the totals change), the menu (built each time it opens) and the popover
  holding `CheckInView` or `TodayView`. `TimekeepApp`'s only scene is an
  empty Settings scene. Tried and dropped: SwiftUI `MenuBarExtra` with
  floating panels (see the decision log, Menu bar item).
- `WorkSlider` wraps `NSSlider`, for its tick marks and fill colour.
- `DayTotalsImage.swift` draws the day totals as one template image, and
  the menu bar icon.
- `design/icon.swift` draws the app icon (a rounded square split by a
  slash, dark grey work left and light grey private right) and renders it
  into `Assets.xcassets`.
- While the app hosts the unit tests it starts no menu bar item and no
  `CheckIns`, so a test run shows nothing.

## Deploy

Deploy means: commit, push, raise `MARKETING_VERSION` in `project.yml` when
that version is already released, run `scripts/release.sh`, then install
the Release build: quit the running app, replace
`/Applications/Timekeep.app` with `build/Build/Products/Release/Timekeep.app`
and start it (`open -g`, so it doesn't take focus).
