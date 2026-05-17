import AppKit
import SwiftUI

@main
struct ClipboardJournalApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var store = ClipboardStore.shared

    var body: some Scene {
        WindowGroup("剪贴板记录") {
            ContentView()
                .environmentObject(store)
                .frame(minWidth: 940, minHeight: 620)
                .background(WindowAccessor())
                .onAppear {
                    store.selectFirstIfNeeded()
                }
        }
        .commands {
            CommandGroup(after: .newItem) {
                Button("保存当前剪贴板") {
                    store.saveClipboard()
                }
                .keyboardShortcut("s", modifiers: [.command, .shift])
            }
        }
    }
}

private struct WindowAccessor: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        DispatchQueue.main.async {
            view.window?.identifier = NSUserInterfaceItemIdentifier("clipboard-journal-main")
            view.window?.isReleasedWhenClosed = false
        }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {}
}
