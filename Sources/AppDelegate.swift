import AppKit
import UserNotifications

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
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
        button.action = #selector(statusItemClicked)
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
    }

    @objc private func statusItemClicked() {
        if NSApp.currentEvent?.type == .rightMouseUp {
            showStatusMenu()
        } else {
            saveClipboardFromMenuBar()
        }
    }

    @objc private func saveClipboardFromMenuBar() {
        Task { @MainActor in
            ClipboardStore.shared.saveClipboard()
        }
    }

    @objc private func openLibraryFromMenu() {
        showLibraryWindow()
    }

    @objc private func quitFromMenu() {
        NSApp.terminate(nil)
    }

    private func showStatusMenu() {
        let menu = NSMenu()
        let openItem = NSMenuItem(title: "打开记录", action: #selector(openLibraryFromMenu), keyEquivalent: "")
        let saveItem = NSMenuItem(title: "保存当前剪贴板", action: #selector(saveClipboardFromMenuBar), keyEquivalent: "")
        let quitItem = NSMenuItem(title: "退出", action: #selector(quitFromMenu), keyEquivalent: "")

        [openItem, saveItem, quitItem].forEach { item in
            item.target = self
        }

        menu.addItem(openItem)
        menu.addItem(saveItem)
        menu.addItem(.separator())
        menu.addItem(quitItem)

        statusItem?.menu = menu
        statusItem?.button?.performClick(nil)
        statusItem?.menu = nil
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
