import AppKit

/// The menu bar image: today's work time on the left, private time on the
/// right, and a line under both split in the same proportion, work solid and
/// private faint. Only what's logged counts, not how far the day is. A
/// template image, so it follows the menu bar's light or dark look. It takes
/// the split as shown (`Split.shown`), so the numbers add up.
func dayTotalsImage(_ split: Split) -> NSImage {
    let size = NSFont.menuBarFont(ofSize: 0).pointSize
    let work = NSAttributedString(string: formatHours(split.work), attributes: [
        .font: NSFont.monospacedDigitSystemFont(ofSize: size, weight: .semibold),
        .foregroundColor: NSColor.black,
    ])
    let privateFont = NSFont.monospacedDigitSystemFont(ofSize: size, weight: .regular)
    let `private` = NSAttributedString(string: formatHours(split.private), attributes: [
        .font: privateFont,
        .foregroundColor: NSColor.black.withAlphaComponent(0.55),
    ])
    let gap: CGFloat = 12
    let width = ceil(work.size().width) + gap + ceil(`private`.size().width)
    // Whole points: the line at the bottom, 2 points thick, then 3 points of
    // room below the digits' baseline, and 1 point above their tops so their
    // smoothed edges aren't cut off.
    let line: CGFloat = 2
    let baseline: CGFloat = line + 3
    let height = (baseline + privateFont.capHeight).rounded(.up) + 1
    let image = NSImage(size: NSSize(width: width, height: height), flipped: false) { bounds in
        work.draw(at: NSPoint(x: 0, y: baseline + privateFont.descender))
        `private`.draw(at: NSPoint(x: bounds.width - ceil(`private`.size().width), y: baseline + privateFont.descender))
        let track = NSRect(x: 0, y: 0, width: bounds.width, height: line)
        guard let share = split.workShare else {
            NSColor.black.withAlphaComponent(0.25).set()
            track.fill()
            return true
        }
        // The split on a whole device pixel, so the solid part ends sharply
        // on a 1x display too.
        let scale = NSGraphicsContext.current?.cgContext.userSpaceToDeviceSpaceTransform.a ?? 1
        let edge = (track.width * share * scale).rounded() / scale
        NSColor.black.withAlphaComponent(0.35).set()
        NSRect(x: edge, y: 0, width: track.width - edge, height: line).fill()
        NSColor.black.set()
        NSRect(x: 0, y: 0, width: edge, height: line).fill()
        return true
    }
    image.isTemplate = true
    return image
}
