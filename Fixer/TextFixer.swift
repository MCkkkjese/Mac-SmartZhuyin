// 修正流程：讀選取文字（沒選就全選）→ 複製 → 轉換 → 貼回 → 還原剪貼簿
import AppKit
import ApplicationServices
import Carbon

enum FixOutcome {
    case fixed, nothingToFix, nothingCopied, tooLong, needsPermission, engineMissing
}

/// 轉換引擎：詞庫啟動時載入一次，之後常駐。只在 TextFixer 的佇列上使用。
final class Engine {
    private let handle: OpaquePointer
    private var userPhrasesDate: Date?

    init?() {
        guard let data = Bundle.main.path(forResource: "data", ofType: "txt"), let h = zf_create(data) else { return nil }
        handle = h
    }

    func convert(_ text: String, selected: Bool) -> String? {
        reloadUserPhrasesIfChanged()
        guard let p = zf_fix(handle, text, selected) else { return nil }
        defer { zf_free_string(p) }
        return String(cString: p)
    }

    private func reloadUserPhrasesIfChanged() {
        let path = SmartSync.userPhrasesFile.path
        let date = (try? FileManager.default.attributesOfItem(atPath: path))?[.modificationDate] as? Date
        guard let date, date != userPhrasesDate else { return }
        userPhrasesDate = date
        zf_load_user_phrases(handle, path)
    }
}

final class TextFixer {
    /// 沒框選時的上限，避免不小心把整份長文件換成純文字
    static let wholeTextLimit = 5000

    private let queue = DispatchQueue(label: "fixer", qos: .userInitiated)
    private lazy var engine = Engine()
    private var busy = false  // 只在主執行緒讀寫

    func warmUp() { queue.async { _ = self.engine } }

    func convert(_ text: String, selected: Bool, done: @escaping (String?) -> Void) {
        queue.async {
            let r = self.engine?.convert(text, selected: selected)
            DispatchQueue.main.async { done(r) }
        }
    }

    func run(done: @escaping (FixOutcome) -> Void) {
        guard !busy else { return }
        guard AXIsProcessTrusted() else { return done(.needsPermission) }
        busy = true
        queue.async {
            let outcome = self.fixFocusedText()
            DispatchQueue.main.async {
                self.busy = false
                done(outcome)
            }
        }
    }

    private func fixFocusedText() -> FixOutcome {
        guard let engine else { return .engineMissing }
        waitForModifierRelease()
        let pb = NSPasteboard.general
        let saved = savePasteboard(pb)
        defer { restorePasteboard(pb, saved) }

        var selected = true
        var text: String?
        if let selection = focusedSelectedText() {
            selected = !selection.isEmpty
            if selected { text = copy(pb) }
        } else {
            // 有些 App（Chrome、Electron 類）問不到選取狀態：直接複製看看有沒有東西。
            // 編輯器在沒選取時會複製「整行＋換行」，那不算選取。
            text = copy(pb)
            if let t = text, t.hasSuffix("\n"), !t.dropLast().contains("\n") { text = nil }
            selected = text != nil
        }
        if !selected {
            sendKey(kVK_ANSI_A, .maskCommand)
            Thread.sleep(forTimeInterval: 0.08)
            text = copy(pb)
        }
        guard let text, !text.isEmpty else { return .nothingCopied }

        if !selected && text.count > Self.wholeTextLimit {
            sendKey(kVK_RightArrow, [])
            return .tooLong
        }
        guard let fixed = engine.convert(text, selected: selected) else {
            if !selected { sendKey(kVK_RightArrow, []) }  // 取消全選，游標放到最後
            return .nothingToFix
        }
        pb.clearContents()
        let item = NSPasteboardItem()
        item.setString(fixed, forType: .string)
        // 請剪貼簿管理工具不要記錄這次暫時的內容
        item.setString("", forType: NSPasteboard.PasteboardType("org.nspasteboard.TransientType"))
        pb.writeObjects([item])
        sendKey(kVK_ANSI_V, .maskCommand)
        Thread.sleep(forTimeInterval: 0.5)  // 等對方貼完再還原剪貼簿
        return .fixed
    }

    private func copy(_ pb: NSPasteboard) -> String? {
        let before = pb.changeCount
        sendKey(kVK_ANSI_C, .maskCommand)
        guard waitForPasteboardChange(pb, from: before) else { return nil }
        // 選到的是檔案（Finder）就不要動
        if pb.types?.contains(.fileURL) == true { return nil }
        return pb.string(forType: .string)
    }

    // MARK: 小工具

    /// nil = 這個 App 不提供選取狀態；空字串 = 確定沒有選取
    private func focusedSelectedText() -> String? {
        var focused: CFTypeRef?
        guard AXUIElementCopyAttributeValue(AXUIElementCreateSystemWide(), kAXFocusedUIElementAttribute as CFString, &focused) == .success,
              let focused, CFGetTypeID(focused) == AXUIElementGetTypeID() else { return nil }
        var sel: CFTypeRef?
        guard AXUIElementCopyAttributeValue(focused as! AXUIElement, kAXSelectedTextAttribute as CFString, &sel) == .success else {
            return nil
        }
        return sel as? String
    }

    private func waitForModifierRelease() {
        let mods: CGEventFlags = [.maskCommand, .maskControl, .maskAlternate, .maskShift]
        for _ in 0..<75 {
            if CGEventSource.flagsState(.combinedSessionState).intersection(mods).isEmpty { return }
            Thread.sleep(forTimeInterval: 0.02)
        }
    }

    private func sendKey(_ key: Int, _ flags: CGEventFlags) {
        let src = CGEventSource(stateID: .combinedSessionState)
        for down in [true, false] {
            let e = CGEvent(keyboardEventSource: src, virtualKey: CGKeyCode(key), keyDown: down)
            e?.flags = flags
            e?.post(tap: .cghidEventTap)
            Thread.sleep(forTimeInterval: 0.01)
        }
    }

    private func waitForPasteboardChange(_ pb: NSPasteboard, from count: Int) -> Bool {
        for _ in 0..<24 {
            if pb.changeCount != count { return true }
            Thread.sleep(forTimeInterval: 0.025)
        }
        return false
    }

    private func savePasteboard(_ pb: NSPasteboard) -> [[NSPasteboard.PasteboardType: Data]] {
        (pb.pasteboardItems ?? []).map { item in
            var d: [NSPasteboard.PasteboardType: Data] = [:]
            for t in item.types { if let v = item.data(forType: t) { d[t] = v } }
            return d
        }
    }

    private func restorePasteboard(_ pb: NSPasteboard, _ saved: [[NSPasteboard.PasteboardType: Data]]) {
        pb.clearContents()
        let items = saved.map { dict -> NSPasteboardItem in
            let it = NSPasteboardItem()
            for (t, v) in dict { it.setData(v, forType: t) }
            return it
        }
        if !items.isEmpty { pb.writeObjects(items) }
    }
}
