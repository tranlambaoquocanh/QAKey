//
//  MacrosPane.swift
//  QAKey
//  Copyright © 2027 TLBQA. GPL-3.0, with the attribution terms in NOTICE-QAKey.md.
//

import SwiftUI
import UniformTypeIdentifiers

struct MacrosPane: View {
    @EnvironmentObject private var model: SettingsModel
    @Local private var editing: MacroEditor.Subject?
    @Local private var importing: URL?

    var body: some View {
        let macros = model.macros
        Form {
            Section {
                Option("Dùng gõ tắt", "UseMacro", "Gõ từ viết tắt rồi nhấn phím cách để thay bằng cả câu.")
                Group {
                    Option("Dùng cả khi đang gõ tiếng Anh", "UseMacroInEnglishMode")
                    Option("Viết hoa theo từ viết tắt", "vAutoCapsMacro", "Ví dụ: “vn” → “việt nam”, “VN” → “VIỆT NAM”.")
                }
                .disabled(!model.bool("UseMacro").wrappedValue)
            }
            Section {
                if macros.isEmpty {
                    Text("Chưa có từ gõ tắt nào.").foregroundStyle(.secondary).frame(maxWidth: .infinity).padding(.vertical, 8)
                }
                ForEach(macros) { macro in
                    LabeledContent {
                        HStack {
                            Text(macro.content).lineLimit(1).truncationMode(.tail)
                            Menu {
                                Button("Sửa…") { editing = .init(macro: macro) }
                                Button("Xoá", role: .destructive) { QABridge.deleteMacro(macro.name); model.refresh() }
                            } label: { Image(systemName: "ellipsis.circle") }
                            .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
                            .accessibilityLabel("Tuỳ chọn cho \(macro.name)")
                        }
                    } label: {
                        Text(macro.name).fontWeight(.medium)
                    }
                    .contentShape(Rectangle())
                    .onTapGesture(count: 2) { editing = .init(macro: macro) }
                }
            } header: {
                Text("Danh sách")
            } footer: {
                HStack {
                    Spacer()
                    Button("Nhập…", action: chooseImport)
                    Button("Xuất…", action: export).disabled(macros.isEmpty)
                    Button("Thêm…") { editing = .init(macro: nil) }
                }
                .padding(.top, 6)
            }
        }
        .sheet(item: $editing) { MacroEditor(subject: $0) }
        .confirmationDialog("Giữ lại danh sách đang có?", isPresented: Binding { importing != nil } set: { if !$0 { importing = nil } }, presenting: importing) { url in
            Button("Giữ và thêm vào") { load(url, keep: true) }
            Button("Thay toàn bộ", role: .destructive) { load(url, keep: false) }
            Button("Huỷ", role: .cancel) {}
        }
    }

    private func load(_ url: URL, keep: Bool) {
        QABridge.importMacros(url.path, keepCurrent: keep)
        model.refresh()
    }

    private func chooseImport() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.plainText]
        panel.message = "Chọn file gõ tắt"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        if model.macros.isEmpty { load(url, keep: true) } else { importing = url }
    }

    private func export() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.plainText]
        panel.nameFieldStringValue = "QAKey - Gõ tắt"
        if panel.runModal() == .OK, let url = panel.url { QABridge.exportMacros(url.path) }
    }
}

struct MacroEditor: View {
    struct Subject: Identifiable {
        let id = UUID()
        let macro: Macro?
    }

    let subject: Subject
    @Environment(\.dismiss) private var dismiss
    @Local private var name = ""
    @Local private var content = ""

    private var trimmed: String { name.trimmingCharacters(in: .whitespaces) }
    private var overwrites: Bool { trimmed != subject.macro?.name && !trimmed.isEmpty && QABridge.hasMacro(trimmed) }

    var body: some View {
        VStack(spacing: 0) {
            Form {
                Section(subject.macro == nil ? "Từ gõ tắt mới" : "Sửa từ gõ tắt") {
                    TextField("Viết tắt", text: $name, prompt: Text("vn"))
                    TextField("Thay bằng", text: $content, prompt: Text("Việt Nam"))
                }
            }
            .formStyle(.grouped)
            HStack {
                if overwrites { Text("“\(trimmed)” đã có và sẽ được thay.").font(.callout).foregroundStyle(.secondary) }
                Spacer()
                Button("Huỷ", role: .cancel) { dismiss() }.keyboardShortcut(.cancelAction)
                Button("Lưu") {
                    QABridge.setMacro(trimmed, content: content, replacing: subject.macro?.name)
                    SettingsModel.shared.refresh()
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(trimmed.isEmpty || content.isEmpty)
            }
            .padding([.horizontal, .bottom], 20)
        }
        .frame(width: 420)
        .fixedSize(horizontal: false, vertical: true)
        .onAppear { name = subject.macro?.name ?? ""; content = subject.macro?.content ?? "" }
    }
}
