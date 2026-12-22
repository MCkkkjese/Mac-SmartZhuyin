// 產生 App 圖示：swift make_icon.swift <輸出.png>（1024×1024）
// 白色鍵帽上的「ㄓ」，右上角橘色是四聲「ˋ」── ㄓㄨˋ（注）。
import AppKit

let size = 1024
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size, bitsPerSample: 8, samplesPerPixel: 4,
                           hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

func color(_ hex: Int, _ a: CGFloat = 1) -> NSColor {
    NSColor(deviceRed: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: a)
}
func rounded(_ r: NSRect, _ radius: CGFloat) -> NSBezierPath { NSBezierPath(roundedRect: r, xRadius: radius, yRadius: radius) }
func withShadow(_ c: NSColor, _ blur: CGFloat, _ dy: CGFloat, _ draw: () -> Void) {
    NSGraphicsContext.saveGraphicsState()
    let s = NSShadow()
    s.shadowColor = c
    s.shadowBlurRadius = blur
    s.shadowOffset = NSSize(width: 0, height: dy)
    s.set()
    draw()
    NSGraphicsContext.restoreGraphicsState()
}

// 底板（macOS 圖示格線：824 見方）
let plate = rounded(NSRect(x: 100, y: 100, width: 824, height: 824), 186)
withShadow(color(0x000000, 0.3), 24, -12) { color(0x0E6B62).setFill(); plate.fill() }
NSGradient(starting: color(0x1FA391), ending: color(0x0B5A58))!.draw(in: plate, angle: -90)

// 鍵帽：側面與頂面
withShadow(color(0x03302F, 0.55), 40, -22) { color(0xB9CFC9).setFill(); rounded(NSRect(x: 232, y: 208, width: 560, height: 580), 112).fill() }
let top = rounded(NSRect(x: 232, y: 256, width: 560, height: 532), 108)
NSGradient(starting: color(0xFFFFFF), ending: color(0xEEF4F1))!.draw(in: top, angle: -90)

// ㄓ：把字形轉成路徑，置中在鍵帽頂面
let font = NSFont(name: "PingFangTC-Semibold", size: 400) ?? NSFont.boldSystemFont(ofSize: 400)
let line = CTLineCreateWithAttributedString(NSAttributedString(string: "ㄓ", attributes: [.font: font, .foregroundColor: color(0x0A3F3F)]))
let ctx = NSGraphicsContext.current!.cgContext
let b = CTLineGetImageBounds(line, ctx)
ctx.textPosition = CGPoint(x: 486 - b.midX, y: 512 - b.midY)
CTLineDraw(line, ctx)

// ˋ
let tone = NSBezierPath()
tone.move(to: NSPoint(x: 668, y: 716))
tone.line(to: NSPoint(x: 724, y: 640))
tone.lineWidth = 46
tone.lineCapStyle = .round
color(0xF2762E).setStroke()
tone.stroke()

NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
