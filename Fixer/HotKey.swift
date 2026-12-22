// 全域快捷鍵：儲存、註冊、顯示
import AppKit
import Carbon

struct HotKey: Equatable {
    var keyCode: UInt32
    var modifiers: UInt32  // Carbon 修飾鍵
    var label: String      // 按鍵本身的顯示文字，例如 Z

    static let standard = HotKey(keyCode: UInt32(kVK_ANSI_Z), modifiers: UInt32(controlKey | optionKey), label: "Z")

    var display: String {
        var s = ""
        if modifiers & UInt32(controlKey) != 0 { s += "⌃" }
        if modifiers & UInt32(optionKey) != 0 { s += "⌥" }
        if modifiers & UInt32(shiftKey) != 0 { s += "⇧" }
        if modifiers & UInt32(cmdKey) != 0 { s += "⌘" }
        return s + label
    }

    static func load() -> HotKey {
        let d = UserDefaults.standard
        guard let label = d.string(forKey: "HotKeyLabel") else { return standard }
        return HotKey(keyCode: UInt32(d.integer(forKey: "HotKeyCode")), modifiers: UInt32(d.integer(forKey: "HotKeyModifiers")), label: label)
    }

    func save() {
        let d = UserDefaults.standard
        d.set(Int(keyCode), forKey: "HotKeyCode")
        d.set(Int(modifiers), forKey: "HotKeyModifiers")
        d.set(label, forKey: "HotKeyLabel")
    }

    /// 至少要有 ⌃、⌥ 或 ⌘，避免把一般打字鍵吃掉；F1–F20 可以單獨用
    init?(event: NSEvent) {
        let f = event.modifierFlags
        var m = 0
        if f.contains(.control) { m |= controlKey }
        if f.contains(.option) { m |= optionKey }
        if f.contains(.command) { m |= cmdKey }
        let special = Self.specialKeys[Int(event.keyCode)]
        guard m != 0 || special?.hasPrefix("F") == true else { return nil }
        if f.contains(.shift) { m |= shiftKey }
        // 用目前按鍵的英文字，不受注音輸入法影響
        let char = Self.latinLabel(event.keyCode)
        guard let label = special ?? char, !label.isEmpty else { return nil }
        self.init(keyCode: UInt32(event.keyCode), modifiers: UInt32(m), label: label)
    }

    init(keyCode: UInt32, modifiers: UInt32, label: String) {
        self.keyCode = keyCode
        self.modifiers = modifiers
        self.label = label
    }

    private static let specialKeys: [Int: String] = [
        kVK_Space: "空白", kVK_Return: "↩", kVK_Tab: "⇥", kVK_Delete: "⌫",
        kVK_LeftArrow: "←", kVK_RightArrow: "→", kVK_UpArrow: "↑", kVK_DownArrow: "↓",
        kVK_F1: "F1", kVK_F2: "F2", kVK_F3: "F3", kVK_F4: "F4", kVK_F5: "F5", kVK_F6: "F6", kVK_F7: "F7",
        kVK_F8: "F8", kVK_F9: "F9", kVK_F10: "F10", kVK_F11: "F11", kVK_F12: "F12", kVK_F13: "F13",
        kVK_F14: "F14", kVK_F15: "F15", kVK_F16: "F16", kVK_F17: "F17", kVK_F18: "F18", kVK_F19: "F19", kVK_F20: "F20",
    ]

    private static func latinLabel(_ code: UInt16) -> String? {
        guard let src = TISCopyCurrentASCIICapableKeyboardLayoutInputSource()?.takeRetainedValue(),
              let p = TISGetInputSourceProperty(src, kTISPropertyUnicodeKeyLayoutData) else { return nil }
        let data = Unmanaged<CFData>.fromOpaque(p).takeUnretainedValue() as Data
        var dead: UInt32 = 0, len = 0
        var chars = [UniChar](repeating: 0, count: 4)
        data.withUnsafeBytes { raw in
            _ = UCKeyTranslate(raw.bindMemory(to: UCKeyboardLayout.self).baseAddress!, code, UInt16(kUCKeyActionDisplay), 0,
                               UInt32(LMGetKbdType()), OptionBits(kUCKeyTranslateNoDeadKeysBit), &dead, 4, &len, &chars)
        }
        return String(utf16CodeUnits: chars, count: len).uppercased()
    }
}

final class HotKeyCenter {
    var action: () -> Void = {}
    private var ref: EventHotKeyRef?

    init() {
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, _, me in
            Unmanaged<HotKeyCenter>.fromOpaque(me!).takeUnretainedValue().action()
            return noErr
        }, 1, &spec, Unmanaged.passUnretained(self).toOpaque(), nil)
    }

    func register(_ key: HotKey) -> Bool {
        unregister()
        let id = EventHotKeyID(signature: OSType(0x535A5946), id: 1)
        return RegisterEventHotKey(key.keyCode, key.modifiers, id, GetApplicationEventTarget(), 0, &ref) == noErr
    }

    func unregister() {
        if let ref { UnregisterEventHotKey(ref) }
        ref = nil
    }
}
