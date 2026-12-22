// 自動更新：到 GitHub Releases 看有沒有新版 → 下載 → 檢查 → 替換 → 重新開啟
import AppKit
import CryptoKit

final class Updater: ObservableObject {
    enum State: Equatable {
        case idle, checking, upToDate, downloading(String), ready(String), failed(String)
    }

    static let repository = URL(string: "https://github.com/MCkkkjese/Mac-SmartZhuyin")!
    static let releasesPage = repository.appendingPathComponent("releases/latest")
    private static let autoKey = "AutoUpdateEnabled", lastCheckKey = "LastUpdateCheck"
    private static let interval: TimeInterval = 24 * 60 * 60

    @Published private(set) var state = State.idle
    @Published var automatic = UserDefaults.standard.object(forKey: Updater.autoKey) as? Bool ?? true {
        didSet {
            UserDefaults.standard.set(automatic, forKey: Self.autoKey)
            if automatic { check(userAsked: false) }
        }
    }

    static var currentVersion: String { Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0" }

    private var timer: Timer?
    private var staged: URL?  // 已下載、檢查過的新版 App

    /// 開啟 App 時，以及之後每小時看一次是否滿一天了（睡眠醒來也不會漏掉）
    func start() {
        checkIfDue()
        timer = Timer.scheduledTimer(withTimeInterval: 3600, repeats: true) { [weak self] _ in self?.checkIfDue() }
    }

    private func checkIfDue() {
        let last = UserDefaults.standard.object(forKey: Self.lastCheckKey) as? Date ?? .distantPast
        if automatic, Date().timeIntervalSince(last) > Self.interval { check(userAsked: false) }
    }

    func check(userAsked: Bool) {
        switch state {
        case .checking, .downloading, .ready: return
        default: break
        }
        state = .checking
        Task { @MainActor in
            do {
                let release = try await Self.latest()
                UserDefaults.standard.set(Date(), forKey: Self.lastCheckKey)
                guard Self.isNewer(release.version, than: Self.currentVersion) else {
                    state = .upToDate
                    return
                }
                state = .downloading(release.version)
                let app = try await Self.download(release)
                staged = app
                state = .ready(release.version)
                // 簽署身分相同才在背景直接換；不同的話權限會失效，等使用者按「更新」
                if !userAsked, Self.hasSameSigner(app) { install() }
            } catch {
                state = .failed((error as? Failure)?.text ?? "連不上 GitHub，稍後會再試。")
            }
        }
    }

    func install() {
        guard let new = staged else { return }
        let current = Bundle.main.bundleURL
        do {
            _ = try FileManager.default.replaceItemAt(current, withItemAt: new)
        } catch {
            staged = nil
            state = .failed("沒辦法替換 App，請到下載頁手動更新。")
            return
        }
        // 等這個程式結束後再開新版
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/bin/sh")
        p.arguments = ["-c", "while kill -0 \"$1\" 2>/dev/null; do sleep 0.2; done; open \"$2\"", "sh",
                       String(ProcessInfo.processInfo.processIdentifier), current.path]
        do { try p.run() } catch { return }
        NSApp.terminate(nil)
    }

    // MARK: 下載與檢查

    private struct Failure: Error { let text: String }
    private struct Release { let version: String, url: URL, sha256: String }

    private static func latest() async throws -> Release {
        struct Asset: Decodable { let name: String, browser_download_url: URL, digest: String? }
        struct Reply: Decodable { let tag_name: String, assets: [Asset] }
        // 測試時可用環境變數指到本機
        let feed = ProcessInfo.processInfo.environment["SMARTZHUYIN_UPDATE_FEED"]
            ?? "https://api.github.com/repos/MCkkkjese/Mac-SmartZhuyin/releases/latest"
        var request = URLRequest(url: URL(string: feed)!, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)
        request.setValue("SmartZhuyin", forHTTPHeaderField: "User-Agent")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw Failure(text: "GitHub 沒有回應，稍後會再試。") }
        let reply = try JSONDecoder().decode(Reply.self, from: data)
        guard let zip = reply.assets.first(where: { $0.name.hasPrefix("SmartZhuyin-") && $0.name.hasSuffix(".zip") }),
              let digest = zip.digest, digest.hasPrefix("sha256:")
        else { throw Failure(text: "新版的下載檔不完整，請到下載頁查看。") }
        let version = reply.tag_name.hasPrefix("v") ? String(reply.tag_name.dropFirst()) : reply.tag_name
        return Release(version: version, url: zip.browser_download_url, sha256: String(digest.dropFirst(7)))
    }

    static func isNewer(_ a: String, than b: String) -> Bool { a.compare(b, options: .numeric) == .orderedDescending }

    private static func download(_ release: Release) async throws -> URL {
        let (zip, response) = try await URLSession.shared.download(from: release.url)
        defer { try? FileManager.default.removeItem(at: zip) }
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw Failure(text: "下載失敗，稍後會再試。") }
        let hash = SHA256.hash(data: try Data(contentsOf: zip, options: .mappedIfSafe))
            .map { String(format: "%02x", $0) }.joined()
        guard hash == release.sha256 else { throw Failure(text: "下載的檔案不完整，已捨棄。") }

        // 解壓縮在 App 所在的磁碟，替換時才能直接換過去；App 放在唯讀位置時這裡就會失敗
        let dir: URL
        do {
            dir = try FileManager.default.url(for: .itemReplacementDirectory, in: .userDomainMask,
                                              appropriateFor: Bundle.main.bundleURL, create: true)
        } catch { throw Failure(text: "請先把智慧注音放進「應用程式」資料夾，才能自動更新。") }
        guard run("/usr/bin/ditto", ["-x", "-k", zip.path, dir.path]) else { throw Failure(text: "解壓縮失敗，已捨棄。") }

        let app = dir.appendingPathComponent("智慧注音.app")
        let info = NSDictionary(contentsOf: app.appendingPathComponent("Contents/Info.plist"))
        guard info?["CFBundleIdentifier"] as? String == Bundle.main.bundleIdentifier,
              info?["CFBundleShortVersionString"] as? String == release.version,
              isIntact(app)
        else { throw Failure(text: "新版沒有通過檢查，已捨棄。") }
        return app
    }

    private static func run(_ tool: String, _ args: [String]) -> Bool {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: tool)
        p.arguments = args
        guard (try? p.run()) != nil else { return false }
        p.waitUntilExit()
        return p.terminationStatus == 0
    }

    // MARK: 簽章

    private static func staticCode(_ url: URL) -> SecStaticCode? {
        var code: SecStaticCode?
        SecStaticCodeCreateWithPath(url as CFURL, [], &code)
        return code
    }

    /// 簽章完整、檔案沒有被改過
    private static func isIntact(_ app: URL) -> Bool {
        guard let code = staticCode(app) else { return false }
        let flags = SecCSFlags(rawValue: kSecCSCheckAllArchitectures | kSecCSCheckNestedCode | kSecCSStrictValidate)
        return SecStaticCodeCheckValidity(code, flags, nil) == errSecSuccess
    }

    /// 新版符合目前這份 App 的簽署身分（臨時簽署的版本每次都不同，會回傳 false）
    private static func hasSameSigner(_ app: URL) -> Bool {
        guard let mine = staticCode(Bundle.main.bundleURL), let new = staticCode(app) else { return false }
        var requirement: SecRequirement?
        guard SecCodeCopyDesignatedRequirement(mine, [], &requirement) == errSecSuccess, let requirement else { return false }
        return SecStaticCodeCheckValidity(new, [], requirement) == errSecSuccess
    }
}
