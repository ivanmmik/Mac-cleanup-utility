import SwiftUI

struct ConfirmationView: View {
    @ObservedObject var viewModel: CleanupViewModel
    @Environment(\.dismiss) private var dismiss
    
    @State private var confirmationText = ""
    @State private var showResults = false
    
    private var selectedFiles: [FileItem] {
        viewModel.scanResult.selectedFiles
    }
    
    private var totalSize: Int64 {
        selectedFiles.reduce(0) { $0 + $1.size }
    }
    
    private var formattedSize: String {
        ByteCountFormatter.string(fromByteCount: totalSize, countStyle: .file)
    }
    
    var body: some View {
        VStack(spacing: 20) {
            if let results = viewModel.deletionResults {
                deletionResultsView(results: results)
            } else {
                confirmationDialog
            }
        }
        .frame(minWidth: 500, minHeight: 400)
        .padding()
    }
    
    private var confirmationDialog: some View {
        VStack(spacing: 24) {
            // Header
            VStack(spacing: 12) {
                Image(systemName: "exclamationmark.triangle")
                    .font(.system(size: 48))
                    .foregroundColor(.orange)
                
                Text("Confirm Deletion")
                    .font(.title)
                    .fontWeight(.bold)
                
                Text("You are about to permanently delete the following files:")
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }
            
            // Summary
            HStack(spacing: 32) {
                VStack(spacing: 4) {
                    Text("\(selectedFiles.count)")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .foregroundColor(.blue)
                    Text("Files")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Divider()
                    .frame(height: 40)
                
                VStack(spacing: 4) {
                    Text(formattedSize)
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.green)
                    Text("Space to be freed")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .padding()
            .background(Color(.controlBackgroundColor))
            .cornerRadius(12)
            
            // File list preview (scrollable)
            VStack(alignment: .leading, spacing: 8) {
                Text("Files to be deleted:")
                    .font(.headline)
                
                List(selectedFiles.prefix(10)) { file in
                    HStack {
                        Image(systemName: "doc")
                            .foregroundColor(.secondary)
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text(file.name)
                                .font(.body)
                            
                            Text(file.path)
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .lineLimit(1)
                        }
                        
                        Spacer()
                        
                        Text(file.formattedSize)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                .listStyle(.plain)
                .frame(height: min(CGFloat(selectedFiles.count) * 44, 220))
                
                if selectedFiles.count > 10 {
                    Text("... and \(selectedFiles.count - 10) more files")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                }
            }
            
            // Safety confirmation
            VStack(spacing: 8) {
                Text("Type \"DELETE\" to confirm:")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                TextField("Type DELETE", text: $confirmationText)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 200)
                    .multilineTextAlignment(.center)
            }
            
            // Buttons
            HStack(spacing: 16) {
                Button("Cancel") {
                    dismiss()
                }
                .buttonStyle(.bordered)
                .keyboardShortcut(.escape, modifiers: [])
                
                Button("Delete Permanently") {
                    viewModel.deleteSelectedFiles()
                }
                .buttonStyle(.borderedProminent)
                .tint(.red)
                .disabled(confirmationText != "DELETE")
            }
            
            // Warning text
            Text("⚠️ This action cannot be undone. Files will be permanently deleted.")
                .font(.caption)
                .foregroundColor(.orange)
                .multilineTextAlignment(.center)
        }
    }
    
    private func deletionResultsView(results: DeletionResults) -> some View {
        VStack(spacing: 24) {
            // Header
            VStack(spacing: 12) {
                Image(systemName: results.failedFiles.isEmpty ? "checkmark.circle" : "exclamationmark.circle")
                    .font(.system(size: 48))
                    .foregroundColor(results.failedFiles.isEmpty ? .green : .orange)
                
                Text(results.failedFiles.isEmpty ? "Cleanup Complete" : "Cleanup Partially Complete")
                    .font(.title)
                    .fontWeight(.bold)
            }
            
            // Results summary
            HStack(spacing: 32) {
                VStack(spacing: 4) {
                    Text("\(results.deletedFiles.count)")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .foregroundColor(.green)
                    Text("Files deleted")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Divider()
                    .frame(height: 40)
                
                VStack(spacing: 4) {
                    Text(results.formattedSpaceFreed)
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.blue)
                    Text("Space freed")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                if !results.failedFiles.isEmpty {
                    Divider()
                        .frame(height: 40)
                    
                    VStack(spacing: 4) {
                        Text("\(results.failedFiles.count)")
                            .font(.title2)
                            .fontWeight(.bold)
                            .foregroundColor(.red)
                        Text("Failed")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
            .padding()
            .background(Color(.controlBackgroundColor))
            .cornerRadius(12)
            
            // Failed files (if any)
            if !results.failedFiles.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Failed to delete:")
                        .font(.headline)
                        .foregroundColor(.red)
                    
                    List(results.failedFiles.prefix(5), id: \.0.id) { file, error in
                        HStack {
                            Image(systemName: "exclamationmark.triangle")
                                .foregroundColor(.red)
                            
                            VStack(alignment: .leading, spacing: 2) {
                                Text(file.name)
                                    .font(.body)
                                
                                Text(error)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                    .listStyle(.plain)
                    .frame(height: min(CGFloat(results.failedFiles.count) * 60, 180))
                }
            }
            
            Spacer()
            
            Button("Close") {
                dismiss()
            }
            .buttonStyle(.borderedProminent)
            .keyboardShortcut(.defaultAction)
        }
    }
}
