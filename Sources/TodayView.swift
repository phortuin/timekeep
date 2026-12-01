import SwiftUI

/// The today panel's content: today's tally and work day.
struct TodayView: View {
    let store: Store
    let close: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let today = store.today {
                let split = store.split.shown
                let unanswered = store.unansweredTime
                VStack(alignment: .leading, spacing: 4) {
                    Text("Today").font(.headline)
                    Text("Work day \(periodText(from: today.start, to: today.stop))")
                        .foregroundStyle(.secondary)
                }
                Grid(alignment: .leading, horizontalSpacing: 24, verticalSpacing: 6) {
                    row("Work", split.work).fontWeight(.semibold)
                    row("Private", split.private)
                    Divider()
                    row("Total", split.total)
                    if unanswered >= 60 {
                        row("Unanswered", unanswered).foregroundStyle(.secondary)
                    }
                }
            } else {
                Text("No work day today.").font(.headline)
            }
            HStack {
                Spacer()
                // Esc closes the popover by itself.
                Button("Done", action: close)
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .frame(width: 260)
    }

    private func row(_ label: String, _ seconds: TimeInterval) -> some View {
        GridRow {
            Text(label)
            Text(formatHours(seconds))
                .monospacedDigit()
                .gridColumnAlignment(.trailing)
        }
    }
}
