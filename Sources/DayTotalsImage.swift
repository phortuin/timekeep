import AppKit
import SwiftUI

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

/// The inactive icon: the app icon's square cut by a slash, work solid on the
/// left and private faint on the right, as a template image. The slash follows
/// `design/icon.swift`.
func inactiveIconImage() -> NSImage {
    let side: CGFloat = 15
    let image = NSImage(size: NSSize(width: side, height: side), flipped: true) { bounds in
        guard let context = NSGraphicsContext.current?.cgContext else { return false }
        context.addPath(RoundedRectangle(cornerRadius: side * 0.24, style: .continuous).path(in: bounds).cgPath)
        context.clip()
        func fill(_ corners: [CGPoint], alpha: CGFloat) {
            let path = NSBezierPath()
            path.move(to: CGPoint(x: corners[0].x * side, y: corners[0].y * side))
            for corner in corners.dropFirst() {
                path.line(to: CGPoint(x: corner.x * side, y: corner.y * side))
            }
            path.close()
            NSColor.black.withAlphaComponent(alpha).set()
            path.fill()
        }
        fill([CGPoint(x: 0, y: 0), CGPoint(x: 0.54, y: 0), CGPoint(x: 0.38, y: 1), CGPoint(x: 0, y: 1)], alpha: 1)
        fill([CGPoint(x: 0.66, y: 0), CGPoint(x: 1, y: 0), CGPoint(x: 1, y: 1), CGPoint(x: 0.50, y: 1)], alpha: 0.35)
        return true
    }
    image.isTemplate = true
    return image
}
