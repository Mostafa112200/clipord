import Foundation

enum ClipKind: String, Codable {
    case text, link, email, phone, color

    static func detect(_ value: String) -> ClipKind {
        let text = value.trimmingCharacters(in: .whitespacesAndNewlines)

        if let url = URL(string: text),
           let scheme = url.scheme?.lowercased(),
           ["http", "https"].contains(scheme),
           url.host != nil {
            return .link
        }

        if text.hasPrefix("#"),
           text.count == 7 || text.count == 9,
           text.dropFirst().allSatisfy(\.isHexDigit) {
            return .color
        }

        if text.contains("@"),
           !text.contains(" "),
           text.split(separator: "@").count == 2,
           text.contains(".") {
            return .email
        }

        if text.filter(\.isNumber).count >= 7,
           text.allSatisfy({ $0.isNumber || "+- ()".contains($0) }) {
            return .phone
        }

        return .text
    }

    var icon: String {
        switch self {
        case .text: return "text.alignleft"
        case .link: return "link"
        case .email: return "envelope"
        case .phone: return "phone"
        case .color: return "paintpalette"
        }
    }
}

struct ClipItem: Identifiable, Codable, Hashable {
    let id: UUID
    var text: String
    var date: Date
    var isPinned: Bool

    init(id: UUID = UUID(), text: String, date: Date = Date(), isPinned: Bool = false) {
        self.id = id
        self.text = text
        self.date = date
        self.isPinned = isPinned
    }

    var kind: ClipKind {
        ClipKind.detect(text)
    }

    var preview: String {
        text.replacingOccurrences(of: "\n", with: " ")
    }
}
