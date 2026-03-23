import SwiftUI
import UniformTypeIdentifiers

struct FindDeleteTab: View {
    @StateObject private var scanner = FileScanner()
    @State private var selectedExtension = "torrent"
    @State private var exactFilename = ""
    @State private var scopeChoice = 0  // 0=Downloads, 1=Custom, 2=Home
    @State private var customFolders: [URL] = []
    @State private var showLog = false
    @State private var showDeleteConfirmation = false
    @State private var pendingDeleteMode: DeleteMode = .moveToTrash
    @State private var showHomeFolderWarning = false
    @ObservedObject private var history = ActionHistory.shared
    @State private var showRevertConfirmation = false
    @State private var revertResult: String?

    private let commonExtensions = [
        "torrent", "pdf", "doc", "docx", "txt", "csv", "log",
        "jpg", "jpeg", "png", "gif", "heic",
        "mp4", "mov", "mkv",
        "mp3", "wav", "m4a",
        "zip", "rar", "7z", "dmg", "pkg",
        "py", "js", "html", "json"
    ]

    var body: some View {
        VStack(spacing: 0) {
            // Search controls
            VStack(spacing: 12) {
                HStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Extension").font(.caption).foregroundColor(.secondary)
                        Picker("Extension", selection: $selectedExtension) {
                            ForEach(commonExtensions, id: \.self) { ext in
                                Text(".\(ext)").tag(ext)
                            }
                        }
                        .frame(width: 120)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Exact filename (optional)").font(.caption).foregroundColor(.secondary)
                        TextField("e.g. 123.torrent", text: $exactFilename)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 200)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Search scope").font(.caption).foregroundColor(.secondary)
                        Picker("Scope", selection: $scopeChoice) {
                            Text("Downloads").tag(0)
                            Text("Choose folders...").tag(1)
                            Text("Home folder").tag(2)
                        }
                        .frame(width: 160)
                        .onChange(of: scopeChoice) {
                            if scopeChoice == 1 {
                                chooseFolder()
                            } else if scopeChoice == 2 {
                                showHomeFolderWarning = true
                            }
                        }
                    }

                    Spacer()

                    Button("Scan") {
                        performScan()
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(scanner.isScanning)
                }

                if !customFolders.isEmpty && scopeChoice == 1 {
                    HStack {
                        Text("Folders: \(customFolders.map(\.lastPathComponent).joined(separator: ", "))")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Button("Change") { chooseFolder() }
                            .font(.caption)
                    }
                }
            }
            .padding()

            Divider()

            if scanner.isScanning {
                Spacer()
                ProgressView("Scanning...")
                Spacer()
            } else if scanner.results.isEmpty {
                Spacer()
                VStack(spacing: 12) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 48))
                        .foregroundColor(.secondary)
                    Text("Select an extension and scope, then click Scan")
                        .foregroundColor(.secondary)

                    if history.canRevert {
                        Button("Revert Last Action") {
                            showRevertConfirmation = true
                        }
                    }
                }
                Spacer()
            } else {
                // Results
                VStack(spacing: 0) {
                    HStack {
                        Text("\(scanner.results.count) files found")
                            .font(.headline)
                        Spacer()
                        Text("Selected: \(scanner.results.filter(\.isSelected).count)")
                            .foregroundColor(.secondary)
                        Text("Total: \(formattedSelectedSize)")
                            .foregroundColor(.secondary)
                    }
                    .padding(.horizontal)
                    .padding(.vertical, 8)

                    Table(scanner.results) {
                        TableColumn("") { result in
                            Toggle("", isOn: resultBinding(for: result))
                                .labelsHidden()
                        }
                        .width(30)

                        TableColumn("File", value: \.fileName)

                        TableColumn("Path") { result in
                            Text(result.url.deletingLastPathComponent().path)
                                .lineLimit(1)
                                .truncationMode(.middle)
                        }

                        TableColumn("Size") { result in
                            Text(result.formattedSize)
                        }
                        .width(80)

                        TableColumn("Modified") { result in
                            Text(result.formattedDate)
                        }
                        .width(140)
                    }

                    // Action bar
                    HStack {
                        Button("Select All") { scanner.selectAll(true) }
                        Button("Deselect All") { scanner.selectAll(false) }

                        Spacer()

                        Button("Show Log") { showLog.toggle() }

                        Button("Revert Last") {
                            showRevertConfirmation = true
                        }
                        .disabled(!history.canRevert)

                        Button("Move to Trash") {
                            pendingDeleteMode = .moveToTrash
                            showDeleteConfirmation = true
                        }
                        .disabled(scanner.results.filter(\.isSelected).isEmpty)

                        Button("Permanent Delete") {
                            pendingDeleteMode = .permanentDelete
                            showDeleteConfirmation = true
                        }
                        .foregroundColor(.red)
                        .disabled(scanner.results.filter(\.isSelected).isEmpty)
                    }
                    .padding()
                }
            }
        }
        .sheet(isPresented: $showLog) {
            LogView(entries: scanner.logEntries)
        }
        .alert("Confirm Deletion", isPresented: $showDeleteConfirmation) {
            Button("Cancel", role: .cancel) {}
            Button(pendingDeleteMode == .moveToTrash ? "Move to Trash" : "Permanently Delete",
                   role: .destructive) {
                scanner.delete(mode: pendingDeleteMode)
            }
        } message: {
            let count = scanner.results.filter(\.isSelected).count
            if pendingDeleteMode == .moveToTrash {
                Text("Move \(count) file(s) to Trash? You can restore them from Trash if needed.")
            } else {
                Text("Permanently delete \(count) file(s)? This CANNOT be undone.")
            }
        }
        .alert("Revert Last Action?", isPresented: $showRevertConfirmation) {
            Button("Cancel", role: .cancel) {}
            Button("Revert", role: .destructive) {
                if let result = ActionHistory.shared.revertLast() {
                    revertResult = "Reverted \"\(result.label)\": \(result.success) restored, \(result.errors) errors"
                }
            }
        } message: {
            if let batch = history.batches.last {
                Text("Undo \"\(batch.label)\"? This will restore \(batch.actions.count) file(s) to their original locations.")
            }
        }
        .alert("Revert Complete", isPresented: .init(get: { revertResult != nil }, set: { if !$0 { revertResult = nil } })) {
            Button("OK") { revertResult = nil }
        } message: {
            Text(revertResult ?? "")
        }
        .alert("Warning", isPresented: $showHomeFolderWarning) {
            Button("Continue", role: .destructive) {}
            Button("Cancel", role: .cancel) { scopeChoice = 0 }
        } message: {
            Text("Scanning your entire home folder may take a long time and could find system files. Proceed with caution.")
        }
    }

    private var formattedSelectedSize: String {
        let total = scanner.results.filter(\.isSelected).reduce(0) { $0 + $1.fileSize }
        return ByteCountFormatter.string(fromByteCount: total, countStyle: .file)
    }

    private func resultBinding(for result: ScanResult) -> Binding<Bool> {
        guard let index = scanner.results.firstIndex(where: { $0.id == result.id }) else {
            return .constant(false)
        }
        return $scanner.results[index].isSelected
    }

    private func performScan() {
        let scope: SearchScope
        switch scopeChoice {
        case 1: scope = .custom(customFolders.isEmpty ? [scanner.downloadsURL] : customFolders)
        case 2: scope = .homeFolder
        default: scope = .downloads
        }

        let filename = exactFilename.isEmpty ? nil : exactFilename
        let ext = filename != nil ? nil : selectedExtension
        scanner.scan(extension: ext, exactFilename: filename, scope: scope)
    }

    private func chooseFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = true
        panel.message = "Select folders to search"
        if panel.runModal() == .OK {
            customFolders = panel.urls
        }
    }
}
