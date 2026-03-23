import SwiftUI

struct OrganizeTab: View {
    @StateObject private var organizer = FileOrganizer()
    @State private var options = OrganizeOptions()
    @State private var showLog = false

    var body: some View {
        VStack(spacing: 0) {
            // Options bar
            HStack(spacing: 20) {
                Toggle("Recursive scan", isOn: $options.recursiveScan)
                Toggle("Group by year", isOn: $options.yearGrouping)
                Toggle("Extension subfolders (Documents)", isOn: $options.extensionSubfolders)

                Spacer()

                Button("Preview") {
                    organizer.preview(options: options)
                }
                .disabled(organizer.isScanning)
            }
            .padding()

            Divider()

            if organizer.isScanning {
                Spacer()
                ProgressView("Scanning...")
                Spacer()
            } else if organizer.moveActions.isEmpty {
                Spacer()
                VStack(spacing: 8) {
                    Image(systemName: "folder")
                        .font(.system(size: 48))
                        .foregroundColor(.secondary)
                    Text("Click Preview to scan your Downloads folder")
                        .foregroundColor(.secondary)
                }
                Spacer()
            } else {
                // Results table
                VStack(spacing: 0) {
                    HStack {
                        Text("\(organizer.moveActions.count) files to organize")
                            .font(.headline)
                        Spacer()
                        Text("Total: \(formattedTotalSize)")
                            .foregroundColor(.secondary)
                    }
                    .padding(.horizontal)
                    .padding(.vertical, 8)

                    Table(organizer.moveActions) {
                        TableColumn("") { action in
                            Toggle("", isOn: binding(for: action))
                                .labelsHidden()
                        }
                        .width(30)

                        TableColumn("File", value: \.fileName)

                        TableColumn("Category") { action in
                            Text(action.category.rawValue)
                        }
                        .width(100)

                        TableColumn("Year") { action in
                            Text(String(action.creationYear))
                        }
                        .width(60)

                        TableColumn("Size") { action in
                            Text(ByteCountFormatter.string(fromByteCount: action.fileSize, countStyle: .file))
                        }
                        .width(80)

                        TableColumn("Destination") { action in
                            Text(action.destinationURL.path.replacingOccurrences(
                                of: FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first!.path,
                                with: "~/Downloads"
                            ))
                            .lineLimit(1)
                            .truncationMode(.middle)
                        }
                    }

                    // Action bar
                    HStack {
                        Button("Select All") {
                            for i in organizer.moveActions.indices {
                                organizer.moveActions[i].isSelected = true
                            }
                        }
                        Button("Deselect All") {
                            for i in organizer.moveActions.indices {
                                organizer.moveActions[i].isSelected = false
                            }
                        }

                        Spacer()

                        Button("Show Log") { showLog.toggle() }

                        Button("Organize Selected") {
                            organizer.apply()
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(organizer.moveActions.filter(\.isSelected).isEmpty)
                    }
                    .padding()
                }
            }
        }
        .sheet(isPresented: $showLog) {
            LogView(entries: organizer.logEntries)
        }
    }

    private var formattedTotalSize: String {
        let total = organizer.moveActions.filter(\.isSelected).reduce(0) { $0 + $1.fileSize }
        return ByteCountFormatter.string(fromByteCount: total, countStyle: .file)
    }

    private func binding(for action: FileMoveAction) -> Binding<Bool> {
        guard let index = organizer.moveActions.firstIndex(where: { $0.id == action.id }) else {
            return .constant(false)
        }
        return $organizer.moveActions[index].isSelected
    }
}
