//
//  Updater.swift
//  QAKey
//  Copyright © 2027 TLBQA. GPL-3.0, with the attribution terms in NOTICE-QAKey.md.
//
//  Looks for a newer version among the releases on GitHub and puts it in place of this one.
//  A download is only used when it is signed with the same certificate as the installed app,
//  which is also what lets macOS keep the Accessibility permission.
//

import SwiftUI
import Security

struct Release: Equatable, Sendable {
    let version: String
    let download: URL
}

struct UpdateError: LocalizedError {
    let errorDescription: String?
    init(_ text: String) { errorDescription = text }
}

/// The work itself, away from the main thread, where the keyboard is handled.
enum UpdateInstaller {
    static let feed = URL(string: "https://api.github.com/repos/tranlambaoquocanh/QAKey/releases/latest")!
    static let page = URL(string: "https://github.com/tranlambaoquocanh/QAKey/releases/latest")!

    static func isNewer(_ version: String, than current: String) -> Bool {
        version.compare(current, options: .numeric) == .orderedDescending
    }

    static func version(of app: URL) -> String {
        let info = NSDictionary(contentsOf: app.appending(path: "Contents/Info.plist"))
        return info?["CFBundleShortVersionString"] as? String ?? "0"
    }

    static func latest() async throws -> Release {
        struct Answer: Decodable {
            struct Asset: Decodable { let name: String; let browser_download_url: URL }
            let tag_name: String
            let assets: [Asset]
        }
        var request = URLRequest(url: feed, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200, let answer = try? JSONDecoder().decode(Answer.self, from: data),
              let file = answer.assets.first(where: { $0.name.hasSuffix(".dmg") }), file.browser_download_url.scheme == "https"
        else { throw UpdateError("GitHub chưa trả lời được, hãy thử lại sau.") }
        return Release(version: answer.tag_name.trimmingCharacters(in: CharacterSet(charactersIn: "v")), download: file.browser_download_url)
    }

    /// Downloads the release, checks it, and swaps it with the app at `app`. Nothing changes there unless every step works.
    static func install(_ release: Release, over app: URL) async throws {
        let files = FileManager.default
        guard !app.path.hasPrefix("/Volumes/"), !app.path.contains("/AppTranslocation/") else {
            throw UpdateError("Hãy kéo QAKey vào thư mục Ứng dụng rồi mở lại từ đó.")
        }
        // on the same disk as the app, so that the swap is a single step
        let work = try files.url(for: .itemReplacementDirectory, in: .userDomainMask, appropriateFor: app, create: true)
        defer { try? files.removeItem(at: work) }

        let (file, response) = try await URLSession.shared.download(from: release.download)
        let image = work.appending(path: "QAKey.dmg")
        try files.moveItem(at: file, to: image)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw UpdateError("Chưa tải được bản mới, hãy thử lại sau.") }

        let disk = work.appending(path: "disk"), fresh = work.appending(path: "QAKey.app")
        try files.createDirectory(at: disk, withIntermediateDirectories: true)
        guard run("/usr/bin/hdiutil", "attach", "-quiet", "-nobrowse", "-noautoopen", "-readonly", "-mountpoint", disk.path, image.path) else {
            throw UpdateError("File tải về bị hỏng, hãy thử lại.")
        }
        let copied = run("/usr/bin/ditto", disk.appending(path: "QAKey.app").path, fresh.path)
        if !run("/usr/bin/hdiutil", "detach", "-quiet", disk.path) { _ = run("/usr/bin/hdiutil", "detach", "-quiet", "-force", disk.path) }
        guard copied else { throw UpdateError("File tải về bị hỏng, hãy thử lại.") }

        try check(fresh, replaces: app)
        guard renamex_np(fresh.path, app.path, UInt32(RENAME_SWAP)) == 0 else {
            throw UpdateError("macOS không cho thay app. Hãy tải bản mới từ trang web.")
        }
    }

    /// Same signer as the installed app, newer, and able to run on this Mac.
    static func check(_ fresh: URL, replaces app: URL) throws {
        func code(_ url: URL) -> SecStaticCode? {
            var code: SecStaticCode?
            return SecStaticCodeCreateWithPath(url as CFURL, [], &code) == errSecSuccess ? code : nil
        }
        var signer: SecRequirement?
        let strict = SecCSFlags(rawValue: kSecCSStrictValidate | kSecCSCheckAllArchitectures | kSecCSCheckNestedCode)
        guard let old = code(app), let new = code(fresh), SecCodeCopyDesignatedRequirement(old, [], &signer) == errSecSuccess, let signer,
              SecStaticCodeCheckValidity(new, strict, signer) == errSecSuccess
        else { throw UpdateError("Bản tải về không đúng chữ ký của QAKey nên không được cài.") }
        guard isNewer(version(of: fresh), than: version(of: app)) else { throw UpdateError("Bản tải về không mới hơn bản đang dùng.") }
        let needs = NSDictionary(contentsOf: fresh.appending(path: "Contents/Info.plist"))?["LSMinimumSystemVersion"] as? String ?? "0"
        let has = ProcessInfo.processInfo.operatingSystemVersion
        guard !isNewer(needs, than: "\(has.majorVersion).\(has.minorVersion).\(has.patchVersion)") else {
            throw UpdateError("Bản mới cần macOS \(needs) trở lên.")
        }
    }

    private static func run(_ tool: String, _ arguments: String...) -> Bool {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: tool)
        task.arguments = arguments
        task.standardOutput = FileHandle.nullDevice
        task.standardError = FileHandle.nullDevice
        do { try task.run() } catch { return false }
        task.waitUntilExit()
        return task.terminationStatus == 0
    }
}

@MainActor @objc(QAUpdater) final class Updater: NSObject, ObservableObject {
    enum State: Equatable { case idle, checking, upToDate, available(Release), installing, installed, failed(String) }

    @objc static let shared = Updater()
    @Published var state = State.idle
    private var timer: Timer?

    private let current = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"

    /// Title for the menu while a new version is waiting.
    @objc var menuTitle: String? {
        if case .available(let release) = state { "Cập nhật lên QAKey \(release.version)…" } else { nil }
    }

    /// Soon after the app starts, then once a day, unless it is turned off.
    @objc func startChecking() {
        let check: @Sendable (Timer) -> Void = { _ in
            MainActor.assumeIsolated {
                if UserDefaults.standard.bool(forKey: "AutoCheckUpdates") { Updater.shared.check(quietly: true) }
            }
        }
        Timer.scheduledTimer(withTimeInterval: 10, repeats: false, block: check)
        timer = Timer.scheduledTimer(withTimeInterval: 24 * 60 * 60, repeats: true, block: check)
    }

    func check(quietly: Bool = false) {
        switch state { case .checking, .installing, .installed: return; default: break }
        let before = state
        if !quietly { state = .checking }
        Task {
            do {
                let release = try await UpdateInstaller.latest()
                if UpdateInstaller.isNewer(release.version, than: current) { state = .available(release) }
                else { state = quietly ? .idle : .upToDate }
            } catch {
                state = quietly ? before : .failed(Self.text(error))
            }
        }
    }

    func install(_ release: Release) {
        state = .installing
        let app = Bundle.main.bundleURL
        Task {
            do {
                try await Task.detached { try await UpdateInstaller.install(release, over: app) }.value
                state = .installed
                QABridge.relaunch()
            } catch {
                state = .failed(Self.text(error))
            }
        }
    }

    private static func text(_ error: Error) -> String {
        error is URLError ? "Không kết nối được, hãy kiểm tra mạng." : (error as? UpdateError)?.errorDescription ?? "Chưa cập nhật được, hãy thử lại sau."
    }
}

struct UpdateSection: View {
    @ObservedObject private var updater = Updater.shared

    private var title: String {
        switch updater.state {
        case .idle: "Cập nhật"
        case .checking: "Đang kiểm tra…"
        case .upToDate: "Bạn đang dùng bản mới nhất"
        case .available(let release): "Có bản mới: QAKey \(release.version)"
        case .installing: "Đang tải và cài bản mới…"
        case .installed: "Đã cập nhật, đang mở lại…"
        case .failed: "Chưa cập nhật được"
        }
    }

    private var detail: String? {
        switch updater.state {
        case .available: "QAKey sẽ tự tải, cài rồi mở lại. Cài đặt và quyền được giữ nguyên."
        case .failed(let reason): reason
        default: nil
        }
    }

    var body: some View {
        Section {
            LabeledContent {
                switch updater.state {
                case .checking, .installing, .installed: ProgressView().controlSize(.small)
                case .available(let release): Button("Cập nhật") { updater.install(release) }.buttonStyle(.borderedProminent)
                case .failed:
                    Button("Mở trang tải") { NSWorkspace.shared.open(UpdateInstaller.page) }
                    Button("Thử lại") { updater.check() }
                default: Button("Kiểm tra") { updater.check() }
                }
            } label: {
                Text(title)
                if let detail { Text(detail) }
            }
            Option("Tự kiểm tra mỗi ngày", "AutoCheckUpdates", "Chỉ hỏi GitHub xem có bản mới, không gửi gì bạn gõ.")
        }
    }
}
