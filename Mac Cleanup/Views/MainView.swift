import SwiftUI

struct MainView: View {
    @StateObject private var viewModel = CleanupViewModel()
    @State private var selectedCategory: FileCategory?
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Header
                headerView
                    .padding()
                    .background(Color(.windowBackgroundColor))
                
                Divider()
                
                // Main content
                if viewModel.isScanning {
                    scanningView
                } else if viewModel.scanResult.totalFiles > 0 {
                    resultsView
                } else {
                    emptyStateView
                }
            }
            .sheet(isPresented: $viewModel.showConfirmation) {
                ConfirmationView(viewModel: viewModel)
            }
        }
        .navigationTitle("Mac Cleanup")
        .frame(minWidth: 800, minHeight: 600)
    }
    
    private var headerView: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Mac Cleanup")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                
                Text("Safely clean up your Mac")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            HStack(spacing: 12) {
                if viewModel.scanResult.totalFiles > 0 {
                    Button("Clear") {
                        viewModel.clearResults()
                    }
                    
                    Button("Select All") {
                        viewModel.selectAll()
                    }
                    
                    Button("Deselect All") {
                        viewModel.deselectAll()
                    }
                    
                    Button("Delete Selected") {
                        viewModel.prepareForDeletion()
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.red)
                    .disabled(viewModel.scanResult.selectedFiles.isEmpty)
                }
                
                Button(viewModel.isScanning ? "Scanning..." : "Scan") {
                    viewModel.startScan()
                }
                .buttonStyle(.borderedProminent)
                .disabled(viewModel.isScanning)
            }
        }
    }
    
    private var scanningView: some View {
        VStack(spacing: 20) {
            Spacer()
            
            ProgressView(value: viewModel.scanProgress)
                .progressViewStyle(.circular)
                .scaleEffect(2)
            
            Text(viewModel.currentScanStatus)
                .font(.headline)
            
            ProgressView(value: viewModel.scanProgress)
                .frame(width: 300)
            
            Text("\(Int(viewModel.scanProgress * 100))%")
                .font(.caption)
                .foregroundColor(.secondary)
            
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    private var resultsView: some View {
        VStack(spacing: 0) {
            // Summary
            summaryView
                .padding()
                .background(Color(.controlBackgroundColor))
            
            Divider()
            
            // Categories list
            HSplitView {
                categoriesList
                    .frame(minWidth: 250)
                
                if let selectedCategory = selectedCategory {
                    ScanResultsView(
                        viewModel: viewModel,
                        category: selectedCategory
                    )
                } else {
                    selectCategoryPlaceholder
                }
            }
        }
    }
    
    private var summaryView: some View {
        HStack(spacing: 20) {
            SummaryCard(
                title: "Total Files",
                value: "\(viewModel.scanResult.totalFiles)",
                icon: "doc.fill",
                color: .blue
            )
            
            SummaryCard(
                title: "Total Size",
                value: viewModel.scanResult.formattedTotalSize,
                icon: "archivebox.fill",
                color: .orange
            )
            
            SummaryCard(
                title: "Selected",
                value: "\(viewModel.scanResult.selectedFiles.count)",
                icon: "checkmark.circle.fill",
                color: .green
            )
            
            SummaryCard(
                title: "Size to Clean",
                value: viewModel.scanResult.formattedSelectedSize,
                icon: "trash.fill",
                color: .red
            )
        }
    }
    
    private var categoriesList: some View {
        List(FileCategory.allCases, id: \.self, selection: $selectedCategory) { category in
            if let files = viewModel.scanResult.filesByCategory[category], !files.isEmpty {
                CategoryRow(
                    category: category,
                    fileCount: files.count,
                    totalSize: files.reduce(0) { $0 + $1.size }
                )
            }
        }
        .listStyle(.sidebar)
    }
    
    private var selectCategoryPlaceholder: some View {
        VStack(spacing: 16) {
            Image(systemName: "folder")
                .font(.system(size: 48))
                .foregroundColor(.secondary)
            
            Text("Select a category")
                .font(.headline)
                .foregroundColor(.secondary)
            
            Text("Choose a category from the sidebar to view and manage files")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Image(systemName: "sparkles")
                .font(.system(size: 64))
                .foregroundColor(.blue)
            
            Text("Ready to Clean")
                .font(.title2)
                .fontWeight(.semibold)
            
            Text("Click 'Scan' to find caches, logs, temporary files,\nand large files that can be safely removed")
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            
            Button("Start Scan") {
                viewModel.startScan()
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .padding(.top)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct SummaryCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)
                .frame(width: 40, height: 40)
                .background(color.opacity(0.1))
                .cornerRadius(8)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Text(value)
                    .font(.headline)
                    .fontWeight(.semibold)
            }
            
            Spacer()
        }
        .padding()
        .background(Color(.controlBackgroundColor))
        .cornerRadius(12)
    }
}

struct CategoryRow: View {
    let category: FileCategory
    let fileCount: Int
    let totalSize: Int64
    
    private var formattedSize: String {
        ByteCountFormatter.string(fromByteCount: totalSize, countStyle: .file)
    }
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: category.icon)
                .foregroundColor(categoryColor)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(category.rawValue)
                    .font(.body)
                
                Text("\(fileCount) files · \(formattedSize)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
        }
        .padding(.vertical, 4)
        .help(category.description)
    }
    
    private var categoryColor: Color {
        switch category.color {
        case "blue": return .blue
        case "gray": return .gray
        case "orange": return .orange
        case "red": return .red
        case "yellow": return .yellow
        case "green": return .green
        default: return .blue
        }
    }
}
