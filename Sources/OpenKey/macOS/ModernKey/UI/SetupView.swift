//
//  SetupView.swift
//  QAKey
//  Copyright © 2027 TLBQA. GPL-3.0, with the attribution terms in NOTICE-QAKey.md.
//

import SwiftUI

/// First launch: asks for the Accessibility permission and carries on by itself once it is given.
struct SetupView: View {
    @ObservedObject private var model = SettingsModel.shared
    var forcedReady: Bool?
    @Local private var sample = ""

    private var ready: Bool { forcedReady ?? QABridge.isRunning() }

    var body: some View {
        VStack(spacing: 16) {
            Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 88, height: 88)
            if ready { done } else { ask }
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .padding(EdgeInsets(top: 4, leading: 40, bottom: 28, trailing: 40))
        .frame(width: 460)
    }

    @ViewBuilder private var ask: some View {
        Text("Cho phép QAKey gõ tiếng Việt").font(.title2.bold())
        Text("QAKey cần quyền Trợ năng để đổi phím bạn gõ thành chữ có dấu. Những gì bạn gõ chỉ được xử lý trên máy này.")
            .foregroundStyle(.secondary)
        VStack(alignment: .leading, spacing: 12) {
            step(1, "Bấm Mở Cài đặt Trợ năng.")
            step(2, "Bật công tắc bên cạnh QAKey.")
            HStack(spacing: 10) {
                Image(systemName: "questionmark.circle.fill").foregroundStyle(.secondary)
                Text("Không thấy QAKey, hoặc đã bật mà vẫn chờ? Xoá QAKey cũ bằng nút –, rồi kéo biểu tượng bên phải vào danh sách.")
                    .font(.callout).foregroundStyle(.secondary)
                Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 36, height: 36)
                    .onDrag { NSItemProvider(contentsOf: Bundle.main.bundleURL) ?? NSItemProvider() }
                    .accessibilityLabel("Kéo QAKey vào danh sách Trợ năng")
            }
        }
        .multilineTextAlignment(.leading)
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        Button { QABridge.openAccessibilitySettings() } label: { Text("Mở Cài đặt Trợ năng").frame(maxWidth: .infinity) }
            .controlSize(.large).buttonStyle(.borderedProminent)
        if QABridge.isTrusted() && forcedReady == nil {
            Button("Đã có quyền nhưng chưa chạy? Mở lại QAKey") { QABridge.relaunch() }.buttonStyle(.link)
        } else {
            HStack(spacing: 6) {
                ProgressView().controlSize(.small)
                Text("Đang chờ cấp quyền…").foregroundStyle(.secondary)
            }
        }
    }

    @ViewBuilder private var done: some View {
        Text("QAKey đã sẵn sàng").font(.title2.bold())
        Text("QAKey nằm trên thanh menu. Thử gõ “tieengs vieetj” vào ô bên dưới.").foregroundStyle(.secondary)
        TextField("Gõ thử", text: $sample, prompt: Text("tiếng việt")).textFieldStyle(.roundedBorder).labelsHidden().controlSize(.large)
        HStack {
            Button { QASettings.closeSetup(); QASettings.show("general") } label: { Text("Cài đặt…").frame(maxWidth: .infinity) }
            Button { QASettings.closeSetup() } label: { Text("Xong").frame(maxWidth: .infinity) }.buttonStyle(.borderedProminent)
        }
        .controlSize(.large)
    }

    private func step(_ number: Int, _ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Image(systemName: "\(number).circle.fill").foregroundStyle(.tint)
            Text(text)
        }
    }
}
