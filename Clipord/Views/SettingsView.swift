import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: ClipboardStore
    @Environment(\.dismiss) private var dismiss

    @State private var confirmClear = false

    private var appVersion: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "1.1"
        let build = info?["CFBundleVersion"] as? String ?? "2"
        return "\(short) (\(build))"
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Auto-capture on open", isOn: $store.autoCapture)
                } header: {
                    Text("Capture")
                } footer: {
                    Text("When enabled, Clipord reads the clipboard only after its content changes. iOS may ask for paste permission. Disable this and use the Paste button instead.")
                }

                Section("History") {
                    Picker("Max saved clips", selection: $store.maxItems) {
                        ForEach([50, 100, 200, 500], id: \.self) { value in
                            Text("\(value)").tag(value)
                        }
                    }

                    Button(role: .destructive) {
                        confirmClear = true
                    } label: {
                        Text("Clear history")
                    }
                }

                Section {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Clipord Keyboard")
                            .font(.headline)
                        Text("Open Settings → General → Keyboard → Keyboards → Add New Keyboard → Clipord Keyboard.")
                        Text("Then tap Clipord Keyboard and turn on Allow Full Access so it can capture the clipboard.")
                    }
                    .font(.footnote)
                } header: {
                    Text("Use from any app")
                } footer: {
                    Text(ClipStorage.isShared
                         ? "The keyboard shares this history with the app."
                         : "History is shared with the keyboard only when the app is signed with an App Group-enabled certificate; otherwise the keyboard keeps its own history.")
                }

                Section("About") {
                    LabeledContent("Version", value: appVersion)
                    LabeledContent("Stored clips", value: "\(store.items.count)")
                    LabeledContent("Pinned", value: "\(store.items.filter(\.isPinned).count)")
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .confirmationDialog("Clear history?", isPresented: $confirmClear, titleVisibility: .visible) {
                Button("Clear all except pinned", role: .destructive) {
                    store.clearHistory(keepPinned: true)
                }
                Button("Delete everything", role: .destructive) {
                    store.clearHistory(keepPinned: false)
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This cannot be undone.")
            }
        }
    }
}
