import SwiftUI

@main
struct ClipordApp: App {
    @StateObject private var store = ClipboardStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
        }
    }
}
