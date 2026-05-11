# Mac Cleanup

A safe macOS utility application for cleaning up unnecessary files from your Mac.

## Features

- **Caches**: Find and clean application cache files
- **Logs**: Scan system and application logs
- **Temporary Files**: Clean temporary files and .DS_Store files
- **App Leftovers**: Find files left behind by uninstalled applications
- **Large Files**: Identify files larger than 100MB
- **Safe by Design**: 
  - Never touches system files
  - Only scans within your home directory
  - Requires explicit confirmation before deletion
  - Validates all paths before removal

## Requirements

- macOS 13.0 (Ventura) or later
- Xcode 15.0 or later (for building from source)

## Installation

### Building from Source

1. Clone or download the project
2. Open `Mac Cleanup.xcodeproj` in Xcode
3. Select your target device (My Mac)
4. Press Cmd+R to build and run

## Usage

1. Launch the app
2. Click "Scan" to search for files
3. Select categories from the sidebar
4. Review the found files
5. Select files you want to delete
6. Click "Delete Selected"
7. Type "DELETE" to confirm

## Safety

This app implements multiple safety measures:

- **Path validation**: Only files within safe zones can be deleted
- **Protected paths**: System directories and critical user files are protected
- **File type checks**: System files (.app, .framework, etc.) cannot be deleted
- **Explicit confirmation**: You must type "DELETE" to confirm deletion
- **Preview**: All files to be deleted are shown before confirmation

## Project Structure

```
Mac Cleanup/
├── Mac Cleanup/
│   ├── Models/
│   │   ├── FileItem.swift       # Data model for files
│   │   └── ScanResult.swift     # Scan results container
│   ├── Views/
│   │   ├── MainView.swift       # Main application UI
│   │   ├── ScanResultsView.swift # File list view
│   │   └── ConfirmationView.swift # Deletion confirmation dialog
│   ├── ViewModels/
│   │   └── CleanupViewModel.swift # Business logic
│   ├── Utilities/
│   │   ├── SafetyManager.swift  # Safety validation
│   │   └── Scanner.swift        # File scanning logic
│   ├── Mac_CleanupApp.swift     # App entry point
│   └── Info.plist              # App configuration
└── README.md
```

## License

MIT License

## Disclaimer

This app is designed to be safe, but you are responsible for the files you choose to delete. Always review the list of files before confirming deletion.
