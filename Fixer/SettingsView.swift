// 設定視窗
import ServiceManagement
import SwiftUI

final class AppModel: ObservableObject {
    @Published var hotKey = HotKey.load()
    @Published var hotKeyFailed = false
    @Published var recording = false
    @Published var trusted = AXIsProcessTrusted()
    @Published var launchAtLogin = SMAppService.mainApp.status == .enabled
    @Published var autoSync = SmartSync.autoSyncEnabled
    @Published var syncing = false
    @Published var syncInfo = ""
    @Published private(set) var modes = UsageMode.saved
    @Published private(set) var imeEnabled = InputMethod.isEnabled

    let fixer = TextFixer()
    let hotKeys = HotKeyCenter()
    let updater = Updater()
    private var monitor: Any?
    /// 剛安裝、正在等使用者在系統設定按「允許」；一允許就切換過去
    private var selectWhenEnabled = false

    /// 沒有選「一鍵修正」就不佔用快捷鍵
    func registerHotKey() {
        hotKeys.unregister()
        hotKeyFailed = modes.contains(.fix) && !hotKeys.register(hotKey)
    }

    func startRecording() {
        guard monitor == nil else { return }
        recording = true
        hotKeys.unregister()
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] e in
            guard let self else { return e }
            if e.keyCode == 53 {  // Esc 取消
                self.stopRecording()
            } else if let k = HotKey(event: e) {
                self.hotKey = k
                k.save()
                self.stopRecording()
            } else {
                NSSound.beep()
            }
            return nil
        }
    }

    func stopRecording() {
        guard let m = monitor else { return }
        NSEvent.removeMonitor(m)
        monitor = nil
        recording = false
        registerHotKey()
    }

    func setLaunchAtLogin(_ on: Bool) {
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
        } catch {
            NSAlert(error: error).runModal()
        }
        launchAtLogin = SMAppService.mainApp.status == .enabled
    }

    /// 更換用法：智慧輸入法會安裝到系統，取消就移除；一鍵修正只決定快捷鍵有沒有作用。
    /// 失敗時維持原狀並回傳 false
    @discardableResult func setModes(_ new: Set<UsageMode>) -> Bool {
        guard !new.isEmpty else { return false }
        do {
            if new.contains(.ime) {
                if !modes.contains(.ime) || !InputMethod.isInstalled { try InputMethod.install() }
                selectWhenEnabled = !InputMethod.isEnabled
                if !InputMethod.isEnabled { InputMethod.requestEnable() } else if !modes.contains(.ime) { InputMethod.select() }
            } else {
                selectWhenEnabled = false
                try InputMethod.uninstall()
            }
        } catch {
            NSAlert(error: error).runModal()
            return false
        }
        UsageMode.saved = new
        modes = new
        registerHotKey()
        refresh()
        return true
    }

    /// 設定裡勾選或取消一種用法；至少要留一種
    func toggle(_ m: UsageMode) {
        let new = modes.symmetricDifference([m])
        if new.isEmpty { NSSound.beep() } else { setModes(new) }
    }

    func setAutoSync(_ on: Bool) {
        autoSync = on
        SmartSync.autoSyncEnabled = on
        // 輸入法有自己的設定檔，兩邊要一致
        CFPreferencesSetAppValue(SmartSync.autoSyncKey as CFString, on as CFBoolean, InputMethod.bundleID as CFString)
        CFPreferencesAppSynchronize(InputMethod.bundleID as CFString)
    }

    /// 再請系統詢問一次；一允許就切換過去
    func askToEnableIME() {
        selectWhenEnabled = true
        InputMethod.requestEnable()
    }

    func refresh() {
        trusted = AXIsProcessTrusted()
        imeEnabled = InputMethod.isEnabled
        if selectWhenEnabled && imeEnabled {
            selectWhenEnabled = false
            InputMethod.select()
        }
        launchAtLogin = SMAppService.mainApp.status == .enabled
        if let e = SmartSync.pref(SmartSync.lastSyncErrorKey) as? String {
            syncInfo = "同步有問題：\(e)"
        } else if let d = SmartSync.pref(SmartSync.lastSyncDateKey) as? Date {
            let n = (SmartSync.pref(SmartSync.lastSyncWordsKey) as? Int) ?? 0
            syncInfo = "已同步 \(n) 個詞，\(d.formatted(date: .abbreviated, time: .shortened))"
        } else {
            syncInfo = "還沒有同步過"
        }
    }

    func syncNow() {
        syncing = true
        DispatchQueue.global().async {
            _ = try? SmartSync.syncNow()
            DispatchQueue.main.async {
                self.syncing = false
                self.refresh()
            }
        }
    }

    func openAccessibility() {
        // 更新後簽章不同時，清單裡的舊項目開著也沒有作用；先清掉自己的舊紀錄，再重新加入清單
        if let id = Bundle.main.bundleIdentifier, !AXIsProcessTrusted() {
            let p = Process()
            p.executableURL = URL(fileURLWithPath: "/usr/bin/tccutil")
            p.arguments = ["reset", "Accessibility", id]
            if (try? p.run()) != nil { p.waitUntilExit() }
        }
        _ = AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: false] as CFDictionary)
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
    }

    func uninstall() {
        let a = NSAlert()
        a.messageText = "要移除智慧注音嗎？"
        a.informativeText = "會取消登入時自動開啟，並把 App、智慧輸入法和詞庫資料夾移到垃圾桶。Mac 內建輸入法不受影響。"
        a.addButton(withTitle: "取消")
        a.addButton(withTitle: "移除").hasDestructiveAction = true
        guard a.runModal() == .alertSecondButtonReturn else { return }
        try? SMAppService.mainApp.unregister()
        do { try InputMethod.uninstall() } catch { NSAlert(error: error).runModal(); return }
        let fm = FileManager.default
        try? fm.trashItem(at: SmartSync.dataFolder, resultingItemURL: nil)
        do {
            try fm.trashItem(at: Bundle.main.bundleURL, resultingItemURL: nil)
        } catch {
            NSAlert(error: error).runModal()
            return
        }
        NSApp.terminate(nil)
    }
}

struct SettingsView: View {
    @ObservedObject var model: AppModel
    @State private var sample = "su3cl3 ji3m/4iphone"
    @State private var result = ""

    var body: some View {
        VStack(spacing: 0) {
            header
            form
        }
        .frame(width: 520, height: 720)
        .onAppear { convertSample() }
        .onChange(of: sample) { _ in convertSample() }
        .onReceive(Timer.publish(every: 2, on: .main, in: .common).autoconnect()) { _ in
            model.refresh()
        }
    }

    private var header: some View {
        VStack(spacing: 4) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 88, height: 88)
                .accessibilityHidden(true)
            Text("智慧注音").font(.title2.bold())
            Link(destination: Updater.repository) {
                Label("github.com/MCkkkjese/Mac-SmartZhuyin", systemImage: "link")
            }
            .font(.callout)
        }
        .padding(.top, 16)
    }

    private var form: some View {
        Form {
            if model.modes.contains(.fix) && !model.trusted {
                Section {
                    HStack {
                        Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
                        Text("一鍵修正還差一個權限：「\(PermissionGuide.name)」").bold()
                        Spacer()
                        Button("打開系統設定") { model.openAccessibility() }
                    }
                    PermissionFacts()
                    PermissionWarningNote()
                    PermissionSteps()
                }
            }
            Section("使用方式（可以都選，至少留一種）") {
                VStack(spacing: 10) {
                    ForEach(UsageMode.allCases, id: \.self) { m in
                        UsageModeCard(mode: m, selected: model.modes.contains(m)) { model.toggle(m) }
                    }
                }
                if model.modes.contains(.ime) && !model.imeEnabled {
                    HStack {
                        Text("系統還沒啟用智慧注音輸入法。").foregroundStyle(.orange)
                        Spacer()
                        Button("啟用") { model.askToEnableIME() }
                    }
                }
            }
            Section {
                if model.modes.contains(.fix) {
                    LabeledContent("修正快捷鍵") {
                        HStack {
                            Button(model.recording ? "請按新的組合鍵…" : model.hotKey.display) {
                                model.recording ? model.stopRecording() : model.startRecording()
                            }
                            if model.hotKey != .standard && !model.recording {
                                Button("還原") {
                                    model.hotKey = .standard
                                    model.hotKey.save()
                                    model.registerHotKey()
                                }
                            }
                        }
                    }
                    if model.hotKeyFailed {
                        Text("這組快捷鍵被其他 App 佔用了，請換一組。").foregroundStyle(.red)
                    }
                }
                Toggle("登入時自動開啟", isOn: Binding(get: { model.launchAtLogin }, set: model.setLaunchAtLogin))
            } footer: {
                if model.modes.contains(.fix) {
                    Text("有框選文字就只轉那一段；沒框選就轉整個輸入框。轉錯了按 ⌘Z 還原。")
                }
            }
            Section("試試看") {
                TextField("按鍵", text: $sample)
                LabeledContent("結果") { Text(result).textSelection(.enabled) }
            }
            Section("常用詞") {
                Toggle("自動同步 Mac 內建注音學過的詞", isOn: Binding(get: { model.autoSync }, set: model.setAutoSync))
                HStack {
                    Text(model.syncInfo).font(.callout).foregroundStyle(.secondary)
                    Spacer()
                    Button("打開資料夾") { NSWorkspace.shared.open(SmartSync.dataFolder) }
                    Button("立即同步") { model.syncNow() }.disabled(model.syncing)
                }
            }
            UpdateSection(updater: model.updater)
            Section {
                HStack {
                    Button("移除智慧注音…") { model.uninstall() }
                    Spacer()
                    Button("結束") { NSApp.terminate(nil) }
                }
            }
        }
        .formStyle(.grouped)
    }

    private func convertSample() {
        let text = sample
        model.fixer.convert(text, selected: false) { r in
            if text == sample { result = r ?? text }
        }
    }
}

struct UpdateSection: View {
    @ObservedObject var updater: Updater

    var body: some View {
        Section("更新") {
            Toggle("自動更新", isOn: $updater.automatic)
            HStack {
                Text(status).font(.callout).foregroundStyle(.secondary)
                Spacer()
                switch updater.state {
                case .ready: Button("更新並重新開啟") { updater.install() }
                case .failed:
                    Button("下載頁") { NSWorkspace.shared.open(Updater.releasesPage) }
                    Button("再試一次") { updater.check(userAsked: true) }
                default:
                    Button("檢查更新") { updater.check(userAsked: true) }.disabled(busy)
                }
            }
        }
    }

    private var busy: Bool {
        switch updater.state {
        case .checking, .downloading: return true
        default: return false
        }
    }

    private var status: String {
        let v = "目前版本 \(Updater.currentVersion)"
        switch updater.state {
        case .idle: return v
        case .checking: return "正在檢查…"
        case .upToDate: return v + "，已經是最新版"
        case .downloading(let n): return "正在下載 \(n)…"
        case .ready(let n): return "\(n) 已經下載好了"
        case .failed(let text): return text
        }
    }
}
