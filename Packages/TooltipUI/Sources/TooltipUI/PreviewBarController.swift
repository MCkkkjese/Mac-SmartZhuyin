// 智慧注音：打字時顯示在文字下方的預覽欄。
// 文字裡先顯示按下的英文字母，這裡顯示它們拼成的注音；判斷是英文時標示「英文」。

import Cocoa

public class PreviewBarController: NSWindowController {
    private let label = NSTextField(labelWithString: "")
    private let badge = NSTextField(labelWithString: "")
    private let background = NSVisualEffectView()

    public init() {
        let panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 80, height: 34),
            styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.level = NSWindow.Level(Int(kCGPopUpMenuWindowLevel) + 1)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.ignoresMouseEvents = true

        background.material = .menu
        background.state = .active
        background.wantsLayer = true
        background.layer?.cornerRadius = 8
        background.layer?.masksToBounds = true
        label.font = .systemFont(ofSize: 18, weight: .medium)
        label.textColor = .labelColor
        badge.font = .systemFont(ofSize: 12)
        badge.textColor = .secondaryLabelColor
        background.addSubview(label)
        background.addSubview(badge)
        panel.contentView = background
        super.init(window: panel)
    }

    public required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    /// - Parameter lineRect: 游標所在那一行的位置（螢幕座標）
    public func show(text: String, badge badgeText: String, below lineRect: NSRect) {
        guard let window else { return }
        label.stringValue = text
        badge.stringValue = badgeText
        label.sizeToFit()
        badge.sizeToFit()

        let height: CGFloat = 34
        var x: CGFloat = 10
        label.setFrameOrigin(NSPoint(x: x, y: (height - label.frame.height) / 2))
        x += label.frame.width
        badge.isHidden = badgeText.isEmpty
        if !badgeText.isEmpty {
            x += text.isEmpty ? 0 : 8
            badge.setFrameOrigin(NSPoint(x: x, y: (height - badge.frame.height) / 2))
            x += badge.frame.width
        }
        let size = NSSize(width: x + 10, height: height)

        let screen = NSScreen.screens.first { $0.frame.contains(lineRect.origin) } ?? NSScreen.main
        let visible = screen?.visibleFrame ?? .zero
        var origin = NSPoint(x: lineRect.minX, y: lineRect.minY - 6 - height)
        // 下方放不下就放到文字上方
        if origin.y < visible.minY { origin.y = lineRect.maxY + 6 }
        origin.x = max(visible.minX, min(origin.x, visible.maxX - size.width))
        window.setFrame(NSRect(origin: origin, size: size), display: true)
        window.orderFront(nil)
    }

    public func hide() { window?.orderOut(nil) }
}
