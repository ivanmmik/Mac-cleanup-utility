import SwiftUI

@main
struct Mac_CleanupApp: App {
    var body: some Scene {
        WindowGroup {
            MainView()
        }
        .commands {
            CommandGroup(replacing: .newItem) { }
            
            CommandMenu("Scan") {
                Button("Start Scan") {
                    // Trigger scan via notification or shared state
                    NotificationCenter.default.post(name: .startScan, object: nil)
                }
                .keyboardShortcut("R", modifiers: .command)
                
                Button("Clear Results") {
                    NotificationCenter.default.post(name: .clearResults, object: nil)
                }
                .keyboardShortcut("K", modifiers: .command)
            }
        }
        .windowResizability(.contentSize)
    }
}

// Notification names for menu actions
extension Notification.Name {
    static let startScan = Notification.Name("startScan")
    static let clearResults = Notification.Name("clearResults")
}
