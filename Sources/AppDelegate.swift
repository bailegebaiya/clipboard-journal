import AppKit
import UserNotifications

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem?

    func applicationDidFinishLaunching(_ notification: Notification) {
        configureStatusItem()
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showLibraryWindow()
        return true
    }

    private func configureStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem = item

        guard let button = item.button else {
            return
        }

        if let image = NSImage(systemSymbolName: "doc.on.clipboard", accessibilityDescription: "保存剪贴板") {
            image.isTemplate = true
            button.image = image
        } else {
            button.title = "剪"
        }

        button.toolTip = "点击保存当前剪贴板"
        button.target = self
        button.action = #selector(saveClipboardFromMenuBar)
    }

    @objc private func saveClipboardFromMenuBar() {
        Task { @MainActor in
            ClipboardStore.shared.saveClipboard()
        }
    }

    private func showLibraryWindow() {
        NSApp.activate(ignoringOtherApps: true)

        if let window = NSApp.windows.first(where: { $0.identifier?.rawValue == "clipboard-journal-main" }) {
            window.makeKeyAndOrderFront(nil)
            return
        }

        NSApp.sendAction(#selector(NSWindowController.showWindow(_:)), to: nil, from: nil)
    }
}
