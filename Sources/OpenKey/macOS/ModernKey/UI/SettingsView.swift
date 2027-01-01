//
//  SettingsView.swift
//  QAKey
//  Copyright © 2027 TLBQA. GPL-3.0, with the attribution terms in NOTICE-QAKey.md.
//

import SwiftUI

struct PaneIcon: View {
    let pane: Pane
    var body: some View {
        let round = pane == .about // a full circle needs a little more room than the other symbols
        Image(systemName: pane.symbol)
            .resizable()
            .fontWeight(.bold)
            .scaledToFit()
            .frame(width: round ? 13 : 12, height: round ? 13 : 10) // about half of the tile, as in System Settings
            .foregroundStyle(.white)
            .frame(width: 20, height: 20)
            .background(pane.color.gradient, in: RoundedRectangle(cornerRadius: 5.5, style: .continuous))
    }
}

struct SettingsView: View {
    @ObservedObject private var model = SettingsModel.shared

    var body: some View {
        NavigationSplitView {
            List(Pane.allCases, selection: $model.pane) { pane in
                Label { Text(pane.title) } icon: { PaneIcon(pane: pane) }
            }
            .frame(minWidth: 180)
            .toolbar(removing: .sidebarToggle)
            .navigationSplitViewColumnWidth(min: 180, ideal: 200, max: 240)
        } detail: {
            Group {
                switch model.pane ?? .general {
                case .general: GeneralPane()
                case .typing: TypingPane()
                case .macros: MacrosPane()
                case .apps: AppsPane()
                case .convert: ConvertPane()
                case .about: AboutPane()
                }
            }
            .formStyle(.grouped)
            .navigationTitle((model.pane ?? .general).title)
        }
        .environmentObject(model)
    }
}

/// A switch with an optional line of explanation under its title.
struct Option: View {
    @EnvironmentObject private var model: SettingsModel
    let title: String, key: String
    var detail: String?

    init(_ title: String, _ key: String, _ detail: String? = nil) {
        (self.title, self.key, self.detail) = (title, key, detail)
    }

    var body: some View {
        Toggle(isOn: model.bool(key)) {
            Text(title)
            if let detail { Text(detail) }
        }
    }
}

struct Choice: View {
    let title: String, names: [String]
    @Binding var selection: Int
    var body: some View {
        Picker(title, selection: $selection) {
            ForEach(names.indices, id: \.self) { Text(names[$0]).tag($0) }
        }
    }
}

struct GeneralPane: View {
    @EnvironmentObject private var model: SettingsModel
    @Local private var confirmsReset = false

    var body: some View {
        Form {
            if !QABridge.isRunning() {
                Section {
                    LabeledContent {
                        Button("Thiết lập…") { QASettings.showSetup() }
                    } label: {
                        Label("QAKey chưa có quyền Trợ năng", systemImage: "exclamationmark.triangle.fill").symbolRenderingMode(.multicolor)
                        Text("Cần quyền này để gõ được tiếng Việt.")
                    }
                }
            }
            Section {
                Option("Gõ tiếng Việt", "InputMethod")
                Choice(title: "Kiểu gõ", names: SettingsModel.inputTypes, selection: model.int("InputType"))
                Choice(title: "Bảng mã", names: SettingsModel.codeTables, selection: model.int("CodeTable"))
            }
            Section("Chuyển Việt – Anh") {
                LabeledContent("Phím tắt") { ShortcutField(shortcut: model.switchShortcut) }
                Option("Hiện thông báo khi chuyển bằng phím tắt", "ShowSwitchPopup", "Nổi ở giữa, phía dưới màn hình một lát, cả khi ứng dụng đang toàn màn hình.")
                Toggle("Phát âm báo khi chuyển", isOn: model.switchSound)
            }
            Section("Giao diện") {
                Choice(title: "Chế độ sáng, tối", names: SettingsModel.appearances, selection: model.int("Appearance"))
            }
            Section {
                Option("Mở QAKey khi đăng nhập", "RunOnStartup")
                Option("Hiện cửa sổ này khi mở QAKey", "ShowUIOnStartup")
                Option("Hiện biểu tượng trên Dock", "vShowIconOnDock")
            } header: {
                Text("Khởi động")
            } footer: {
                HStack {
                    Spacer()
                    Button("Khôi phục mặc định…") { confirmsReset = true }
                }
                .padding(.top, 6)
            }
        }
        .confirmationDialog("Khôi phục mọi cài đặt về mặc định?", isPresented: $confirmsReset) {
            Button("Khôi phục", role: .destructive) { QABridge.resetDefaults(); model.refresh() }
            Button("Huỷ", role: .cancel) {}
        } message: {
            Text("Danh sách gõ tắt và ứng dụng loại trừ vẫn được giữ nguyên.")
        }
    }
}

struct TypingPane: View {
    @EnvironmentObject private var model: SettingsModel

    var body: some View {
        let checksSpelling = model.bool("Spelling").wrappedValue
        Form {
            Section("Dấu và chữ hoa") {
                Picker("Vị trí đặt dấu", selection: model.int("ModernOrthography")) {
                    Text("òa, úy").tag(0)
                    Text("oà, uý").tag(1)
                }
                Option("Tự viết hoa đầu câu", "UpperCaseFirstChar", "Sau dấu chấm và khi xuống dòng.")
            }
            Section("Chính tả") {
                Option("Kiểm tra chính tả", "Spelling", "Không bỏ dấu cho những từ không có trong tiếng Việt.")
                Group {
                    Option("Trả lại phím đã gõ khi sai chính tả", "RestoreIfInvalidWord")
                    Option("Cho phép phụ âm đầu Z, W, J, F", "vAllowConsonantZFWJ")
                    Option("Giữ ⌃ để tạm tắt chính tả", "vTempOffSpelling", "Dùng cho các từ như Đắk Lắk, Krông. Từ tiếp theo sẽ kiểm tra lại.")
                }
                .disabled(!checksSpelling)
            }
            Section("Gõ nhanh") {
                Option("Gõ đúp phụ âm", "QuickTelex", "cc → ch, gg → gi, kk → kh, nn → ng, qq → qu, pp → ph, tt → th")
                Option("Phụ âm đầu", "vQuickStartConsonant", "f → ph, j → gi, w → qu")
                Option("Phụ âm cuối", "vQuickEndConsonant", "g → ng, h → nh, k → ch")
            }
        }
    }
}

struct AppsPane: View {
    @EnvironmentObject private var model: SettingsModel

    var body: some View {
        Form {
            ExcludedAppsSection()
            Section("Ghi nhớ theo ứng dụng") {
                Option("Nhớ chế độ Việt – Anh", "UseSmartSwitchKey", "Mỗi ứng dụng tự trở về chế độ bạn dùng lần trước.")
                Option("Nhớ bảng mã", "vRememberCode")
            }
            Section("Tạm ngừng") {
                Option("Ngừng khi dùng bàn phím ngôn ngữ khác", "vOtherLanguage", "Chỉ gõ tiếng Việt khi bàn phím của macOS là tiếng Anh.")
                Option("Nhấn ⌘ để bỏ qua một từ", "vTempOffOpenKey", "QAKey hoạt động lại từ từ tiếp theo.")
            }
            Section {
                Option("Sửa lỗi lặp chữ ở ô có gợi ý", "FixRecommendBrowser", "Thanh địa chỉ trình duyệt, Excel…")
                Option("Tối ưu cho thanh địa chỉ Chrome", "FixChromiumAddressBar", "Cả Edge, Brave và Cốc Cốc. Sửa dấu mà không chèn ký tự tạm.")
                    .disabled(!model.bool("FixRecommendBrowser").wrappedValue)
                Option("Gửi từng phím một", "SendKeyStepByStep", "Chỉ bật khi một ứng dụng bị mất chữ.")
                Option("Hỗ trợ bố cục Dvorak, Colemak", "vPerformLayoutCompat")
            } header: {
                Text("Tương thích")
            }
        }
    }
}

struct ConvertPane: View {
    @EnvironmentObject private var model: SettingsModel
    @Local private var result: Bool?

    var body: some View {
        Form {
            Section {
                Choice(title: "Từ bảng mã", names: SettingsModel.codeTables, selection: model.int("convertToolFromCode"))
                Choice(title: "Sang bảng mã", names: SettingsModel.codeTables, selection: model.int("convertToolToCode"))
                Choice(title: "Chữ hoa, chữ thường", names: ["Giữ nguyên", "CHỮ HOA", "chữ thường", "Hoa đầu câu", "Hoa Đầu Mỗi Từ"],
                       selection: model.int("ConvertCase"))
                Option("Bỏ dấu tiếng Việt", "convertToolRemoveMark")
            } footer: {
                HStack {
                    if let result {
                        Label(result ? "Đã chuyển. Dán ra là dùng được." : "Chưa có chữ nào được sao chép.",
                              systemImage: result ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                            .foregroundStyle(result ? .green : .orange)
                    } else {
                        Text("Sao chép đoạn chữ cần chuyển, rồi bấm Chuyển mã.").foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button("Đảo chiều") {
                        let from = QABridge.option("convertToolFromCode")
                        model.int("convertToolFromCode").wrappedValue = QABridge.option("convertToolToCode")
                        model.int("convertToolToCode").wrappedValue = from
                    }
                    Button("Chuyển mã") { result = QABridge.convertClipboard() }.buttonStyle(.borderedProminent)
                }
                .padding(.top, 6)
            }
            Section("Chuyển mã nhanh") {
                LabeledContent("Phím tắt") { ShortcutField(shortcut: model.convertShortcut, allowsNone: true) }
                Option("Thông báo khi chuyển xong", "convertToolDontAlertWhenCompleted")
            }
        }
    }
}

struct AboutPane: View {
    private func info(_ key: String) -> String { Bundle.main.object(forInfoDictionaryKey: key) as? String ?? "" }

    private func open(_ resource: String, _ ext: String?) {
        if let url = Bundle.main.url(forResource: resource, withExtension: ext) {
            NSWorkspace.shared.open([url], withApplicationAt: URL(fileURLWithPath: "/System/Applications/TextEdit.app"), configuration: NSWorkspace.OpenConfiguration())
        }
    }

    var body: some View {
        Form {
            Section {
                VStack(spacing: 6) {
                    Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 96, height: 96)
                    Text("QAKey").font(.title.weight(.semibold))
                    Text("Bộ gõ tiếng Việt cho Mac").foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
            }
            Section {
                LabeledContent("Người thực hiện", value: "TLBQA")
                LabeledContent("Phiên bản", value: "\(info("CFBundleShortVersionString")) (\(info("CFBundleVersion")))")
                LabeledContent("Ngày build", value: info("QABuildDate"))
                LabeledContent("Dành cho", value: "Mac chip Apple, macOS \(info("LSMinimumSystemVersion")) trở lên")
            }
            UpdateSection()
            Section {
                LabeledContent("QAKey", value: "© 2027 TLBQA")
                LabeledContent("Phát triển từ OpenKey", value: "© 2019 Tuyen Mai")
                LabeledContent("Giấy phép GNU GPL v3.0") { Button("Xem giấy phép") { open("LICENSE", nil) }.buttonStyle(.link) }
            } header: {
                Text("Bản quyền")
            } footer: {
                Text("Ứng dụng cá nhân, chia sẻ miễn phí, không kèm bảo hành. Khi chia sẻ lại hoặc sửa đổi, vui lòng giữ nguyên thông tin bản quyền và ghi đầy đủ tên tác giả.")
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}
