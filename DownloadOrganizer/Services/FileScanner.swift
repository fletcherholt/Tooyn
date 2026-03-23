import Foundation
import AppKit

enum SearchScope: Equatable {
    case downloads
    case custom([URL])
    case homeFolder
}

enum DeleteMode {
    case moveToTrash
    case permanentDelete
}

class FileScanner: ObservableObject {
    @Published var results: [ScanResult] = []
    @Published var isScanning = false
    @Published var logEntries: [String] = []

    private let fileManager = FileManager.default

    var downloadsURL: URL {
        fileManager.urls(for: .downloadsDirectory, in: .userDomainMask).first!
    }

    func scan(extension ext: String?, exactFilename: String?, scope: SearchScope) {
        isScanning = true
        results = []

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self else { return }

            let directories: [URL]
            switch scope {
            case .downloads:
                directories = [self.downloadsURL]
            case .custom(let urls):
                directories = urls
            case .homeFolder:
                directories = [self.fileManager.homeDirectoryForCurrentUser]
            }

            var found: [ScanResult] = []
            let resourceKeys: Set<URLResourceKey> = [.isRegularFileKey, .fileSizeKey, .contentModificationDateKey]

            for dir in directories {
                guard let enumerator = self.fileManager.enumerator(
                    at: dir,
                    includingPropertiesForKeys: Array(resourceKeys),
                    options: [.skipsHiddenFiles]
                ) else { continue }

                for case let fileURL as URL in enumerator {
                    guard let values = try? fileURL.resourceValues(forKeys: resourceKeys),
                          values.isRegularFile == true else { continue }

                    let fileName = fileURL.lastPathComponent
                    let fileExt = fileURL.pathExtension.lowercased()

                    var matches = false

                    if let exactFilename, !exactFilename.isEmpty {
                        matches = fileName == exactFilename
                    } else if let ext, !ext.isEmpty {
                        let cleanExt = ext.hasPrefix(".") ? String(ext.dropFirst()) : ext
                        matches = fileExt == cleanExt.lowercased()
                    }

                    if matches {
                        found.append(ScanResult(
                            url: fileURL,
                            fileName: fileName,
                            fileSize: Int64(values.fileSize ?? 0),
                            modifiedDate: values.contentModificationDate ?? Date()
                        ))
                    }
                }
            }

            DispatchQueue.main.async {
                self.results = found.sorted { $0.fileName < $1.fileName }
                self.isScanning = false
                self.log("Scan complete: \(found.count) files found")
            }
        }
    }

    func delete(mode: DeleteMode) {
        let selected = results.filter { $0.isSelected }
        guard !selected.isEmpty else { return }

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self else { return }
            var successCount = 0
            var errorCount = 0
            var revertableActions: [RevertableAction] = []

            for item in selected {
                do {
                    switch mode {
                    case .moveToTrash:
                        var trashURL: NSURL?
                        try self.fileManager.trashItem(at: item.url, resultingItemURL: &trashURL)
                        if let trashURL = trashURL as URL? {
                            revertableActions.append(.trashedItem(originalURL: item.url, trashURL: trashURL))
                        }
                    case .permanentDelete:
                        try self.fileManager.removeItem(at: item.url)
                    }
                    successCount += 1
                    DispatchQueue.main.async {
                        self.log("Deleted: \(item.fileName)")
                    }
                } catch {
                    errorCount += 1
                    DispatchQueue.main.async {
                        self.log("Error deleting \(item.fileName): \(error.localizedDescription)")
                    }
                }
            }

            if !revertableActions.isEmpty {
                ActionHistory.shared.record(label: "Trashed \(revertableActions.count) files", actions: revertableActions)
            }

            DispatchQueue.main.async {
                self.results.removeAll { result in
                    selected.contains { $0.id == result.id }
                }
                self.log("Delete complete: \(successCount) deleted, \(errorCount) errors")
            }
        }
    }

    func selectAll(_ selected: Bool) {
        for i in results.indices {
            results[i].isSelected = selected
        }
    }

    private func log(_ message: String) {
        let timestamp = DateFormatter.localizedString(from: Date(), dateStyle: .none, timeStyle: .medium)
        logEntries.append("[\(timestamp)] \(message)")
    }
}
