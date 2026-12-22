// 智慧注音：常駐在選單列。忘了切輸入法、用英文模式打出 su3cl3 時，
// 按快捷鍵就把框選的文字（沒框選就整個輸入框）轉成中文。Mac 內建的輸入法完全不動。
import AppKit
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate, NSMenuDelegate {
    private let model = AppModel()
    private var statusItem: NSStatusItem!
    private var window: NSWindow?
    private let fixItem = NSMenuItem(title: "", action: #selector(fixNow), keyEquivalent: "")

    func applicationDidFinishLaunching(_ notification: Notification) {
        buildMainMenu()
        buildStatusItem()
        model.hotKeys.action = { [weak self] in self?.fixNow() }
        model.registerHotKey()
        model.fixer.warmUp()
        SmartSync.syncIfNeeded()

        // 第一次開啟：預設登入時自動開啟，並顯示設定視窗
        let firstRun = !UserDefaults.standard.bool(forKey: "DidFirstRun")
        if firstRun {
            UserDefaults.standard.set(true, forKey: "DidFirstRun")
            model.setLaunchAtLogin(true)
        }
        if firstRun || !model.trusted || model.hotKeyFailed { showSettings() }
    }

    /// 從「應用程式」再點一次就打開設定
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showSettings()
        return false
    }

    // MARK: 選單列

    private func buildStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        setStatus("ㄓ")
        let m = NSMenu()
        m.delegate = self
        m.addItem(fixItem)
        m.addItem(.separator())
        m.addItem(withTitle: "設定…", action: #selector(showSettings), keyEquivalent: ",")
        m.addItem(.separator())
        m.addItem(withTitle: "結束智慧注音", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        for i in m.items where i.action != #selector(NSApplication.terminate(_:)) { i.target = self }
        statusItem.menu = m
    }

    func menuWillOpen(_ menu: NSMenu) { fixItem.title = "修正目前輸入框（\(model.hotKey.display)）" }

    private func setStatus(_ text: String) {
        statusItem.button?.title = text
        statusItem.button?.setAccessibilityLabel("智慧注音")
    }

    private func flash(_ text: String) {
        setStatus(text)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { self.setStatus("ㄓ") }
    }

    /// 沒有主選單的話，自己的設定視窗裡 ⌘A ⌘C ⌘V ⌘Z 不會動
    private func buildMainMenu() {
        let main = NSMenu(), app = NSMenu(), edit = NSMenu(title: "編輯")
        app.addItem(withTitle: "關閉視窗", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        edit.addItem(withTitle: "還原", action: Selector(("undo:")), keyEquivalent: "z")
        edit.addItem(withTitle: "剪下", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: "拷貝", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: "貼上", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(withTitle: "全選", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        for sub in [app, edit] {
            let i = NSMenuItem()
            i.submenu = sub
            main.addItem(i)
        }
        NSApp.mainMenu = main
    }

    // MARK: 動作

    @objc private func fixNow() {
        model.fixer.run { [weak self] outcome in
            guard let self else { return }
            switch outcome {
            case .fixed:
                self.flash("✓")
                SmartSync.syncIfNeeded()
            case .nothingToFix:
                self.flash("–")
            case .nothingCopied:
                self.flash("⚠")
            case .tooLong:
                self.flash("⚠")
                self.alert("內容太長了", "沒有框選時，最多只轉 \(TextFixer.wholeTextLimit) 個字，避免動到整份文件。請先框選要轉的部分。")
            case .needsPermission:
                self.flash("⚠")
                self.model.trusted = false
                self.showSettings()
            case .engineMissing:
                self.flash("⚠")
                self.alert("找不到詞庫", "App 檔案可能不完整，請重新安裝。")
            }
        }
    }

    private func alert(_ title: String, _ text: String) {
        NSApp.activate(ignoringOtherApps: true)
        let a = NSAlert()
        a.messageText = title
        a.informativeText = text
        a.runModal()
    }

    @objc private func showSettings() {
        model.refresh()
        if window == nil {
            let w = NSWindow(contentViewController: NSHostingController(rootView: SettingsView(model: model)))
            w.title = "智慧注音"
            w.styleMask = [.titled, .closable, .miniaturizable]
            w.isReleasedWhenClosed = false
            w.delegate = self
            w.center()
            window = w
        }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    func windowWillClose(_ notification: Notification) { model.stopRecording() }
}

@main
struct Main {
    static func main() {
        SmartSync.imeBundleID = Bundle.main.bundleIdentifier ?? "org.smartzhuyin.app"
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        app.run()
    }
}
