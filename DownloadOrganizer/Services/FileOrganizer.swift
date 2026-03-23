import Foundation

class FileOrganizer: ObservableObject {
    @Published var moveActions: [FileMoveAction] = []
    @Published var isScanning = false
    @Published var logEntries: [String] = []

    private let fileManager = FileManager.default

    var downloadsURL: URL {
        fileManager.urls(for: .downloadsDirectory, in: .userDomainMask).first!
    }

    func preview(options: OrganizeOptions) {
        isScanning = true
        moveActions = []
        logEntries = []

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self else { return }
            let actions = self.scanFiles(options: options)
            DispatchQueue.main.async {
                self.moveActions = actions
                self.isScanning = false
                self.log("Preview complete: \(actions.count) files to organize")
            }
        }
    }

    func apply() {
        let selectedActions = moveActions.filter { $0.isSelected }
        guard !selectedActions.isEmpty else { return }

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self else { return }
            var successCount = 0
            var errorCount = 0
            var revertableActions: [RevertableAction] = []

            for action in selectedActions {
                do {
                    let destDir = action.destinationURL.deletingLastPathComponent()
                    if !self.fileManager.fileExists(atPath: destDir.path) {
                        try self.fileManager.createDirectory(at: destDir, withIntermediateDirectories: true)
                    }

                    let finalURL = self.resolveCollision(at: action.destinationURL)
                    try self.fileManager.moveItem(at: action.sourceURL, to: finalURL)
                    revertableActions.append(.moved(from: action.sourceURL, to: finalURL))
                    successCount += 1
                    DispatchQueue.main.async {
                        self.log("Moved: \(action.fileName) -> \(finalURL.path)")
                    }
                } catch {
                    errorCount += 1
                    DispatchQueue.main.async {
                        self.log("Error moving \(action.fileName): \(error.localizedDescription)")
                    }
                }
            }

            ActionHistory.shared.record(label: "Organized \(successCount) files", actions: revertableActions)

            DispatchQueue.main.async {
                self.log("Organize complete: \(successCount) moved, \(errorCount) errors")
                self.moveActions = []
            }
        }
    }

    private func scanFiles(options: OrganizeOptions) -> [FileMoveAction] {
        var actions: [FileMoveAction] = []
        let resourceKeys: [URLResourceKey] = [.isRegularFileKey, .fileSizeKey, .creationDateKey, .isDirectoryKey]

        let enumerationOptions: FileManager.DirectoryEnumerationOptions = options.recursiveScan
            ? [.skipsHiddenFiles]
            : [.skipsHiddenFiles, .skipsSubdirectoryDescendants]

        guard let enumerator = fileManager.enumerator(
            at: downloadsURL,
            includingPropertiesForKeys: resourceKeys,
            options: enumerationOptions
        ) else { return [] }

        let categoryFolderNames = Set(FileCategory.allCases.map { $0.rawValue })

        for case let fileURL as URL in enumerator {
            guard let resourceValues = try? fileURL.resourceValues(forKeys: Set(resourceKeys)),
                  resourceValues.isRegularFile == true else { continue }

            // Skip files already inside category folders
            let relativePath = fileURL.path.replacingOccurrences(of: downloadsURL.path + "/", with: "")
            let topFolder = relativePath.components(separatedBy: "/").first ?? ""
            if categoryFolderNames.contains(topFolder) { continue }

            let ext = fileURL.pathExtension.lowercased()
            let category = FileCategory.category(for: ext)
            let fileSize = Int64(resourceValues.fileSize ?? 0)
            let creationDate = resourceValues.creationDate ?? Date()
            let year = Calendar.current.component(.year, from: creationDate)

            var destPath = downloadsURL
                .appendingPathComponent(category.rawValue)

            if options.yearGrouping {
                destPath = destPath.appendingPathComponent("\(category.rawValue) \(year)")
            }

            if options.extensionSubfolders && !ext.isEmpty && category == .documents {
                destPath = destPath.appendingPathComponent(ext.uppercased())
            }

            destPath = destPath.appendingPathComponent(fileURL.lastPathComponent)

            actions.append(FileMoveAction(
                sourceURL: fileURL,
                destinationURL: destPath,
                fileName: fileURL.lastPathComponent,
                fileSize: fileSize,
                category: category,
                creationYear: year
            ))
        }

        return actions.sorted { $0.category.rawValue < $1.category.rawValue }
    }

    private func resolveCollision(at url: URL) -> URL {
        guard fileManager.fileExists(atPath: url.path) else { return url }

        let dir = url.deletingLastPathComponent()
        let name = url.deletingPathExtension().lastPathComponent
        let ext = url.pathExtension

        var counter = 1
        var newURL: URL
        repeat {
            let newName = ext.isEmpty ? "\(name) (\(counter))" : "\(name) (\(counter)).\(ext)"
            newURL = dir.appendingPathComponent(newName)
            counter += 1
        } while fileManager.fileExists(atPath: newURL.path)

        return newURL
    }

    private func log(_ message: String) {
        let timestamp = DateFormatter.localizedString(from: Date(), dateStyle: .none, timeStyle: .medium)
        logEntries.append("[\(timestamp)] \(message)")
    }
}
