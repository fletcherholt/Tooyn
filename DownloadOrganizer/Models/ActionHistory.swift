import Foundation

enum RevertableAction: Identifiable {
    case moved(from: URL, to: URL)
    case trashedItem(originalURL: URL, trashURL: URL)

    var id: String {
        switch self {
        case .moved(let from, let to): return "move:\(from.path):\(to.path)"
        case .trashedItem(let orig, _): return "trash:\(orig.path)"
        }
    }

    var description: String {
        switch self {
        case .moved(_, let to): return to.lastPathComponent
        case .trashedItem(let orig, _): return orig.lastPathComponent
        }
    }
}

struct ActionBatch: Identifiable {
    let id = UUID()
    let label: String
    let actions: [RevertableAction]
    let timestamp: Date
}

class ActionHistory: ObservableObject {
    static let shared = ActionHistory()

    @Published var batches: [ActionBatch] = []

    var canRevert: Bool { !batches.isEmpty }

    func record(label: String, actions: [RevertableAction]) {
        guard !actions.isEmpty else { return }
        let batch = ActionBatch(label: label, actions: actions, timestamp: Date())
        DispatchQueue.main.async {
            self.batches.append(batch)
        }
    }

    func revertLast() -> (success: Int, errors: Int, label: String)? {
        guard let batch = batches.last else { return nil }
        let fm = FileManager.default
        var success = 0
        var errors = 0

        for action in batch.actions.reversed() {
            do {
                switch action {
                case .moved(let from, let to):
                    let destDir = from.deletingLastPathComponent()
                    if !fm.fileExists(atPath: destDir.path) {
                        try fm.createDirectory(at: destDir, withIntermediateDirectories: true)
                    }
                    try fm.moveItem(at: to, to: from)
                    success += 1
                case .trashedItem(let originalURL, let trashURL):
                    let destDir = originalURL.deletingLastPathComponent()
                    if !fm.fileExists(atPath: destDir.path) {
                        try fm.createDirectory(at: destDir, withIntermediateDirectories: true)
                    }
                    try fm.moveItem(at: trashURL, to: originalURL)
                    success += 1
                }
            } catch {
                errors += 1
            }
        }

        DispatchQueue.main.async {
            self.batches.removeLast()
        }
        return (success, errors, batch.label)
    }
}
