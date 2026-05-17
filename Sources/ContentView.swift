import AppKit
import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var store: ClipboardStore

    var body: some View {
        NavigationSplitView {
            SidebarView()
                .navigationSplitViewColumnWidth(min: 280, ideal: 320)
        } detail: {
            DetailView()
        }
        .toolbar {
            ToolbarItemGroup {
                Button {
                    store.saveClipboard()
                } label: {
                    Label("保存剪贴板", systemImage: "plus.square.on.square")
                }

                Button {
                    store.copySelectedBackToClipboard()
                } label: {
                    Label("复制回剪贴板", systemImage: "doc.on.doc")
                }
                .disabled(store.selectedItem == nil)

                Button(role: .destructive) {
                    store.deleteSelected()
                } label: {
                    Label("删除", systemImage: "trash")
                }
                .disabled(store.selectedItem == nil)
            }
        }
    }
}

private struct SidebarView: View {
    @EnvironmentObject private var store: ClipboardStore

    var body: some View {
        VStack(spacing: 0) {
            SearchField(text: $store.searchText)
                .padding(12)

            List(selection: $store.selectedID) {
                ForEach(store.filteredItems) { item in
                    ClipboardRow(item: item)
                        .tag(item.id)
                }
            }
            .listStyle(.sidebar)

            HStack {
                Text("\(store.filteredItems.count) 条记录")
                    .foregroundStyle(.secondary)
                Spacer()
                if !store.lastMessage.isEmpty {
                    Text(store.lastMessage)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            .font(.caption)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
        }
    }
}

private struct ClipboardRow: View {
    let item: ClipboardItem

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: item.kind == .image ? "photo" : "doc.text")
                .font(.title3)
                .foregroundStyle(item.kind == .image ? Color.accentColor : Color.secondary)
                .frame(width: 24)

            VStack(alignment: .leading, spacing: 3) {
                Text(item.title)
                    .font(.headline)
                    .lineLimit(1)
                Text(item.preview)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                Text(item.subtitle)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.vertical, 5)
    }
}

private struct DetailView: View {
    @EnvironmentObject private var store: ClipboardStore

    var body: some View {
        Group {
            if let item = store.selectedItem {
                EditableItemView(item: item)
                    .id(item.id)
            } else {
                ContentUnavailableView(
                    "还没有记录",
                    systemImage: "doc.on.clipboard",
                    description: Text("点击菜单栏图标或工具栏按钮保存当前剪贴板。")
                )
            }
        }
    }
}

private struct EditableItemView: View {
    @EnvironmentObject private var store: ClipboardStore
    @State private var draft: ClipboardItem

    init(item: ClipboardItem) {
        _draft = State(initialValue: item)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 5) {
                        TextField("标题", text: $draft.title)
                            .font(.largeTitle.bold())
                            .textFieldStyle(.plain)
                        Text(draft.subtitle)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Label(draft.kind == .image ? "图片" : "文字", systemImage: draft.kind == .image ? "photo" : "doc.text")
                        .foregroundStyle(.secondary)
                }

                if draft.kind == .image,
                   let image = store.image(for: draft) {
                    Image(nsImage: image)
                        .resizable()
                        .scaledToFit()
                        .frame(maxHeight: 360)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .overlay {
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(.quaternary, lineWidth: 1)
                        }
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("内容")
                        .font(.headline)
                    TextEditor(text: $draft.text)
                        .font(.body)
                        .frame(minHeight: 160)
                        .padding(8)
                        .background(Color(nsColor: .textBackgroundColor))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .overlay {
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(.quaternary, lineWidth: 1)
                        }
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("备注")
                        .font(.headline)
                    TextEditor(text: $draft.note)
                        .frame(minHeight: 100)
                        .padding(8)
                        .background(Color(nsColor: .textBackgroundColor))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .overlay {
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(.quaternary, lineWidth: 1)
                        }
                }
            }
            .padding(24)
        }
        .onChange(of: draft) { _, newValue in
            store.update(newValue)
        }
    }
}

private struct SearchField: NSViewRepresentable {
    @Binding var text: String

    func makeNSView(context: Context) -> NSSearchField {
        let field = NSSearchField()
        field.placeholderString = "搜索记录"
        field.target = context.coordinator
        field.action = #selector(Coordinator.changed(_:))
        return field
    }

    func updateNSView(_ nsView: NSSearchField, context: Context) {
        if nsView.stringValue != text {
            nsView.stringValue = text
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(text: $text)
    }

    final class Coordinator: NSObject {
        @Binding private var text: String

        init(text: Binding<String>) {
            _text = text
        }

        @objc func changed(_ sender: NSSearchField) {
            text = sender.stringValue
        }
    }
}
