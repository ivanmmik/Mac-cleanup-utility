import Foundation
import Combine

class CleanupViewModel: ObservableObject {
    @Published var scanResult = ScanResult()
    @Published var isScanning = false
    @Published var scanProgress = 0.0
    @Published var currentScanStatus = ""
    @Published var errorMessage: String?
    @Published var showConfirmation = false
    @Published var deletionResults: DeletionResults?
    
    private let scanner = Scanner.shared
    private let safetyManager = SafetyManager.shared
    
    func startScan() {
        guard !isScanning else { return }
        
        isScanning = true
        scanProgress = 0.0
        currentScanStatus = "Initializing scan..."
        errorMessage = nil
        
        Task {
            let result = await scanner.scan { [weak self] status, progress in
                Task { @MainActor in
                    self?.currentScanStatus = status
                    self?.scanProgress = progress
                }
            }
            
            await MainActor.run {
                self.scanResult = result
                self.isScanning = false
                self.scanProgress = 1.0
                self.currentScanStatus = "Found \(result.totalFiles) files (\(result.formattedTotalSize))"
            }
        }
    }
    
    func toggleSelection(for item: FileItem) {
        if let categoryIndex = scanResult.filesByCategory[item.category]?.firstIndex(where: { $0.id == item.id }) {
            scanResult.filesByCategory[item.category]?[categoryIndex].isSelected.toggle()
        }
    }
    
    func selectAll(in category: FileCategory) {
        if let items = scanResult.filesByCategory[category] {
            for index in items.indices {
                scanResult.filesByCategory[category]?[index].isSelected = true
            }
        }
    }
    
    func deselectAll(in category: FileCategory) {
        if let items = scanResult.filesByCategory[category] {
            for index in items.indices {
                scanResult.filesByCategory[category]?[index].isSelected = false
            }
        }
    }
    
    func selectAll() {
        for category in FileCategory.allCases {
            selectAll(in: category)
        }
    }
    
    func deselectAll() {
        for category in FileCategory.allCases {
            deselectAll(in: category)
        }
    }
    
    func prepareForDeletion() {
        let selected = scanResult.selectedFiles
        guard !selected.isEmpty else { return }
        
        showConfirmation = true
    }
    
    func deleteSelectedFiles() {
        let selected = scanResult.selectedFiles
        let validation = safetyManager.validateDeletionList(selected)
        
        var deleted: [FileItem] = []
        var failed: [(FileItem, String)] = []
        
        for file in validation.valid {
            do {
                try FileManager.default.removeItem(atPath: file.path)
                deleted.append(file)
            } catch {
                failed.append((file, error.localizedDescription))
            }
        }
        
        failed.append(contentsOf: validation.invalid)
        
        deletionResults = DeletionResults(
            deletedFiles: deleted,
            failedFiles: failed,
            totalSpaceFreed: deleted.reduce(0) { $0 + $1.size }
        )
        
        // Remove deleted files from results
        for category in FileCategory.allCases {
            if var items = scanResult.filesByCategory[category] {
                items.removeAll { deleted.contains($0) }
                scanResult.filesByCategory[category] = items
            }
        }
        
        // Recalculate totals
        scanResult.totalFiles = scanResult.allFiles.count
        scanResult.totalSize = scanResult.allFiles.reduce(0) { $0 + $1.size }
    }
    
    func clearResults() {
        scanResult = ScanResult()
        deletionResults = nil
        errorMessage = nil
    }
}

struct DeletionResults {
    let deletedFiles: [FileItem]
    let failedFiles: [(FileItem, String)]
    let totalSpaceFreed: Int64
    
    var formattedSpaceFreed: String {
        ByteCountFormatter.string(fromByteCount: totalSpaceFreed, countStyle: .file)
    }
}
