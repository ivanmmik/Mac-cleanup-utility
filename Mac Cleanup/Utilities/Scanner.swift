import Foundation

class Scanner {
    static let shared = Scanner()
    
    private let safetyManager = SafetyManager.shared
    private let fileManager = FileManager.default
    
    // Minimum file size for "large files" category (100MB)
    private let largeFileThreshold: Int64 = 100 * 1024 * 1024
    
    private init() {}
    
    func scan(progressHandler: @escaping (String, Double) -> Void) async -> ScanResult {
        var result = ScanResult()
        let startTime = Date()
        
        // Scan caches
        progressHandler("Scanning caches...", 0.1)
        let caches = await scanCaches()
        result.filesByCategory[.caches] = caches
        
        // Scan logs
        progressHandler("Scanning logs...", 0.3)
        let logs = await scanLogs()
        result.filesByCategory[.logs] = logs
        
        // Scan temp files
        progressHandler("Scanning temporary files...", 0.5)
        let tempFiles = await scanTempFiles()
        result.filesByCategory[.tempFiles] = tempFiles
        
        // Scan app leftovers
        progressHandler("Scanning app leftovers...", 0.7)
        let leftovers = await scanAppLeftovers()
        result.filesByCategory[.appLeftovers] = leftovers
        
        // Scan large files
        progressHandler("Scanning for large files...", 0.9)
        let largeFiles = await scanLargeFiles()
        result.filesByCategory[.largeFiles] = largeFiles
        
        // Calculate totals
        result.totalFiles = result.allFiles.count
        result.totalSize = result.allFiles.reduce(0) { $0 + $1.size }
        result.scanDuration = Date().timeIntervalSince(startTime)
        result.scanDate = Date()
        
        progressHandler("Scan complete!", 1.0)
        return result
    }
    
    private func scanCaches() async -> [FileItem] {
        var files: [FileItem] = []
        let homeDir = NSHomeDirectory()
        
        let cachePaths = [
            "\(homeDir)/Library/Caches",
            "\(homeDir)/Library/Containers",
            NSTemporaryDirectory()
        ]
        
        for path in cachePaths {
            guard safetyManager.isPathSafe(path) else { continue }
            files.append(contentsOf: scanDirectory(at: path, category: .caches))
        }
        
        return files
    }
    
    private func scanLogs() async -> [FileItem] {
        var files: [FileItem] = []
        let homeDir = NSHomeDirectory()
        
        let logPaths = [
            "\(homeDir)/Library/Logs",
            "/var/log"
        ]
        
        for path in logPaths {
            guard safetyManager.isPathSafe(path) else { continue }
            files.append(contentsOf: scanDirectory(at: path, category: .logs))
        }
        
        return files
    }
    
    private func scanTempFiles() async -> [FileItem] {
        var files: [FileItem] = []
        
        let tempPaths = [
            "/tmp",
            "/var/tmp",
            NSTemporaryDirectory(),
            "\(NSHomeDirectory())/tmp"
        ]
        
        for path in tempPaths {
            guard safetyManager.isPathSafe(path) else { continue }
            files.append(contentsOf: scanDirectory(at: path, category: .tempFiles))
        }
        
        // Find .DS_Store files
        if let dsStoreFiles = try? fileManager.subpathsOfDirectory(atPath: NSHomeDirectory()) {
            for file in dsStoreFiles where file.hasSuffix(".DS_Store") {
                let fullPath = "\(NSHomeDirectory())/\(file)"
                if let item = createFileItem(at: fullPath, category: .tempFiles) {
                    files.append(item)
                }
            }
        }
        
        return files
    }
    
    private func scanAppLeftovers() async -> [FileItem] {
        var files: [FileItem] = []
        let homeDir = NSHomeDirectory()
        
        // Check Application Support for orphaned folders
        let appSupportPath = "\(homeDir)/Library/Application Support"
        
        guard let appSupportContents = try? fileManager.contentsOfDirectory(atPath: appSupportPath) else {
            return files
        }
        
        let applicationsPath = "/Applications"
        let userApplicationsPath = "\(homeDir)/Applications"
        
        var installedApps: Set<String> = []
        
        // Get installed apps
        for path in [applicationsPath, userApplicationsPath] {
            if let apps = try? fileManager.contentsOfDirectory(atPath: path) {
                for app in apps where app.hasSuffix(".app") {
                    installedApps.insert(app.replacingOccurrences(of: ".app", with: ""))
                }
            }
        }
        
        // Find orphaned support folders
        for folder in appSupportContents {
            let folderName = folder
            let isOrphaned = !installedApps.contains { appName in
                folderName.lowercased().contains(appName.lowercased()) ||
                appName.lowercased().contains(folderName.lowercased())
            }
            
            if isOrphaned {
                let fullPath = "\(appSupportPath)/\(folder)"
                if safetyManager.isPathSafe(fullPath) {
                    files.append(contentsOf: scanDirectory(at: fullPath, category: .appLeftovers))
                }
            }
        }
        
        return files
    }
    
    private func scanLargeFiles() async -> [FileItem] {
        var files: [FileItem] = []
        let homeDir = NSHomeDirectory()
        
        let searchPaths = [
            "\(homeDir)/Downloads",
            "\(homeDir)/Desktop",
            "\(homeDir)/Documents"
        ]
        
        for path in searchPaths {
            guard safetyManager.isPathSafe(path),
                  let enumerator = fileManager.enumerator(atPath: path) else { continue }
            
            while let file = enumerator.nextObject() as? String {
                let fullPath = "\(path)/\(file)"
                
                guard let attributes = try? fileManager.attributesOfItem(atPath: fullPath),
                      let size = attributes[.size] as? Int64,
                      size >= largeFileThreshold,
                      let modificationDate = attributes[.modificationDate] as? Date,
                      let fileType = attributes[.type] as? FileAttributeType,
                      safetyManager.isPathSafe(fullPath) else { continue }
                
                let item = FileItem(
                    path: fullPath,
                    name: (file as NSString).lastPathComponent,
                    size: size,
                    modificationDate: modificationDate,
                    isDirectory: fileType == .typeDirectory,
                    category: .largeFiles
                )
                files.append(item)
            }
        }
        
        // Sort by size descending
        return files.sorted { $0.size > $1.size }
    }
    
    private func scanDirectory(at path: String, category: FileCategory) -> [FileItem] {
        var files: [FileItem] = []
        
        guard let enumerator = fileManager.enumerator(atPath: path) else { return files }
        
        while let file = enumerator.nextObject() as? String {
            let fullPath = "\(path)/\(file)"
            
            guard let item = createFileItem(at: fullPath, category: category) else { continue }
            files.append(item)
        }
        
        return files
    }
    
    private func createFileItem(at path: String, category: FileCategory) -> FileItem? {
        guard safetyManager.isPathSafe(path),
              let attributes = try? fileManager.attributesOfItem(atPath: path),
              let modificationDate = attributes[.modificationDate] as? Date,
              let fileType = attributes[.type] as? FileAttributeType else {
            return nil
        }
        
        let size = attributes[.size] as? Int64 ?? 0
        let isDirectory = fileType == .typeDirectory
        
        // Skip directories - we'll only show files
        if isDirectory { return nil }
        
        let name = (path as NSString).lastPathComponent
        
        return FileItem(
            path: path,
            name: name,
            size: size,
            modificationDate: modificationDate,
            isDirectory: isDirectory,
            category: category
        )
    }
}
