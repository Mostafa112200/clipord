import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: ClipboardStore
    @Environment(\.dismiss) private var dismiss

    @State private var confirmClear = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Auto-capture on open", isOn: $store.autoCapture)
                } header: {
                    Text("Capture")
                } footer: {
                    Text("iOS shows a paste permission prompt whenever Clipord reads the clipboard. Disable this and use the Paste button instead.")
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

                Section("About") {
                    LabeledContent("Version", value: "1.0 (1)")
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
