// Renders the app icon: `swift design/icon.swift` from the repo root.
// A rounded square cut by a slash: work dark grey on the left, private light
// grey on the right, like the day totals, on a white tile, on Apple's Mac template: an 824 pt rounded
// tile on a 1024 canvas with a soft shadow. `inactiveIconImage` in
// Sources/DayTotalsImage.swift repeats the slash for the menu bar.
import SwiftUI
import AppKit

let tile: CGFloat = 824
let dark = Color(white: 0.28)
let light = Color(red: 0.81, green: 0.81, blue: 0.80)
let paper = Color(red: 0.96, green: 0.96, blue: 0.95)

/// A four-cornered shape given by its corners as shares of the rect: one side
/// of the slash.
struct Side: Shape {
    var corners: [CGPoint]
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.addLines(corners.map { CGPoint(x: rect.minX + $0.x * rect.width, y: rect.minY + $0.y * rect.height) })
            path.closeSubpath()
        }
    }
}

struct Icon: View {
    var body: some View {
        // Sizes as shares of the tile, so the drawing scales with it.
        let square = tile * 0.68
        ZStack {
            Color.clear
            RoundedRectangle(cornerRadius: tile * 0.225, style: .continuous)
                .fill(paper)
                .frame(width: tile, height: tile)
                .shadow(color: .black.opacity(0.25), radius: 12, y: 8)
            // The slash runs from 60 % along the top to 44 % along the bottom,
            // with a gap of 12 % of the square between the sides.
            ZStack {
                Side(corners: [CGPoint(x: 0, y: 0), CGPoint(x: 0.54, y: 0), CGPoint(x: 0.38, y: 1), CGPoint(x: 0, y: 1)])
                    .fill(dark)
                Side(corners: [CGPoint(x: 0.66, y: 0), CGPoint(x: 1, y: 0), CGPoint(x: 1, y: 1), CGPoint(x: 0.50, y: 1)])
                    .fill(light)
            }
            .frame(width: square, height: square)
            .clipShape(RoundedRectangle(cornerRadius: square * 0.24, style: .continuous))
        }
        .frame(width: 1024, height: 1024)
    }
}

@MainActor func render(_ view: some View) -> NSBitmapImageRep {
    let renderer = ImageRenderer(content: view)
    renderer.scale = 1
    renderer.isOpaque = false
    return NSBitmapImageRep(data: renderer.nsImage!.tiffRepresentation!)!
}

func write(_ rep: NSBitmapImageRep, to path: String) {
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path))
}

MainActor.assumeIsolated {
    let icon = render(Icon())
    let folder = "Assets.xcassets/AppIcon.appiconset"
    for points in [16, 32, 128, 256, 512] {
        for scale in [1, 2] {
            let pixels = points * scale
            let resized = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels,
                                           bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                           colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: resized)
            NSGraphicsContext.current?.imageInterpolation = .high
            icon.draw(in: NSRect(x: 0, y: 0, width: pixels, height: pixels))
            NSGraphicsContext.restoreGraphicsState()
            write(resized, to: "\(folder)/icon_\(points)x\(points)@\(scale)x.png")
        }
    }
}
