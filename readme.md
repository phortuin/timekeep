# Timekeep

> How much of your working day goes to work, and how much to private things?

A small macOS menu bar app that asks you every hour how you spent it, and keeps a tally of work and private time for the day.

Working on a computer makes the line between work and private blurry: the same browser, the same chat, the same AI assistant serves both. Measuring it automatically doesn't work well, so Timekeep simply asks.

> [!NOTE]
> **Built with AI.** This app was built with [Claude Code](https://github.com/anthropics/claude-code), Anthropic's AI coding agent. The code, tests, app icon and this readme were written by AI; a human decided what to build, made the design choices and tested it. See [docs/decisions.md](docs/decisions.md) for how it came about, including what was tried and dropped.

## How it works

- **Check-ins.** Every hour of the work day a notification asks about the time since your last answer: "1:00 of untracked time, 10:00 – 11:00". Answer straight from the notification (All private, Half, All work), or click it and slide from work to private in steps of 5 minutes of an hour.
- **Ignored check-ins roll on.** Skip one and the next covers both hours. Nothing to catch up on.
- **The work day.** Only the work day counts, and it begins when you choose Start work now; it ends at 18:00. Move today's start back (to 08:00 at the earliest, unless you started earlier) or its end from the menu, or end the day with Stop work now, which asks about the last stretch right away.
- **The menu bar** shows today's work time on the left, private time on the right, and a line under them split in the same proportion. It shows only what you've logged.
- **Today's stats** in the menu shows today's work, private and total time, and how much is still unanswered.
- **Every day starts fresh.** It's for insight into your day, not for keeping a record: what's left unanswered stays unanswered.

Your answers are stored locally, in `~/Library/Application Support/Timekeep/timekeep.json`. Nothing leaves your Mac.

## Download

Get `Timekeep.app.zip` from the [latest release](https://github.com/phortuin/timekeep/releases/latest), unzip it and move the app to Applications. It needs macOS 27.

The app isn't notarized by Apple, so macOS blocks it the first time you open it. Go to System Settings → Privacy & Security, scroll down to the message about Timekeep and choose Open Anyway. After that it opens normally. Allow notifications when it asks, or the check-ins can't reach you.

## Build

A macOS 27 app: AppKit for the menu bar item, SwiftUI for what's inside its popover. The Xcode project is generated with [XcodeGen](https://github.com/yonaskolb/XcodeGen):

```bash
$ brew install xcodegen
$ xcodegen
$ xcodebuild -scheme Timekeep -configuration Release -derivedDataPath build
$ cp -R build/Build/Products/Release/Timekeep.app /Applications/
```

Run the tests with `xcodebuild test -scheme Timekeep -destination 'platform=macOS'`. The app icon is drawn in code: `swift design/icon.swift` renders it into the asset catalog.

To publish a release, raise `MARKETING_VERSION` in `project.yml`, commit and push, then run `scripts/release.sh`. It builds the app and creates the GitHub release with the zip, which needs the [GitHub CLI](https://cli.github.com).

## License

[MIT](license)
