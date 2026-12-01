import SwiftUI

/// The check-in panel's content: the untracked time, the slider, Later and
/// Save.
struct CheckInView: View {
    let store: Store
    let end: Date
    /// Closes the panel; true when the check-in was answered.
    let close: (Bool) -> Void
    @State private var work = 0.5

    var body: some View {
        let period = store.period(until: end)
        VStack(alignment: .leading, spacing: 14) {
            if let period {
                let length = period.to.timeIntervalSince(period.from)
                let shown = Split(work: length * work, private: length * (1 - work)).shown
                VStack(alignment: .leading, spacing: 4) {
                    Text(untracked(length)).font(.headline)
                    Text(periodText(from: period.from, to: period.to))
                }
                VStack(spacing: 6) {
                    HStack {
                        // h:mm in fixed-width digits, so a label keeps its
                        // width while the slider moves.
                        Text("Work \(formatHours(shown.work))")
                        Spacer()
                        Text("Private \(formatHours(shown.private))")
                    }
                    .monospacedDigit()
                    WorkSlider(work: $work)
                        .accessibilityLabel("Work and private")
                        .accessibilityValue("\(formatDuration(shown.work)) work, \(formatDuration(shown.private)) private")
                }
            } else {
                Text(store.workDay(on: end) == nil ? "No work day today." : "Nothing to check in on yet.")
                    .font(.headline)
            }
            HStack {
                Spacer()
                Button("Later") { close(false) }
                    .keyboardShortcut(.cancelAction)
                Button("Save") {
                    store.answer(until: end, work: work)
                    close(true)
                }
                .keyboardShortcut(.defaultAction)
                .disabled(period == nil)
            }
        }
        .padding(20)
        .frame(width: 380)
    }
}
