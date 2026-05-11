import Foundation

struct FileItem: Identifiable, Equatable {
    let id = UUID()
    let path: String
    let name: String
    let size: Int64
    let modificationDate: Date
    let isDirectory: Bool
    let category: FileCategory
    var isSelected: Bool = false
    
    var formattedSize: String {
        ByteCountFormatter.string(fromByteCount: size, countStyle: .file)
    }
    
    var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: modificationDate)
    }
}

enum FileCategory: String, CaseIterable {
    case caches = "Caches"
    case logs = "Logs"
    case tempFiles = "Temporary Files"
    case appLeftovers = "App Leftovers"
    case largeFiles = "Large Files"
    case trash = "Trash"
    
    var icon: String {
        switch self {
        case .caches: return "archivebox"
        case .logs: return "doc.text"
        case .tempFiles: return "clock"
        case .appLeftovers: return "trash"
        case .largeFiles: return "folder"
        case .trash: return "trash.fill"
        }
    }
    
    var color: String {
        switch self {
        case .caches: return "blue"
        case .logs: return "gray"
        case .tempFiles: return "orange"
        case .appLeftovers: return "red"
        case .largeFiles: return "yellow"
        case .trash: return "green"
        }
    }
    
    var description: String {
        switch self {
        case .caches:
            return "Application cache files that can be safely deleted"
        case .logs:
            return "System and application log files"
        case .tempFiles:
            return "Temporary files that are no longer needed"
        case .appLeftovers:
            return "Files left behind by uninstalled applications"
        case .largeFiles:
            return "Files larger than 100MB"
        case .trash:
            return "Items in Trash"
        }
    }
}
