//
//  ExcludedApps.swift
//  QAKey
//  Copyright © 2027 TLBQA. GPL-3.0, with the attribution terms in NOTICE-QAKey.md.
//

import SwiftUI
import UniformTypeIdentifiers

struct ExcludedApp: Identifiable {
    /// Bundle identifier, or the path of an app without one.
    let id: String
    let name: String
    let icon: NSImage

    init(id: String) {
        self.id = id
        let path = id.hasPrefix("/") ? id : NSWorkspace.shared.urlForApplication(withBundleIdentifier: id)?.path
        if let path, FileManager.default.fileExists(atPath: path) {
            let shown = FileManager.default.displayName(atPath: path)
            name = shown.hasSuffix(".app") ? String(shown.dropLast(4)) : shown
            icon = NSWorkspace.shared.icon(forFile: path)
        } else { // no longer on this Mac
            name = id
            icon = NSWorkspace.shared.icon(for: .applicationBundle)
        }
    }

    static func id(of url: URL) -> String { Bundle(url: url)?.bundleIdentifier ?? url.path }
}

struct ExcludedAppsSection: View {
    @EnvironmentObject private var model: SettingsModel

    var body: some View {
        let apps = model.excludedApps
        Section {
            if apps.isEmpty {
                Text("Chưa loại trừ ứng dụng nào.").foregroundStyle(.secondary).frame(maxWidth: .infinity).padding(.vertical, 8)
            }
            ForEach(apps) { app in
                LabeledContent {
                    Button { model.include(app.id) } label: { Image(systemName: "minus.circle") }
                        .buttonStyle(.borderless)
                        .help("Bỏ khỏi danh sách")
                        .accessibilityLabel("Bỏ \(app.name) khỏi danh sách")
                } label: {
                    HStack(spacing: 8) {
                        Image(nsImage: app.icon).resizable().frame(width: 24, height: 24)
                        Text(app.name)
                    }
                }
            }
        } header: {
            Text("Ứng dụng loại trừ")
            Text("QAKey tắt hẳn trong các ứng dụng này, kể cả phím tắt và gõ tắt.")
        } footer: {
            HStack {
                Spacer()
                Button("Thêm ứng dụng…", action: choose)
            }
            .padding(.top, 6)
        }
    }

    private func choose() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.application]
        panel.allowsMultipleSelection = true
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.message = "Chọn ứng dụng không dùng QAKey"
        panel.prompt = "Loại trừ"
        if panel.runModal() == .OK { model.exclude(panel.urls.map(ExcludedApp.id(of:))) }
    }
}
