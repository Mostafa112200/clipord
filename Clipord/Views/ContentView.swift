import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var store: ClipboardStore
    @Environment(\.scenePhase) private var scenePhase

    @State private var searchText = ""
    @State private var showSettings = false
    @State private var toast: String?

    private var results: [ClipItem] {
        store.filtered(searchText)
    }

    var body: some View {
        NavigationStack {
            content
                .navigationTitle("Clipord")
                .toolbar {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button {
                            showSettings = true
                        } label: {
                            Image(systemName: "gearshape")
                        }
                    }
                }
                .searchable(text: $searchText, prompt: "Search clips")
                .sheet(isPresented: $showSettings) {
                    SettingsView()
                        .environmentObject(store)
                }
                .safeAreaInset(edge: .bottom) {
                    if !store.items.isEmpty {
                        bottomBar
                    }
                }
                .overlay(alignment: .bottom) {
                    toastView
                }
                .onChange(of: scenePhase) { phase in
                    guard phase == .active else { return }
                    store.reload()
                    if store.autoCapture {
                        store.capturePasteboardIfChanged()
                    }
                }
        }
    }

    @ViewBuilder
    private var content: some View {
        if store.items.isEmpty {
            EmptyStateView()
        } else {
            List {
                let pinned = results.filter(\.isPinned)
                let history = results.filter { !$0.isPinned }

                if results.isEmpty {
                    Text("No clips match \u{201C}\(searchText)\u{201D}.")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                }

                if !pinned.isEmpty {
                    Section("Pinned") {
                        ForEach(pinned) { item in
                            row(for: item)
                        }
                    }
                }

                if !history.isEmpty {
                    Section("History") {
                        ForEach(history) { item in
                            row(for: item)
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
        }
    }

    private func row(for item: ClipItem) -> some View {
        Button {
            store.copy(item)
            showToast("Copied to clipboard")
        } label: {
            ClipRow(item: item)
        }
        .buttonStyle(.plain)
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button(role: .destructive) {
                store.delete(item)
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
        .swipeActions(edge: .leading, allowsFullSwipe: true) {
            Button {
                store.togglePin(item)
            } label: {
                Label(item.isPinned ? "Unpin" : "Pin",
                      systemImage: item.isPinned ? "pin.fill" : "pin")
            }
            .tint(.orange)
        }
        .contextMenu {
            Button {
                store.copy(item)
            } label: {
                Label("Copy", systemImage: "doc.on.doc")
            }
            Button {
                store.togglePin(item)
            } label: {
                Label(item.isPinned ? "Unpin" : "Pin",
                      systemImage: item.isPinned ? "pin.fill" : "pin")
            }
            Button(role: .destructive) {
                store.delete(item)
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
    }

    private var bottomBar: some View {
        PasteButton(payloadType: String.self) { strings in
            guard let text = strings.first else { return }
            store.add(text)
            showToast("Saved clip")
        }
        .labelStyle(.titleAndIcon)
        .buttonBorderShape(.capsule)
        .controlSize(.large)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity)
        .background(.bar)
    }

    @ViewBuilder
    private var toastView: some View {
        if let toast {
            Text(toast)
                .font(.footnote.weight(.semibold))
                .foregroundColor(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(Color.black.opacity(0.75), in: Capsule())
                .padding(.bottom, 84)
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .allowsHitTesting(false)
        }
    }

    private func showToast(_ message: String) {
        withAnimation(.easeOut(duration: 0.25)) {
            toast = message
        }
        Task {
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            withAnimation(.easeOut(duration: 0.25)) {
                toast = nil
            }
        }
    }
}

struct ClipRow: View {
    let item: ClipItem

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: item.kind.icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(.accentColor)
                .frame(width: 34, height: 34)
                .background(
                    Color.accentColor.opacity(0.12),
                    in: RoundedRectangle(cornerRadius: 9, style: .continuous)
                )

            VStack(alignment: .leading, spacing: 4) {
                Text(item.preview)
                    .font(.subheadline)
                    .foregroundColor(.primary)
                    .lineLimit(2)

                HStack(spacing: 6) {
                    Text(item.date, format: .relative(presentation: .named))
                    if item.isPinned {
                        Image(systemName: "pin.fill")
                            .foregroundColor(.orange)
                    }
                }
                .font(.caption2)
                .foregroundColor(.secondary)
            }

            Spacer(minLength: 0)
        }
        .padding(.vertical, 2)
        .contentShape(Rectangle())
    }
}

struct EmptyStateView: View {
    @EnvironmentObject private var store: ClipboardStore

    var body: some View {
        VStack(spacing: 16) {
            Spacer()

            Image(systemName: "doc.on.clipboard")
                .font(.system(size: 56, weight: .light))
                .foregroundColor(.accentColor)

            Text("No clips yet")
                .font(.title2.bold())

            Text("Copy anything, then open Clipord and it will remember it. Or paste directly with the button below.")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 36)

            PasteButton(payloadType: String.self) { strings in
                guard let text = strings.first else { return }
                store.add(text)
            }
            .buttonBorderShape(.capsule)
            .controlSize(.large)
            .padding(.top, 8)

            Spacer()
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemGroupedBackground))
    }
}
