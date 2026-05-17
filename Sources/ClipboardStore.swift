import AppKit
import Combine
import Foundation
import UserNotifications

@MainActor
final class ClipboardStore: ObservableObject {
    static let shared = ClipboardStore()

    @Published private(set) var items: [ClipboardItem] = []
    @Published var selectedID: ClipboardItem.ID?
    @Published var searchText = ""
    @Published var lastMessage = ""

    private let fileManager = FileManager.default
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    private init() {
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        decoder.dateDecodingStrategy = .iso8601
        load()
    }

    var filteredItems: [ClipboardItem] {
        let sorted = items.sorted { $0.createdAt > $1.createdAt }
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        guard !query.isEmpty else {
            return sorted
        }

        return sorted.filter { item in
            item.title.lowercased().contains(query)
                || item.text.lowercased().contains(query)
                || item.note.lowercased().contains(query)
                || item.subtitle.lowercased().contains(query)
        }
    }

    var selectedItem: ClipboardItem? {
        guard let selectedID else {
            return filteredItems.first
        }

        return items.first { $0.id == selectedID }
    }

    func selectFirstIfNeeded() {
        if selectedID == nil {
            selectedID = filteredItems.first?.id
        }
    }

    func saveClipboard() {
        do {
            try ensureFolders()

            let pasteboard = NSPasteboard.general
            let clipboardText = pasteboard.string(forType: .string) ?? ""
            let trimmedText = clipboardText.trimmingCharacters(in: .whitespacesAndNewlines)
            let clipboardImage = NSImage(pasteboard: pasteboard)

            guard !trimmedText.isEmpty || clipboardImage != nil else {
                lastMessage = "剪贴板没有文字、链接或图片"
                NSSound.beep()
                return
            }

            let id = UUID()
            let now = Date()
            var imageFileName: String?
            var kind: ClipboardItemKind = .text

            if let clipboardImage {
                imageFileName = "\(id.uuidString).jpg"
                try saveJPEG(image: clipboardImage, fileName: imageFileName!)
                kind = .image
            }

            let item = ClipboardItem(
                id: id,
                createdAt: now,
                kind: kind,
                title: makeTitle(text: trimmedText, kind: kind, date: now),
                text: clipboardText,
                imageFileName: imageFileName,
                note: ""
            )

            items.append(item)
            selectedID = item.id
            try save()
            lastMessage = kind == .image ? "已保存图片" : "已保存文字"
            notify(title: "已保存剪贴板", message: item.title)
        } catch {
            lastMessage = "保存失败：\(error.localizedDescription)"
            notify(title: "保存失败", message: error.localizedDescription)
        }
    }

    func update(_ item: ClipboardItem) {
        guard let index = items.firstIndex(where: { $0.id == item.id }) else {
            return
        }

        items[index] = item
        try? save()
    }

    func deleteSelected() {
        guard let selectedID,
              let item = items.first(where: { $0.id == selectedID }) else {
            return
        }

        if let imageFileName = item.imageFileName {
            try? fileManager.removeItem(at: imagesURL.appendingPathComponent(imageFileName))
        }

        items.removeAll { $0.id == selectedID }
        self.selectedID = filteredItems.first?.id
        try? save()
    }

    func copySelectedBackToClipboard() {
        guard let item = selectedItem else {
            return
        }

        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()

        if item.kind == .image,
           let image = image(for: item) {
            pasteboard.writeObjects([image])
        } else {
            pasteboard.setString(item.text, forType: .string)
        }

        lastMessage = "已复制回剪贴板"
    }

    func image(for item: ClipboardItem) -> NSImage? {
        guard let imageFileName = item.imageFileName else {
            return nil
        }

        return NSImage(contentsOf: imagesURL.appendingPathComponent(imageFileName))
    }

    private func load() {
        do {
            guard fileManager.fileExists(atPath: databaseURL.path) else {
                items = []
                return
            }

            let data = try Data(contentsOf: databaseURL)
            items = try decoder.decode([ClipboardItem].self, from: data)
            selectedID = items.sorted { $0.createdAt > $1.createdAt }.first?.id
        } catch {
            items = []
            lastMessage = "读取记录失败：\(error.localizedDescription)"
        }
    }

    private func save() throws {
        try ensureFolders()
        let data = try encoder.encode(items)
        try data.write(to: databaseURL, options: .atomic)
    }

    private func ensureFolders() throws {
        try fileManager.createDirectory(at: appSupportURL, withIntermediateDirectories: true)
        try fileManager.createDirectory(at: imagesURL, withIntermediateDirectories: true)
    }

    private func saveJPEG(image: NSImage, fileName: String) throws {
        guard let tiffData = image.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiffData),
              let jpgData = bitmap.representation(using: .jpeg, properties: [.compressionFactor: 0.9]) else {
            throw ClipboardStoreError.imageConversionFailed
        }

        try jpgData.write(to: imagesURL.appendingPathComponent(fileName), options: .atomic)
    }

    private func makeTitle(text: String, kind: ClipboardItemKind, date: Date) -> String {
        if !text.isEmpty {
            let firstLine = text.components(separatedBy: .newlines).first ?? text
            let cleaned = firstLine.trimmingCharacters(in: .whitespacesAndNewlines)
            if cleaned.count > 42 {
                return String(cleaned.prefix(42)) + "..."
            }
            return cleaned
        }

        let formatter = DateFormatter()
        formatter.dateFormat = "MM-dd HH:mm"
        return kind == .image ? "图片 \(formatter.string(from: date))" : "文字 \(formatter.string(from: date))"
    }

    private func notify(title: String, message: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = message
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: content,
            trigger: nil
        )

        UNUserNotificationCenter.current().add(request)
    }

    private var appSupportURL: URL {
        let base = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        return base.appendingPathComponent("ClipboardJournal", isDirectory: true)
    }

    private var imagesURL: URL {
        appSupportURL.appendingPathComponent("Images", isDirectory: true)
    }

    private var databaseURL: URL {
        appSupportURL.appendingPathComponent("items.json")
    }
}

enum ClipboardStoreError: LocalizedError {
    case imageConversionFailed

    var errorDescription: String? {
        switch self {
        case .imageConversionFailed:
            return "无法把剪贴板图片转换成 JPG。"
        }
    }
}
