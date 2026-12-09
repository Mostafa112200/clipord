import Foundation
import SwiftUI
import UIKit

@MainActor
final class ClipboardStore: ObservableObject {
    @Published private(set) var items: [ClipItem] = []

    @Published var autoCapture: Bool {
        didSet {
            UserDefaults.standard.set(autoCapture, forKey: Keys.autoCapture)
        }
    }

    @Published var maxItems: Int {
        didSet {
            UserDefaults.standard.set(maxItems, forKey: Keys.maxItems)
            enforceLimit()
            save()
        }
    }

    private enum Keys {
        static let autoCapture = "clipord.autoCapture"
        static let maxItems = "clipord.maxItems"
        static let lastChangeCount = "clipord.lastChangeCount"
    }

    private let historyURL = ClipStorage.historyURL

    init() {
        autoCapture = UserDefaults.standard.object(forKey: Keys.autoCapture) as? Bool ?? true
        maxItems = UserDefaults.standard.object(forKey: Keys.maxItems) as? Int ?? 100
        load()
    }

    func reload() {
        load()
    }

    func filtered(_ query: String) -> [ClipItem] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return items }
        return items.filter { $0.text.localizedCaseInsensitiveContains(trimmed) }
    }

    func capturePasteboard() {
        readAndStore(changeCount: UIPasteboard.general.changeCount)
    }

    func capturePasteboardIfChanged() {
        let count = UIPasteboard.general.changeCount
        guard count != UserDefaults.standard.integer(forKey: Keys.lastChangeCount) else { return }
        readAndStore(changeCount: count)
    }

    private func readAndStore(changeCount: Int) {
        UserDefaults.standard.set(changeCount, forKey: Keys.lastChangeCount)
        guard let text = UIPasteboard.general.string?
            .trimmingCharacters(in: .whitespacesAndNewlines),
            !text.isEmpty else { return }
        add(text)
    }

    func add(_ text: String) {
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { return }

        if let index = items.firstIndex(where: { $0.text == value }) {
            var existing = items.remove(at: index)
            existing.date = Date()
            items.insert(existing, at: 0)
        } else {
            withAnimation(.easeOut(duration: 0.2)) {
                items.insert(ClipItem(text: value), at: 0)
            }
        }

        enforceLimit()
        save()
    }

    func copy(_ item: ClipItem) {
        UIPasteboard.general.string = item.text
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    func togglePin(_ item: ClipItem) {
        guard let index = items.firstIndex(where: { $0.id == item.id }) else { return }
        withAnimation(.easeOut(duration: 0.2)) {
            items[index].isPinned.toggle()
        }
        save()
    }

    func delete(_ item: ClipItem) {
        withAnimation(.easeOut(duration: 0.2)) {
            items.removeAll { $0.id == item.id }
        }
        save()
    }

    func clearHistory(keepPinned: Bool) {
        withAnimation(.easeOut(duration: 0.2)) {
            if keepPinned {
                items.removeAll { !$0.isPinned }
            } else {
                items.removeAll()
            }
        }
        save()
    }

    private func enforceLimit() {
        let limit = max(maxItems, 10)
        let overflow = items.filter { !$0.isPinned }
        guard overflow.count > limit else { return }
        let idsToRemove = Set(overflow.dropFirst(limit).map(\.id))
        items.removeAll { idsToRemove.contains($0.id) }
    }

    private func load() {
        guard let data = try? Data(contentsOf: historyURL),
              let decoded = try? JSONDecoder().decode([ClipItem].self, from: data) else {
            return
        }
        items = decoded
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(items) else { return }
        try? data.write(to: historyURL, options: .atomic)
    }
}
