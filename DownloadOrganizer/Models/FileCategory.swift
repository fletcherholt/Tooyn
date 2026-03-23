import Foundation

enum FileCategory: String, CaseIterable, Identifiable {
    case torrents = "Torrents"
    case documents = "Documents"
    case photos = "Photos"
    case videos = "Videos"
    case audio = "Audio"
    case archives = "Archives"
    case installers = "Installers"
    case code = "Code"
    case other = "Other"

    var id: String { rawValue }

    static let extensionMap: [String: FileCategory] = {
        var map = [String: FileCategory]()
        for cat in FileCategory.allCases {
            for ext in cat.extensions {
                map[ext] = cat
            }
        }
        return map
    }()

    var extensions: [String] {
        switch self {
        case .torrents: return ["torrent"]
        case .documents: return ["pdf", "txt", "md", "rtf", "csv", "log", "doc", "docx", "xls", "xlsx", "ppt", "pptx", "odt", "pages", "numbers", "keynote"]
        case .photos: return ["jpg", "jpeg", "png", "gif", "heic", "webp", "tiff", "bmp", "svg", "ico", "raw", "cr2", "nef"]
        case .videos: return ["mp4", "mov", "mkv", "avi", "m4v", "webm", "flv", "wmv", "mpg", "mpeg"]
        case .audio: return ["mp3", "wav", "m4a", "flac", "aac", "ogg", "wma", "aiff"]
        case .archives: return ["zip", "rar", "7z", "tar", "gz", "bz2", "xz", "tgz", "dmg_archive"]
        case .installers: return ["dmg", "pkg", "app", "iso"]
        case .code: return ["py", "js", "ts", "html", "css", "json", "yaml", "yml", "xml", "sh", "swift", "java", "c", "cpp", "h", "rb", "go", "rs", "sql", "r", "lua", "pl"]
        case .other: return []
        }
    }

    static func category(for fileExtension: String) -> FileCategory {
        extensionMap[fileExtension.lowercased()] ?? .other
    }
}

struct FileMoveAction: Identifiable {
    let id = UUID()
    let sourceURL: URL
    let destinationURL: URL
    let fileName: String
    let fileSize: Int64
    let category: FileCategory
    let creationYear: Int
    var isSelected: Bool = true
}

struct ScanResult: Identifiable {
    let id = UUID()
    let url: URL
    let fileName: String
    let fileSize: Int64
    let modifiedDate: Date
    var isSelected: Bool = true

    var formattedSize: String {
        ByteCountFormatter.string(fromByteCount: fileSize, countStyle: .file)
    }

    var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: modifiedDate)
    }
}

struct OrganizeOptions {
    var recursiveScan: Bool = false
    var yearGrouping: Bool = true
    var extensionSubfolders: Bool = false
}
