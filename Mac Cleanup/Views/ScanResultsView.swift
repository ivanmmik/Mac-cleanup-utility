import SwiftUI

struct ScanResultsView: View {
    @ObservedObject var viewModel: CleanupViewModel
    let category: FileCategory
    
    @State private var sortOrder: SortOrder = .sizeDescending
    @State private var searchText = ""
    
    enum SortOrder {
        case nameAscending
        case nameDescending
        case sizeAscending
        case sizeDescending
        case dateAscending
        case dateDescending
    }
    
    private var filteredAndSortedFiles: [FileItem] {
        guard let files = viewModel.scanResult.filesByCategory[category] else { return [] }
        
        var result = files
        
        // Filter
        if !searchText.isEmpty {
            result = result.filter { file in
                file.name.localizedCaseInsensitiveContains(searchText) ||
                file.path.localizedCaseInsensitiveContains(searchText)
            }
        }
        
        // Sort
        switch sortOrder {
        case .nameAscending:
            result.sort { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        case .nameDescending:
            result.sort { $0.name.localizedStandardCompare($1.name) == .orderedDescending }
        case .sizeAscending:
            result.sort { $0.size < $1.size }
        case .sizeDescending:
            result.sort { $0.size > $1.size }
        case .dateAscending:
            result.sort { $0.modificationDate < $1.modificationDate }
        case .dateDescending:
            result.sort { $0.modificationDate > $1.modificationDate }
        }
        
        return result
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Toolbar
            toolbarView
                .padding()
                .background(Color(.controlBackgroundColor))
            
            Divider()
            
            // File list
            fileListView
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    private var toolbarView: some View {
        VStack(spacing: 12) {
            HStack {
                Text(category.rawValue)
                    .font(.headline)
                
                Spacer()
                
                Text(category.description)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            HStack(spacing: 12) {
                // Search
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.secondary)
                    
                    TextField("Search files...", text: $searchText)
                        .textFieldStyle(.plain)
                    
                    if !searchText.isEmpty {
                        Button(action: { searchText = "" }) {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(.secondary)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(6)
                .background(Color(.textBackgroundColor))
                .cornerRadius(6)
                .frame(width: 200)
                
                Spacer()
                
                // Sort menu
                Picker("Sort", selection: $sortOrder) {
                    Text("Name ↑").tag(SortOrder.nameAscending)
                    Text("Name ↓").tag(SortOrder.nameDescending)
                    Text("Size ↑").tag(SortOrder.sizeAscending)
                    Text("Size ↓").tag(SortOrder.sizeDescending)
                    Text("Date ↑").tag(SortOrder.dateAscending)
                    Text("Date ↓").tag(SortOrder.dateDescending)
                }
                .pickerStyle(.segmented)
                .frame(width: 300)
                
                Spacer()
                
                // Actions
                HStack(spacing: 8) {
                    Button("Select All") {
                        viewModel.selectAll(in: category)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    
                    Button("Deselect All") {
                        viewModel.deselectAll(in: category)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
            }
        }
    }
    
    private var fileListView: some View {
        List(filteredAndSortedFiles) { file in
            FileRow(
                file: file,
                isSelected: Binding(
                    get: { file.isSelected },
                    set: { _ in viewModel.toggleSelection(for: file) }
                )
            )
            .listRowInsets(EdgeInsets(top: 4, leading: 12, bottom: 4, trailing: 12))
        }
        .listStyle(.plain)
        .alternatingRowBackgrounds(.enabled)
    }
}

struct FileRow: View {
    let file: FileItem
    @Binding var isSelected: Bool
    
    var body: some View {
        HStack(spacing: 12) {
            // Checkbox
            Toggle("", isOn: $isSelected)
                .toggleStyle(.checkbox)
                .labelsHidden()
            
            // File icon
            Image(systemName: file.isDirectory ? "folder" : "doc")
                .foregroundColor(file.isDirectory ? .blue : .gray)
                .frame(width: 24)
            
            // File info
            VStack(alignment: .leading, spacing: 2) {
                Text(file.name)
                    .font(.body)
                    .lineLimit(1)
                
                Text(file.path)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            
            Spacer()
            
            // Size
            Text(file.formattedSize)
                .font(.caption)
                .foregroundColor(.secondary)
                .frame(width: 80, alignment: .trailing)
            
            Divider()
                .frame(height: 20)
            
            // Date
            Text(file.formattedDate)
                .font(.caption)
                .foregroundColor(.secondary)
                .frame(width: 120, alignment: .trailing)
        }
        .padding(.vertical, 4)
        .help(file.path)
        .contextMenu {
            Button("Show in Finder") {
                showInFinder(path: file.path)
            }
            
            Button("Copy Path") {
                copyToClipboard(text: file.path)
            }
            
            Divider()
            
            Button("Quick Look") {
                quickLook(path: file.path)
            }
        }
    }
    
    private func showInFinder(path: String) {
        let url = URL(fileURLWithPath: path)
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }
    
    private func copyToClipboard(text: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }
    
    private func quickLook(path: String) {
        let url = URL(fileURLWithPath: path)
        // In a real app, you'd use QLPreviewPanel here
        NSWorkspace.shared.open(url)
    }
}
