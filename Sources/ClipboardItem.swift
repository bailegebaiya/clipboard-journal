import Foundation

enum ClipboardItemKind: String, Codable, CaseIterable {
    case text
    case image
}

struct ClipboardItem: Identifiable, Codable, Hashable {
    var id: UUID
    var createdAt: Date
    var kind: ClipboardItemKind
    var title: String
    var text: String
    var imageFileName: String?
    var note: String

    var subtitle: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm"
        return formatter.string(from: createdAt)
    }

    var preview: String {
        if !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return text
                .replacingOccurrences(of: "\n", with: " ")
                .trimmingCharacters(in: .whitespacesAndNewlines)
        }

        if kind == .image {
            return "图片记录"
        }

        return "空白记录"
    }
}
