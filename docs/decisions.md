# Decisions

## Tally

2026-12-01. The tally is clock time inside the work day, split by the
answers, not time measured at the Mac: lunch, walking the dog and phone calls
while the Mac sleeps count too. Counting only active time at the Mac was
proposed first and dropped for that reason. It stayed as information in the
check-in ("48 min on your Mac") until that was dropped too: the minutes were
kept in memory only, so after a restart the check-in showed only the time
since, and it wasn't needed. The work day (08:00–18:00, adjustable per day)
limits what counts, so starting at 08:30 and answering the 09:00 check-in as
all work tallies 30 minutes.

2026-12-01. Work and Private were rounded to minutes separately and didn't
add up to the Total (0:31 + 0:31 under 1:01). Now work is rounded and
private is the rest of the rounded total.

## Work day

2026-12-01. Weekends have no work day unless one is started.

The start and stop moved out of the check-in panel, so a check-in is only
about the split: first into a panel of their own, then into submenus in the
menu. A native menu can't hold time fields, and a window in place of the
menu would lose the native menu. The submenus centre on the current
setting, not on now: the work day nearly always starts between 08:30 and
10:00 and ends between 12:30 and 18:00, and an early start uses Start work
now.

Start work now after 18:00 first ran the work day to midnight. At 00:00 the
app already counts the next date, so the stop check-in never came, the last
hour couldn't be answered, and the Work ends at submenu offered only times
after midnight that did nothing. It now stops at 23:59. Stop work now in the
work day's first minute made a work day of zero length; it now does nothing
then.

2026-12-02. Weekdays had a work day of 08:00–18:00 by themselves, so the
app counted and asked from 08:00 whether or not work had started. Now no
day has a work day until Start work now is chosen. The Work started at
submenu centred on the start, which put 06:00 at the top of the list for
a start nobody had chosen; it now runs from 08:00 (earlier for an earlier
start) to an hour after Start work now was chosen, fixed at that moment
so the list doesn't change once a time is picked or as the day goes on.
Start work now also shows after the stop, and resumes the work day there
(the start stays, the stop moves on), since it's the only way into a day;
a second work day per date wasn't considered.

## Period

2026-12-01. A period started at the end of the latest answer. Moving the
start earlier after answering left a stretch no check-in could ask about,
Unanswered for the rest of the day. A period now starts at the first moment
no answer covers. It's also capped at now: a Stop work now across midnight
could open a check-in for the whole next day.

## Check-in notification

2026-12-01. macOS notifications can't hold a slider, so the notification has
quick buttons (All private / Half / All work) and opens the check-in panel
when clicked. A panel popping up by itself every hour was considered and
not chosen. Ignored check-ins roll on into the next one instead of queueing
per hour. The notification is posted by the running app rather than
scheduled ahead.

2026-12-01. Which check-in was shown lived in memory only: every restart
played the last unanswered one again, and the check-in panel opened by Stop
work now was followed a minute later by a notification for the same
check-in. The latest check-in shown, as a notification or in the panel, is
now kept in user defaults. On a first launch the check-in that was due was
posted before permission was granted and lost; posting now waits for
macOS's answer.

2026-12-01. A quick button worked out the period again when pressed, so it
could answer a different stretch than the notification showed (after the
start was moved earlier). It now answers the shown stretch, the parts still
unanswered; opening the panel instead when the stretch had changed was
considered and not wanted. A check-in counted as shown even when
notifications weren't allowed; it now counts once macOS shows it. A manual
Check in ended up to a minute before the moment it was chosen, which left a
one-minute check-in at the hour; it now runs to the current moment, and
stretches under a minute aren't asked about. A check-in missed on an
earlier day is not asked about: the app is for insight into a day, not for
keeping a record to complete later.

## Slider

2026-12-01. The standard slider with its blue filled part made private look
like one side and work the other, a good and a bad side, so it was replaced
by a split bar (custom SwiftUI: two sides and a line with a round handle),
first in #f08 and #80f, then hatched black and white, then with a light
fill. It looked murky and its outline pixely. Replaced again by the standard
macOS slider. Two equal grey sides aren't possible with it: it always draws
the part left of the knob darker (checked with clear and grey fill colours
and with tick marks), so it has a grey fill and tick marks. Work is the
filled part on the left.

## Today panel

2026-12-01. The tally moved out of the menu into its own panel (Today’s
stats), so the menu holds only actions.

## Day totals

2026-12-01. The menu bar shows today's work and private time, left and
right, over a line split in the same proportion. It shows only what's
logged, not where the work day stands.

Tried on the way, each dropped:
- Day dots, one per hour (filled for mostly work, outlined for mostly
  private, faint for unanswered, 6 points): hard to read.
- One bar for the work day with work, private and a line at now (five
  designs compared in Claude Design, the outlined bar with hatched private
  built): too much like MenubarTimer's progress bar right next to it, so it
  was hard to tell which was which. Kept from it: draw any hatching per
  device pixel, as a fractional stripe period smears into uneven grey on a
  1x display.
- Day dots again, 8 points, full, half and empty: still didn't work.
- Five more designs (a day clock, two lines, hour columns, numbers
  underlined, tally marks): the numbers underlined was picked, without the
  part showing how far the day is.

## Menu

2026-12-01. Only Check in has an icon. Icons on every item, as in Apple's
own macOS 26 menus, were offered for aligned titles and rejected: icons on
every item make a menu harder to read. macOS 27 hides menu item images
unless the item asks for them (`preferredImageVisibility = .visible`).

## Menu bar item

2026-12-01. The menu bar item, its menu and a popover for the check-in and
today panels are AppKit (`NSStatusItem`, `NSMenu`, `NSPopover`, transient).

Before: SwiftUI `MenuBarExtra`, which can't open anything from code, so the
panels were floating `NSPanel`s. Each behaviour around them needed a
workaround: finding the item's position through the undocumented
`NSStatusBarWindow` class, closing a panel when it lost focus, closing it
when the menu opened. Then About Timekeep stopped appearing after a panel
had been open and was closed by opening the menu (reproduced: About works
after launch; open the check-in panel, click the menu bar item, choose
About: nothing). An own about panel was tried on a guess and dropped: About
belongs in the middle of the screen. The rework removes the panels and
their closing code; a transient popover closes by itself.

## Saved data

2026-12-01. A saved file that couldn't be read, or couldn't be moved aside,
left the store empty, and the next answer overwrote it. Now nothing is saved
over a file that can't be read or moved aside.

## App icon

2026-12-01. A rounded square on a white tile, cut by a slash: work dark grey
on the left, private light grey on the right, to match the day totals and
the slider. First the split bar as a tile (hatched private, solid work, the
handle between), dropped with the hatching. Five slash designs were compared
in Claude Design (a slashed tile, [/] brackets, a split circle, a split
line, two slashes); this one mixes the split circle and the split line, with
a rounded square for their shape.
