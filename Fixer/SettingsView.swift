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

    let fixer = TextFixer()
    let hotKeys = HotKeyCenter()
    private var monitor: Any?

    func registerHotKey() { hotKeyFailed = !hotKeys.register(hotKey) }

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

    func refresh() {
        trusted = AXIsProcessTrusted()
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
        // 讓 App 出現在清單裡，再打開那一頁
        _ = AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: false] as CFDictionary)
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
    }

    func uninstall() {
        let a = NSAlert()
        a.messageText = "要移除智慧注音嗎？"
        a.informativeText = "會取消登入時自動開啟，並把 App 和詞庫資料夾移到垃圾桶。Mac 內建輸入法不受影響。"
        a.addButton(withTitle: "取消")
        a.addButton(withTitle: "移除").hasDestructiveAction = true
        guard a.runModal() == .alertSecondButtonReturn else { return }
        try? SMAppService.mainApp.unregister()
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
        .frame(width: 480, height: 680)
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
            Text("打成亂碼？按一下就變回中文").font(.callout).foregroundStyle(.secondary)
        }
        .padding(.top, 16)
    }

    private var form: some View {
        Form {
            if !model.trusted {
                Section {
                    HStack {
                        Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
                        VStack(alignment: .leading) {
                            Text("還差一步：打開「輔助使用」權限").bold()
                            Text("在清單裡打開「智慧注音」，才能替你讀取和貼回文字。").font(.callout).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button("打開設定") { model.openAccessibility() }
                    }
                }
            }
            Section {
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
                Toggle("登入時自動開啟", isOn: Binding(get: { model.launchAtLogin }, set: model.setLaunchAtLogin))
            } footer: {
                Text("有框選文字就只轉那一段；沒框選就轉整個輸入框。轉錯了按 ⌘Z 還原。")
            }
            Section("試試看") {
                TextField("按鍵", text: $sample)
                LabeledContent("結果") { Text(result).textSelection(.enabled) }
            }
            Section("常用詞") {
                Toggle("自動同步 Mac 內建注音學過的詞", isOn: Binding(get: { model.autoSync }, set: {
                    model.autoSync = $0
                    SmartSync.autoSyncEnabled = $0
                }))
                HStack {
                    Text(model.syncInfo).font(.callout).foregroundStyle(.secondary)
                    Spacer()
                    Button("打開資料夾") { NSWorkspace.shared.open(SmartSync.dataFolder) }
                    Button("立即同步") { model.syncNow() }.disabled(model.syncing)
                }
            }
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
