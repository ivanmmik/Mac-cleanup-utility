import Foundation

struct ScanResult {
    var filesByCategory: [FileCategory: [FileItem]] = [:]
    var totalSize: Int64 = 0
    var totalFiles: Int = 0
    var scanDuration: TimeInterval = 0
    var scanDate: Date = Date()
    
    var allFiles: [FileItem] {
        filesByCategory.values.flatMap { $0 }
    }
    
    var selectedFiles: [FileItem] {
        allFiles.filter { $0.isSelected }
    }
    
    var selectedSize: Int64 {
        selectedFiles.reduce(0) { $0 + $1.size }
    }
    
    var formattedTotalSize: String {
        ByteCountFormatter.string(fromByteCount: totalSize, countStyle: .file)
    }
    
    var formattedSelectedSize: String {
        ByteCountFormatter.string(fromByteCount: selectedSize, countStyle: .file)
    }
}
