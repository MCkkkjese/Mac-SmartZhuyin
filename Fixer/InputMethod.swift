// 用法「智慧輸入法」：輸入法包在 App 裡，選了才安裝，取消就移除
import AppKit
import Carbon

/// 兩種用法可以只選一種，也可以都選
enum UsageMode: String, CaseIterable {
    /// 安裝智慧輸入法，打字時自動判斷
    case ime
    /// 打成亂碼時，按快捷鍵修正
    case fix

    private static let key = "UsageModes"
    /// 空的代表還沒選過
    static var saved: Set<UsageMode> {
        get {
            let d = UserDefaults.standard
            // 早期版本只能選一種，記在 UsageMode
            let names = d.stringArray(forKey: key) ?? d.string(forKey: "UsageMode").map { [$0] } ?? []
            return Set(names.compactMap(UsageMode.init))
        }
        set { UserDefaults.standard.set(newValue.map(\.rawValue).sorted(), forKey: key) }
    }
}

enum InputMethod {
    static let bundleID = "org.smartzhuyin.inputmethod.SmartZhuyin"
    private static let modeID = bundleID + ".Bopomofo"

    static let bundled = Bundle.main.bundleURL.appendingPathComponent("Contents/Helpers/SmartZhuyin.app")
    static let installed = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Library/Input Methods/SmartZhuyin.app")

    static var isInstalled: Bool { FileManager.default.fileExists(atPath: installed.path) }

    /// 已經出現在系統的輸入法選單。模式本身一裝好就標示為啟用，要看輸入法本體才準
    static var isEnabled: Bool { isInstalled && (parent.map { flag($0, kTISPropertyInputSourceIsEnabled) } ?? false) }

    static func install() throws {
        let fm = FileManager.default
        try fm.createDirectory(at: installed.deletingLastPathComponent(), withIntermediateDirectories: true)
        terminate()
        if isInstalled { try fm.removeItem(at: installed) }
        try fm.copyItem(at: bundled, to: installed)
        // 使用者已經允許過外層的 App；複製出去的這份是它的一部分，不需要再被擋一次
        clearQuarantine(installed)
        TISRegisterInputSource(installed as CFURL)
    }

    /// 請系統啟用。macOS 會打開「系統設定」詢問使用者，所以只在還沒啟用時呼叫。
    /// 使用者按一次「允許」只算一個項目，所以只要求輸入法本體；模式在 Info.plist 已設為預設啟用
    static func requestEnable() {
        guard !isEnabled else { return }
        // 系統設定如果已經停在「鍵盤」頁，詢問不會跳出來；先關掉，讓系統重新打開
        let settings = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.systempreferences")
        settings.forEach { $0.terminate() }
        DispatchQueue.main.asyncAfter(deadline: .now() + (settings.isEmpty ? 0 : 1.5)) {
            if let parent { TISEnableInputSource(parent) }
        }
    }

    /// 切換到智慧輸入法；還沒被允許時不做任何事
    static func select() {
        guard isEnabled, let smart = mode(modeID) else { return }
        // 以前停用過的話，模式不會跟著預設值打開
        if !flag(smart, kTISPropertyInputSourceIsEnabled) { TISEnableInputSource(smart) }
        TISSelectInputSource(smart)
    }

    /// App 更新後，把已安裝的輸入法換成同一版
    static func updateIfNeeded() {
        guard isInstalled, let new = version(bundled), new != version(installed) else { return }
        do { try install() } catch { NSLog("SmartZhuyin: 更新輸入法失敗 \(error)") }
    }

    static func uninstall() throws {
        guard isInstalled else { return }
        // 只停用本體；模式也停用的話，下次安裝要使用者多允許一次
        if let parent { TISDisableInputSource(parent) }
        terminate()
        try FileManager.default.trashItem(at: installed, resultingItemURL: nil)
    }

    private static func version(_ url: URL) -> String? {
        // 不用 Bundle(url:)，它會快取舊內容
        NSDictionary(contentsOf: url.appendingPathComponent("Contents/Info.plist"))?["CFBundleVersion"] as? String
    }

    private static func sources() -> [TISInputSource] {
        let filter = [kTISPropertyBundleID as String: bundleID] as CFDictionary
        return TISCreateInputSourceList(filter, true)?.takeRetainedValue() as? [TISInputSource] ?? []
    }

    /// 輸入法本體（底下才是各個模式）
    private static var parent: TISInputSource? {
        sources().first { text($0, kTISPropertyInputSourceID) == bundleID }
    }

    /// 系統會改寫模式的 InputSourceID，要用 InputModeID 比對
    private static func mode(_ id: String) -> TISInputSource? {
        sources().first { text($0, kTISPropertyInputModeID) == id }
    }

    private static func text(_ s: TISInputSource, _ key: CFString) -> String? {
        guard let p = TISGetInputSourceProperty(s, key) else { return nil }
        return Unmanaged<CFString>.fromOpaque(p).takeUnretainedValue() as String
    }

    private static func flag(_ s: TISInputSource, _ key: CFString) -> Bool {
        guard let p = TISGetInputSourceProperty(s, key) else { return false }
        return CFBooleanGetValue(Unmanaged<CFBoolean>.fromOpaque(p).takeUnretainedValue())
    }

    private static func terminate() {
        let apps = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID)
        apps.forEach { $0.forceTerminate() }
        if !apps.isEmpty { Thread.sleep(forTimeInterval: 0.5) }
    }

    private static func clearQuarantine(_ url: URL) {
        let files = FileManager.default.enumerator(at: url, includingPropertiesForKeys: nil)?.allObjects as? [URL] ?? []
        for f in [url] + files { removexattr(f.path, "com.apple.quarantine", XATTR_NOFOLLOW) }
    }
}
