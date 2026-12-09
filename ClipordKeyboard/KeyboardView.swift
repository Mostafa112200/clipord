import SwiftUI
import UIKit

struct KeyboardActions {
    var insert: (String) -> Void
    var deleteBackward: () -> Void
    var nextKeyboard: () -> Void
}

struct KeyboardRootView: View {
    @ObservedObject var store: ClipboardStore
    let actions: KeyboardActions
    let fullAccessCheck: () -> Bool

    @State private var toast: String?

    private var hasFullAccess: Bool {
        fullAccessCheck()
    }

    var body: some View {
        VStack(spacing: 6) {
            header
            if store.items.isEmpty {
                emptyState
            } else {
                clipList
            }
            toolbar
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground))
        .overlay(alignment: .bottom) {
            toastView
        }
        .onAppear {
            store.reload()
        }
    }

    private var header: some View {
        HStack(spacing: 6) {
            Image(systemName: "doc.on.clipboard")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.accentColor)

            Text("Clipord")
                .font(.caption.weight(.semibold))

            Spacer()

            if !hasFullAccess {
                Text("Allow Full Access to capture")
                    .font(.caption2)
                    .foregroundColor(.orange)
                    .lineLimit(1)
            }

            Button {
                captureClipboard()
            } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 12, weight: .semibold))
                    .frame(width: 30, height: 24)
            }
            .buttonStyle(.borderless)
        }
        .frame(height: 24)
    }

    private var clipList: some View {
        ScrollView {
            LazyVStack(spacing: 5) {
                ForEach(store.items.prefix(60)) { item in
                    row(for: item)
                }
            }
        }
        .frame(maxHeight: 186)
    }

    private var emptyState: some View {
        VStack(spacing: 5) {
            Text("No clips yet")
                .font(.footnote.weight(.semibold))
            Text("Copy text anywhere, then tap \u{21BB} to capture it.")
                .font(.caption2)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: 186)
    }

    private func row(for item: ClipItem) -> some View {
        HStack(spacing: 6) {
            Image(systemName: item.kind.icon)
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(.accentColor)
                .frame(width: 22)

            Button {
                actions.insert(item.text)
            } label: {
                Text(item.preview)
                    .font(.footnote)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Button {
                store.togglePin(item)
            } label: {
                Image(systemName: item.isPinned ? "pin.fill" : "pin")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(item.isPinned ? .orange : .secondary)
                    .frame(width: 26, height: 26)
            }
            .buttonStyle(.plain)

            Button {
                UIPasteboard.general.string = item.text
                showToast("Copied")
            } label: {
                Image(systemName: "doc.on.doc")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(.secondary)
                    .frame(width: 26, height: 26)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(
            Color(.secondarySystemBackground),
            in: RoundedRectangle(cornerRadius: 9, style: .continuous)
        )
        .contextMenu {
            Button {
                actions.insert(item.text)
            } label: {
                Label("Insert", systemImage: "text.insert")
            }
            Button {
                UIPasteboard.general.string = item.text
                showToast("Copied")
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

    private var toolbar: some View {
        HStack(spacing: 7) {
            keyButton(action: { actions.nextKeyboard() }) {
                Image(systemName: "globe")
                    .font(.system(size: 16, weight: .regular))
            }
            .frame(width: 46)

            keyButton(action: { actions.insert(" ") }) {
                Text("space")
                    .font(.footnote)
            }
            .frame(maxWidth: .infinity)

            keyButton(action: { actions.insert("\n") }) {
                Image(systemName: "return")
                    .font(.system(size: 16, weight: .regular))
            }
            .frame(width: 46)

            keyButton(action: { actions.deleteBackward() }) {
                Image(systemName: "delete.left")
                    .font(.system(size: 16, weight: .regular))
            }
            .frame(width: 46)
        }
        .frame(height: 38)
    }

    private func keyButton<Label: View>(
        action: @escaping () -> Void,
        @ViewBuilder label: () -> Label
    ) -> some View {
        Button(action: action) {
            label()
                .foregroundColor(.primary)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .buttonStyle(KeyButtonStyle())
    }

    @ViewBuilder
    private var toastView: some View {
        if let toast {
            Text(toast)
                .font(.caption2.weight(.semibold))
                .foregroundColor(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color.black.opacity(0.75), in: Capsule())
                .padding(.bottom, 52)
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .allowsHitTesting(false)
        }
    }

    private func captureClipboard() {
        guard hasFullAccess else {
            showToast("Enable Full Access in Settings")
            return
        }
        guard let text = UIPasteboard.general.string?
            .trimmingCharacters(in: .whitespacesAndNewlines),
            !text.isEmpty else {
            showToast("Clipboard is empty")
            return
        }
        store.add(text)
        showToast("Captured")
    }

    private func showToast(_ message: String) {
        withAnimation(.easeOut(duration: 0.2)) {
            toast = message
        }
        Task {
            try? await Task.sleep(nanoseconds: 1_400_000_000)
            withAnimation(.easeOut(duration: 0.2)) {
                toast = nil
            }
        }
    }
}

struct KeyButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
            .opacity(configuration.isPressed ? 0.5 : 1)
    }
}
