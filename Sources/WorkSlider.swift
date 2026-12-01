import AppKit
import SwiftUI

/// The slider in the check-in panel: a standard macOS slider whose filled
/// part, from the left edge to the knob, is work and the rest private, like
/// the line in the day totals: dragging right gives work more. It snaps to
/// a tick mark every twelfth (5 minutes of an hour) and has a grey fill
/// instead of the accent colour.
struct WorkSlider: NSViewRepresentable {
    @Binding var work: Double

    func makeNSView(context: Context) -> NSSlider {
        let slider = NSSlider(value: work, minValue: 0, maxValue: 1, target: context.coordinator, action: #selector(Coordinator.changed(_:)))
        slider.numberOfTickMarks = 13
        slider.allowsTickMarkValuesOnly = true
        slider.trackFillColor = .systemGray
        return slider
    }

    func updateNSView(_ slider: NSSlider, context: Context) {
        context.coordinator.work = $work
        slider.doubleValue = work
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(work: $work)
    }

    @MainActor
    final class Coordinator: NSObject {
        var work: Binding<Double>

        init(work: Binding<Double>) {
            self.work = work
        }

        @objc func changed(_ slider: NSSlider) {
            work.wrappedValue = slider.doubleValue
        }
    }
}
