import Foundation

class SafetyManager {
    static let shared = SafetyManager()
    
    // Critical system paths that should NEVER be touched
    private let protectedSystemPaths: [String] = [
        "/System",
        "/bin",
        "/sbin",
        "/usr",
        "/dev",
        "/private/var/db",
        "/private/var/vm",
        "/Library/Preferences/SystemConfiguration",
        "/etc",
        "/var/db",
        "/var/vm"
    ]
    
    // Protected user paths
    private let protectedUserPaths: [String] = [
        "~/.ssh",
        "~/.gnupg",
        "~/.bash_profile",
        "~/.zshrc",
        "~/.bashrc",
        "~/.profile",
        "~/.gitconfig",
        "~/.npmrc",
        "~/.config",
        "~/Documents",
        "~/Desktop",
        "~/Pictures",
        "~/Movies",
        "~/Music",
        "~/Library/Keychains",
        "~/Library/Application Support",
        "~/Library/Preferences"
    ]
    
    // File extensions that should not be deleted
    private let protectedExtensions: [String] = [
        ".app",
        ".framework",
        ".kext",
        ".pkg",
        ".dmg",
        ".plist"
    ]
    
    private init() {}
    
    func isPathSafe(_ path: String) -> Bool {
        let expandedPath = path.replacingOccurrences(of: "~", with: NSHomeDirectory())
        let normalizedPath = (expandedPath as NSString).standardizingPath
        
        // Check system paths
        for protected in protectedSystemPaths {
            if normalizedPath.hasPrefix(protected) {
                return false
            }
        }
        
        // Check user protected paths
        for protected in protectedUserPaths {
            let expandedProtected = protected.replacingOccurrences(of: "~", with: NSHomeDirectory())
            let normalizedProtected = (expandedProtected as NSString).standardizingPath
            if normalizedPath == normalizedProtected {
                return false
            }
        }
        
        // Check file extension
        let ext = (path as NSString).pathExtension.lowercased()
        if protectedExtensions.contains(".\(ext)") {
            return false
        }
        
        // Must be within home directory or safe temp directories
        let homeDir = NSHomeDirectory()
        let safePaths = [
            homeDir,
            "/tmp",
            "/var/tmp",
            NSTemporaryDirectory()
        ]
        
        let isInSafeZone = safePaths.contains { normalizedPath.hasPrefix($0) }
        return isInSafeZone
    }
    
    func canDeleteFile(at path: String) -> (isSafe: Bool, reason: String?) {
        let fileManager = FileManager.default
        
        // Check if path is safe
        guard isPathSafe(path) else {
            return (false, "Path is outside safe zones or protected")
        }
        
        // Check if file exists
        guard fileManager.fileExists(atPath: path) else {
            return (false, "File does not exist")
        }
        
        // Check if file is readable and writable
        guard fileManager.isReadableFile(atPath: path),
              fileManager.isWritableFile(atPath: path) else {
            return (false, "File is locked or protected")
        }
        
        // Check if it's a symlink
        do {
            let attributes = try fileManager.attributesOfItem(atPath: path)
            if let type = attributes[.type] as? FileAttributeType, type == .typeSymbolicLink {
                return (false, "Symbolic links are not deleted for safety")
            }
        } catch {
            return (false, "Cannot read file attributes: \(error.localizedDescription)")
        }
        
        return (true, nil)
    }
    
    func validateDeletionList(_ files: [FileItem]) -> (valid: [FileItem], invalid: [(FileItem, String)]) {
        var valid: [FileItem] = []
        var invalid: [(FileItem, String)] = []
        
        for file in files {
            let result = canDeleteFile(at: file.path)
            if result.isSafe {
                valid.append(file)
            } else {
                invalid.append((file, result.reason ?? "Unknown safety violation"))
            }
        }
        
        return (valid, invalid)
    }
}
