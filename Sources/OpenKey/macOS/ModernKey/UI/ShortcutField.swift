//
//  ShortcutField.swift
//  QAKey
//  Copyright © 2027 TLBQA. GPL-3.0, with the attribution terms in NOTICE-QAKey.md.
//

import SwiftUI

/// The engine's packed form of a keyboard shortcut, see QABridge.h.
struct Shortcut: Equatable {
    var raw: UInt32
    static let none = Shortcut(raw: 0xFE0000FE)

    private static let bits: [(flag: NSEvent.ModifierFlags, bit: UInt32, sign: String)] =
        [(.control, 0x100, "⌃"), (.option, 0x200, "⌥"), (.shift, 0x800, "⇧"), (.command, 0x400, "⌘")]

    init(raw: UInt32) { self.raw = raw }

    init(flags: NSEvent.ModifierFlags, keyCode: UInt16? = nil, character: UInt8 = 0xFE) {
        raw = Self.bits.reduce(0) { flags.contains($1.flag) ? $0 | $1.bit : $0 }
        raw |= UInt32(keyCode ?? 0xFE) | UInt32(character) << 24
    }

    var symbols: [String] {
        var out = Self.bits.filter { raw & $0.bit != 0 }.map(\.sign)
        if raw & 0xFF == 49 { out.append("Phím cách") }
        else if raw & 0xFF != 0xFE { out.append(String(UnicodeScalar(UInt8(raw >> 24))).uppercased()) }
        return out
    }
}

/// Click, then press the new shortcut. Modifier keys alone also work (for example ⌃⇧).
struct ShortcutField: View {
    @Binding var shortcut: Shortcut
    var allowsNone = false
    @Local private var recording = false
    @Local private var monitor: Any?
    @Local private var held: NSEvent.ModifierFlags = []

    var body: some View {
        HStack(spacing: 6) {
            Button { recording ? stop() : start() } label: {
                Text(recording ? (held.isEmpty ? "Nhấn phím tắt…" : Shortcut(flags: held).symbols.joined())
                     : shortcut.symbols.isEmpty ? "Chưa đặt" : shortcut.symbols.joined(separator: " "))
                    .foregroundStyle(recording || shortcut.symbols.isEmpty ? .secondary : .primary)
                    .frame(minWidth: 96)
            }
            .help("Bấm vào đây rồi nhấn tổ hợp phím mới. Nhấn Esc để huỷ.")
            if allowsNone && !shortcut.symbols.isEmpty && !recording {
                Button { shortcut = .none } label: { Image(systemName: "xmark.circle.fill") }
                    .buttonStyle(.plain).foregroundStyle(.tertiary)
                    .accessibilityLabel("Xoá phím tắt")
            }
        }
        .onDisappear(perform: stop)
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didResignKeyNotification)) { _ in stop() }
    }

    private func start() {
        held = []
        recording = true
        QABridge.suspendShortcuts(true)
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .flagsChanged]) { event in
            handle(event)
            return nil
        }
    }

    private func stop() {
        guard recording else { return }
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        recording = false
        QABridge.suspendShortcuts(false)
    }

    private func handle(_ event: NSEvent) {
        let flags = event.modifierFlags.intersection([.control, .option, .shift, .command])
        if event.type == .flagsChanged {
            if flags.isEmpty {
                if held.rawValue.nonzeroBitCount >= 2 { shortcut = Shortcut(flags: held); stop() }
                held = []
            } else {
                held.formUnion(flags)
            }
            return
        }
        if event.keyCode == 53 { stop(); return }
        guard !flags.intersection([.control, .option, .command]).isEmpty,
              let character = event.charactersIgnoringModifiers?.lowercased().utf8.first,
              (0x20..<0x7F).contains(character) else { NSSound.beep(); return }
        shortcut = Shortcut(flags: flags, keyCode: event.keyCode, character: character)
        stop()
    }
}
