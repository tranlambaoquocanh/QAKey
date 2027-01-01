//
//  SettingsModel.swift
//  QAKey
//  Copyright © 2027 TLBQA. GPL-3.0, with the attribution terms in NOTICE-QAKey.md.
//

import SwiftUI

enum Pane: String, CaseIterable, Identifiable {
    case general, typing, macros, apps, convert, about
    var id: Self { self }

    var title: String {
        switch self {
        case .general: "Chung"
        case .typing: "Cách gõ"
        case .macros: "Gõ tắt"
        case .apps: "Ứng dụng"
        case .convert: "Chuyển mã"
        case .about: "Giới thiệu"
        }
    }

    var symbol: String {
        switch self {
        case .general: "gearshape.fill"
        case .typing: "keyboard.fill"
        case .macros: "text.append"
        case .apps: "square.grid.2x2.fill"
        case .convert: "arrow.left.arrow.right"
        case .about: "info.circle.fill"
        }
    }

    /// Few colours on purpose: blue for typing, indigo for the general page, gray for the about page.
    var color: Color {
        switch self {
        case .general: .indigo
        case .about: .gray
        default: .blue
        }
    }
}

struct Macro: Identifiable, Hashable {
    var name: String
    var content: String
    var id: String { name }
}

/// Every value lives in the engine; this only tells SwiftUI when to read it again.
@MainActor final class SettingsModel: ObservableObject {
    static let shared = SettingsModel()

    @Published var pane: Pane? = .general
    @Published private var revision = 0

    func refresh() { revision += 1 }

    func int(_ key: String) -> Binding<Int> {
        Binding { QABridge.option(key) } set: { QABridge.setOption(key, value: $0); self.refresh() }
    }

    func bool(_ key: String) -> Binding<Bool> {
        Binding { QABridge.option(key) != 0 } set: { QABridge.setOption(key, value: $0 ? 1 : 0); self.refresh() }
    }

    var switchShortcut: Binding<Shortcut> {
        Binding { Shortcut(raw: QABridge.switchShortcut()) } set: {
            // the "play a sound" bit is not part of the shortcut
            QABridge.setSwitchShortcut($0.raw & ~0x8000 | QABridge.switchShortcut() & 0x8000); self.refresh()
        }
    }

    var switchSound: Binding<Bool> {
        Binding { QABridge.switchShortcut() & 0x8000 != 0 } set: {
            QABridge.setSwitchShortcut(QABridge.switchShortcut() & ~0x8000 | ($0 ? 0x8000 : 0)); self.refresh()
        }
    }

    var convertShortcut: Binding<Shortcut> {
        Binding { Shortcut(raw: QABridge.convertShortcut()) } set: { QABridge.setConvertShortcut($0.raw); self.refresh() }
    }

    var macros: [Macro] {
        QABridge.macros().map { Macro(name: $0[0], content: $0[1]) }.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    var excludedApps: [ExcludedApp] {
        QABridge.excludedApps().map(ExcludedApp.init).sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    func exclude(_ ids: [String]) {
        var list = QABridge.excludedApps()
        for id in ids where !list.contains(id) && id != Bundle.main.bundleIdentifier { list.append(id) }
        QABridge.setExcludedApps(list)
        refresh()
    }

    func include(_ id: String) {
        QABridge.setExcludedApps(QABridge.excludedApps().filter { $0 != id })
        refresh()
    }

    static let appearances = ["Tự động", "Sáng", "Tối"]
    static let inputTypes = ["Telex", "VNI", "Telex đơn giản 1", "Telex đơn giản 2"]
    static let codeTables = ["Unicode", "TCVN3 (ABC)", "VNI Windows", "Unicode tổ hợp", "Vietnamese Locale CP 1258"]
}

/// Entry points for the Objective-C side.
@MainActor @objc(QASettings) final class QASettings: NSObject, NSWindowDelegate {
    private static let shared = QASettings()
    private var settings: NSWindow?
    private var setup: NSWindow?

    @objc static var inputTypes: [String] { SettingsModel.inputTypes }
    @objc static var codeTables: [String] { SettingsModel.codeTables }

    @objc static func refresh() { SettingsModel.shared.refresh() }

    @objc(show:) static func show(_ pane: String) {
        SettingsModel.shared.pane = Pane(rawValue: pane) ?? .general
        SettingsModel.shared.refresh()
        if shared.settings == nil { shared.settings = makeSettingsWindow() }
        present(shared.settings!)
    }

    @objc static func showSetup() {
        if shared.setup == nil { shared.setup = makeSetupWindow() }
        present(shared.setup!)
    }

    static func closeSetup() { shared.setup?.close() }

    private static func present(_ window: NSWindow) {
        if !window.isVisible { window.center() }
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
    }

    static func makeSettingsWindow(_ type: NSWindow.Type = NSWindow.self) -> NSWindow {
        let window = type.init(contentRect: NSRect(x: 0, y: 0, width: 740, height: 460),
                               styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView], backing: .buffered, defer: false)
        window.contentViewController = NSHostingController(rootView: SettingsView())
        window.title = "Cài đặt QAKey"
        window.toolbarStyle = .unified
        window.isReleasedWhenClosed = false
        window.setContentSize(NSSize(width: 740, height: 460))
        window.contentMinSize = NSSize(width: 680, height: 460)
        return window
    }

    static func makeSetupWindow(_ type: NSWindow.Type = NSWindow.self, ready: Bool? = nil) -> NSWindow {
        let window = type.init(contentRect: NSRect(x: 0, y: 0, width: 460, height: 440),
                               styleMask: [.titled, .closable, .fullSizeContentView], backing: .buffered, defer: false)
        let host = NSHostingController(rootView: SetupView(forcedReady: ready))
        host.sizingOptions = .preferredContentSize
        window.contentViewController = host
        window.title = "Thiết lập QAKey"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isReleasedWhenClosed = false
        return window
    }
}

/// Same as SwiftUI's @State, which in the current SDK is a macro that needs Xcode to compile.
@MainActor @propertyWrapper struct Local<Value>: DynamicProperty {
    private final class Box: ObservableObject {
        @Published var value: Value
        init(_ value: Value) { self.value = value }
    }

    @StateObject private var box: Box

    init(wrappedValue: Value) { _box = StateObject(wrappedValue: Box(wrappedValue)) }
    init() where Value: ExpressibleByNilLiteral { self.init(wrappedValue: nil) }

    var wrappedValue: Value {
        get { box.value }
        nonmutating set { box.value = newValue }
    }

    var projectedValue: Binding<Value> { Binding { box.value } set: { box.value = $0 } }
}
