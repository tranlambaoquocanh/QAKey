// Photographs QAKey's real windows (same code) and puts them in Design/giao-dien.html, where QA can point at things.
// Run with ./build-qakey.sh --screens. Uses its own settings, never the ones of the installed app, and no keyboard hook.
import SwiftUI

/// Drawn as the window in front, without taking the keyboard from the app being used.
final class FrontWindow: NSWindow {
    override var isKeyWindow: Bool { true }
    override var isMainWindow: Bool { true }
    @objc(_hasActiveAppearance) func activeLook() -> Bool { true }
    @objc(_hasActiveControls) func activeControls() -> Bool { true }
    @objc(hasKeyAppearance) func keyLook() -> Bool { true }
    @objc(hasMainAppearance) func mainLook() -> Bool { true }
}

struct Part: Encodable { let name: String, x, y, w, h: Double }
struct Screen: Encodable { let id, lang, title, img: String; let w, h: Double; let parts: [Part] }

@MainActor @objc(ExportUI) final class ExportUI: NSObject {
    static func pump(_ s: Double) { RunLoop.main.run(until: Date().addingTimeInterval(s)) }

    static func photograph(_ number: Int, behind backing: NSWindow? = nil) -> CGImage {
        if let backing {  // a menu is see-through, so it needs something under it
            typealias List = @convention(c) (CGRect, CFArray, UInt32) -> Unmanaged<CGImage>?
            let f = unsafeBitCast(dlsym(UnsafeMutableRawPointer(bitPattern: -2), "CGWindowListCreateImageFromArray")!, to: List.self)
            var ids = [number, backing.windowNumber].map { UnsafeRawPointer(bitPattern: UInt($0)) }
            return f(.null, CFArrayCreate(nil, &ids, 2, nil), 1 << 3)!.takeRetainedValue()
        }
        // Marked unavailable in the current SDK, but still the way to read one's own window without a permission.
        typealias Fn = @convention(c) (CGRect, UInt32, UInt32, UInt32) -> Unmanaged<CGImage>?
        let f = unsafeBitCast(dlsym(UnsafeMutableRawPointer(bitPattern: -2), "CGWindowListCreateImage")!, to: Fn.self)
        return f(.null, 1 << 3, UInt32(number), 1 << 0 | 1 << 3)!.takeRetainedValue()
    }

    /// Names and places of everything a screen reader can find, relative to the window's top left corner.
    static func parts(of w: NSWindow) -> [Part] {
        var out: [Part] = []
        func get(_ e: AXUIElement, _ k: String) -> CFTypeRef? {
            var v: CFTypeRef?
            return AXUIElementCopyAttributeValue(e, k as CFString, &v) == .success ? v : nil
        }
        func walk(_ e: AXUIElement, _ depth: Int) {
            guard depth < 40 else { return }
            var p = CGPoint.zero, s = CGSize.zero
            if let v = get(e, kAXPositionAttribute) { AXValueGetValue(v as! AXValue, .cgPoint, &p) }
            if let v = get(e, kAXSizeAttribute) { AXValueGetValue(v as! AXValue, .cgSize, &s) }
            let name = [kAXDescriptionAttribute, kAXTitleAttribute, kAXValueAttribute].lazy
                .compactMap { get(e, $0) as? String }.first { !$0.isEmpty }
            let top = NSScreen.screens[0].frame.maxY - w.frame.maxY
            if depth > 0, let name, s.width > 0, s.height > 0 {
                out.append(Part(name: name, x: p.x - w.frame.minX, y: p.y - top, w: s.width, h: s.height))
            }
            for c in get(e, kAXChildrenAttribute) as? [AXUIElement] ?? [] { walk(c, depth + 1) }
        }
        let me = AXUIElementCreateApplication(getpid())
        AXUIElementSetAttributeValue(me, "AXEnhancedUserInterface" as CFString, kCFBooleanTrue)
        pump(0.3)
        for x in get(me, kAXWindowsAttribute) as? [AXUIElement] ?? [] where get(x, kAXTitleAttribute) as? String == w.title { walk(x, 0) }
        return out
    }

    static func screen(_ id: String, _ title: String, _ dark: Bool, _ img: CGImage, _ size: CGSize, _ parts: [Part]) -> Screen {
        let png = NSBitmapImageRep(cgImage: img).representation(using: .png, properties: [:])!
        let look = dark ? "dark" : "light"
        print(look, id, img.width, img.height, "parts:", parts.count)
        if CommandLine.arguments.count > 3 { try! png.write(to: URL(fileURLWithPath: "\(CommandLine.arguments[3])/\(look)-\(id).png")) }
        return Screen(id: id + "-" + look, lang: dark ? "Tối" : "Sáng", title: title, img: png.base64EncodedString(), w: size.width, h: size.height, parts: parts)
    }

    static func shoot(_ id: String, _ title: String, _ dark: Bool, _ w: NSWindow) -> Screen {
        if let s = NSScreen.screens.max(by: { $0.backingScaleFactor < $1.backingScaleFactor }) {
            w.setFrameOrigin(NSPoint(x: s.visibleFrame.minX + 40, y: s.visibleFrame.maxY - w.frame.height - 20))
        }
        w.orderFrontRegardless()
        w.makeFirstResponder(nil)
        pump(0.9)
        defer { w.orderOut(nil) }
        return screen(id, title, dark, photograph(w.windowNumber), w.frame.size, parts(of: w))
    }

    /// False when the whole page already fits.
    static func scrollToEnd(_ w: NSWindow) -> Bool {
        func all(_ v: NSView) -> [NSScrollView] { (v as? NSScrollView).map { [$0] } ?? v.subviews.flatMap(all) }
        guard let s = all(w.contentView!).max(by: { $0.frame.width < $1.frame.width }), let d = s.documentView else { return false }
        let hidden = d.frame.height + s.contentInsets.top + s.contentInsets.bottom - s.contentView.bounds.height
        print("page", d.frame.height, "hidden", hidden)
        guard hidden > 1 else { return false }
        s.contentView.scroll(to: NSPoint(x: 0, y: d.isFlipped ? hidden - s.contentInsets.top : -s.contentInsets.bottom))
        s.reflectScrolledClipView(s.contentView)
        return true
    }

    static func shootIcon(_ dark: Bool) -> Screen {
        let w = FrontWindow(contentRect: .zero, styleMask: [.titled, .closable], backing: .buffered, defer: false)
        w.contentViewController = NSHostingController(rootView: HStack(alignment: .bottom, spacing: 24) {
            ForEach([256, 128, 64, 48, 32, 16], id: \.self) { size in
                VStack {
                    Image(nsImage: NSApp.applicationIconImage).resizable().interpolation(.high).frame(width: CGFloat(size), height: CGFloat(size))
                    Text("\(size)").font(.callout).foregroundStyle(.secondary)
                }
            }
        }.padding(30))
        w.title = "Biểu tượng QAKey"
        w.isReleasedWhenClosed = false
        NSApp.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
        return shoot("icon", "Icon", dark, w)
    }

    /// The menu bar picture itself, at its real size beside Apple's own symbols, and enlarged.
    static func shootBar(_ dark: Bool) -> Screen {
        func key(_ v: Bool) -> Image { Image(nsImage: QABridge.menuBarKey(v)) }
        func row() -> some View {
            HStack(spacing: 28) {
                ForEach([true, false], id: \.self) { v in
                    key(v).resizable().frame(width: 90, height: 90)
                }
                ForEach([true, false], id: \.self) { v in
                    HStack(spacing: 14) {
                        key(v)
                        Image(systemName: "wifi"); Image(systemName: "battery.75percent"); Image(systemName: "magnifyingglass")
                    }.font(.system(size: 14)).padding(.horizontal, 12).frame(height: 30).background(.quaternary, in: .rect(cornerRadius: 8))
                }
            }
        }
        let w = FrontWindow(contentRect: .zero, styleMask: [.titled, .closable], backing: .buffered, defer: false)
        w.contentViewController = NSHostingController(rootView: row().padding(30))
        w.title = "Biểu tượng trên thanh menu"
        w.isReleasedWhenClosed = false
        NSApp.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
        return shoot("bar", "Chữ V / E", dark, w)
    }

    /// The popup over a page of text, since it is see-through.
    static func shootPopup(_ dark: Bool) -> Screen {
        NSApp.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
        let w = FrontWindow(contentRect: .zero, styleMask: [.titled, .closable], backing: .buffered, defer: false)
        w.contentViewController = NSHostingController(rootView: HStack(spacing: 30) {
            SwitchPopupView(vietnamese: true); SwitchPopupView(vietnamese: false)
        }.padding(30).background { Text(String(repeating: "QAKey bộ gõ tiếng Việt cho Mac. ", count: 30)).foregroundStyle(.tertiary) })
        w.title = "Thông báo khi chuyển bằng phím tắt"
        w.isReleasedWhenClosed = false
        return shoot("popup", "Thông báo", dark, w)
    }

    static func shootMenu(_ dark: Bool) -> Screen? {
        let menu = QABridge.previewMenu()
        var result: Screen?
        let area = NSScreen.main!.visibleFrame
        let backing = NSWindow(contentRect: NSRect(x: area.minX + 20, y: area.maxY - 330, width: 380, height: 320), styleMask: .borderless, backing: .buffered, defer: false)
        backing.isReleasedWhenClosed = false
        backing.backgroundColor = .windowBackgroundColor
        backing.orderFrontRegardless()
        defer { backing.orderOut(nil) }
        let timer = Timer(timeInterval: 0.8, repeats: false) { _ in
            MainActor.assumeIsolated {
                let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
                if let info = list.first(where: { $0[kCGWindowOwnerPID as String] as? Int32 == getpid() && $0[kCGWindowNumber as String] as? Int != backing.windowNumber }),
                   let number = info[kCGWindowNumber as String] as? Int {
                    let img = photograph(number, behind: backing), scale = NSScreen.main?.backingScaleFactor ?? 2
                    result = screen("menu", "Thanh menu", dark, img, CGSize(width: Double(img.width) / scale, height: Double(img.height) / scale), [])
                }
                menu.cancelTracking()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        let top = NSScreen.main!.visibleFrame
        menu.appearance = NSApp.appearance
        menu.popUp(positioning: nil, at: NSPoint(x: top.minX + 60, y: top.maxY - 20), in: nil)
        return result
    }

    @objc static func run() {
        NSApp.setActivationPolicy(.accessory)
        NSApp.finishLaunching()
        QABridge.loadSavedData()
        QABridge.setMacro("vn", content: "Việt Nam", replacing: nil)
        QABridge.setMacro("cty", content: "Công ty", replacing: nil)
        QABridge.setMacro("sdt", content: "Số điện thoại", replacing: nil)
        QABridge.setExcludedApps(["com.apple.Terminal", "com.apple.Chess"])
        for (value, name) in [(1, NSAppearance.Name.aqua), (2, .darkAqua), (0, nil)] as [(Int, NSAppearance.Name?)] {
            SettingsModel.shared.int("Appearance").wrappedValue = value
            precondition(NSApp.appearance?.name == name && QABridge.option("Appearance") == value, "appearance setting")
        }
        var screens: [Screen] = [shootPopup(false), shootPopup(true), shootBar(false), shootBar(true), shootIcon(false), shootIcon(true)]
        for dark in [false, true] {
            NSApp.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
            for pane in Pane.allCases {
                SettingsModel.shared.pane = pane
                let w = QASettings.makeSettingsWindow(FrontWindow.self)
                screens.append(shoot(pane.rawValue, pane.title, dark, w))
                if scrollToEnd(w) { screens.append(shoot(pane.rawValue + "-end", pane.title + " ↓", dark, w)) }
            }
            Updater.shared.state = .available(Release(version: "9.9", download: UpdateInstaller.page))
            SettingsModel.shared.pane = .about
            let update = QASettings.makeSettingsWindow(FrontWindow.self)
            _ = scrollToEnd(update)
            screens.append(shoot("update", "Có bản mới", dark, update))
            if let menu = shootMenu(dark) { screens.append(Screen(id: "update-" + menu.id, lang: menu.lang, title: "Menu khi có bản mới", img: menu.img, w: menu.w, h: menu.h, parts: [])) }
            Updater.shared.state = .idle
            screens.append(shoot("setup", "Xin quyền", dark, QASettings.makeSetupWindow(FrontWindow.self, ready: false)))
            screens.append(shoot("ready", "Sẵn sàng", dark, QASettings.makeSetupWindow(FrontWindow.self, ready: true)))
            if let menu = shootMenu(dark) { screens.append(menu) }
        }
        let json = String(data: try! JSONEncoder().encode(screens), encoding: .utf8)!
        let template = try! String(contentsOfFile: CommandLine.arguments[1], encoding: .utf8)
        try! template.replacingOccurrences(of: "/*SCREENS*/[]", with: json).write(toFile: CommandLine.arguments[2], atomically: true, encoding: .utf8)
    }
}
