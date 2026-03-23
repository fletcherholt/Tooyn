import SwiftUI

struct LogView: View {
    let entries: [String]
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack {
            HStack {
                Text("Activity Log")
                    .font(.headline)
                Spacer()
                Button("Copy All") {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(entries.joined(separator: "\n"), forType: .string)
                }
                Button("Close") { dismiss() }
            }
            .padding()

            if entries.isEmpty {
                Text("No log entries yet.")
                    .foregroundColor(.secondary)
                    .frame(maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading) {
                        ForEach(entries, id: \.self) { entry in
                            Text(entry)
                                .font(.system(.body, design: .monospaced))
                                .textSelection(.enabled)
                        }
                    }
                    .padding(.horizontal)
                }
            }
        }
        .frame(width: 600, height: 400)
    }
}
