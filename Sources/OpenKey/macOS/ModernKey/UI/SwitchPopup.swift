//
//  SwitchPopup.swift
//  QAKey
//  Copyright © 2027 TLBQA. GPL-3.0, with the attribution terms in NOTICE-QAKey.md.
//
//  Shown for a moment when the language is switched with the shortcut, also above full screen apps,
//  where the menu bar is hidden. Never takes the keyboard or the mouse.
//

import SwiftUI

struct SwitchPopupView: View {
    static let margin: CGFloat = 24 // room for the shadow
    let vietnamese: Bool

    var body: some View {
        let content = HStack(spacing: 12) {
            Image(nsImage: QABridge.menuBarKey(vietnamese)).resizable().frame(width: 36, height: 36)
            Text(vietnamese ? "Tiếng Việt" : "Tiếng Anh").font(.title2.weight(.semibold))
        }
        .padding(.leading, 16).padding(.trailing, 22).padding(.vertical, 14)
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        Group {
            if #available(macOS 26, *) { content.glassEffect(.regular, in: shape) } else { content.background(.regularMaterial, in: shape) }
        }
        .padding(Self.margin)
        .fixedSize()
    }
}

@MainActor @objc(QASwitchPopup) final class SwitchPopup: NSObject {
    private(set) static var panel: NSPanel?
    private static var hiding: DispatchWorkItem?

    @objc(show:) static func show(_ vietnamese: Bool) {
        hiding?.cancel()
        let panel = panel ?? makePanel()
        self.panel = panel
        let view = NSHostingView(rootView: SwitchPopupView(vietnamese: vietnamese))
        panel.contentView = view
        let size = view.fittingSize
        if let screen = NSScreen.main { // the one being typed on; bottom centre, above the Dock
            let bottom = max(screen.visibleFrame.minY + 24, screen.frame.minY + dockHeight) + 16 - SwitchPopupView.margin
            panel.setFrame(NSRect(x: screen.visibleFrame.midX - size.width / 2, y: bottom, width: size.width, height: size.height), display: true)
        }
        panel.animator().alphaValue = 1 // also stops a fade that is under way
        panel.alphaValue = 1
        panel.orderFrontRegardless()

        let work = DispatchWorkItem {
            NSAnimationContext.runAnimationGroup { $0.duration = 0.25; panel.animator().alphaValue = 0 } completionHandler: {
                MainActor.assumeIsolated { if panel.alphaValue == 0 { panel.orderOut(nil) } }
            }
        }
        hiding = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9, execute: work)
    }

    /// Room for a Dock at the bottom with its icons enlarged. A Dock that hides itself is not in visibleFrame, yet can slide in.
    private static var dockHeight: CGFloat {
        let dock = UserDefaults(suiteName: "com.apple.dock")
        guard dock?.string(forKey: "orientation") ?? "bottom" == "bottom" else { return 0 }
        let size = dock?.object(forKey: "tilesize") as? Double ?? 64
        let enlarged = dock?.bool(forKey: "magnification") == true ? dock?.object(forKey: "largesize") as? Double ?? 128 : 0
        return max(size, enlarged) + 20
    }

    static func makePanel() -> NSPanel {
        let panel = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.level = .screenSaver
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        panel.ignoresMouseEvents = true
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        return panel
    }
}
