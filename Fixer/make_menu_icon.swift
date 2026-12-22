// 產生輸入法選單的小圖示：swift make_menu_icon.swift <輸出資料夾>
// App 圖示直接縮到 16 點會糊掉，所以重畫：綠底、白色「ㄓ」、橘色四聲
import AppKit

func color(_ hex: Int) -> NSColor {
    NSColor(deviceRed: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: 1)
}
for scale in [1, 2] {
    let px = 16 * scale
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8, samplesPerPixel: 4,
                               hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    rep.size = NSSize(width: 16, height: 16)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let plate = NSBezierPath(roundedRect: NSRect(x: 0, y: 0, width: 16, height: 16), xRadius: 3.6, yRadius: 3.6)
    NSGradient(starting: color(0x1A9484), ending: color(0x0B5A58))!.draw(in: plate, angle: -90)
    let font = NSFont(name: "PingFangTC-Semibold", size: 12.5) ?? .boldSystemFont(ofSize: 12.5)
    let line = CTLineCreateWithAttributedString(NSAttributedString(string: "ㄓ", attributes: [.font: font, .foregroundColor: NSColor.white]))
    let box = CTLineGetBoundsWithOptions(line, .useGlyphPathBounds)
    let ctx = NSGraphicsContext.current!.cgContext
    ctx.textPosition = CGPoint(x: 7.1 - box.midX, y: 7.3 - box.midY)
    CTLineDraw(line, ctx)
    let tone = NSBezierPath()
    tone.move(to: NSPoint(x: 12.2, y: 14))
    tone.line(to: NSPoint(x: 13.9, y: 11.8))
    tone.lineWidth = 1.7
    tone.lineCapStyle = .round
    color(0xFF8A3D).setStroke()
    tone.stroke()
    NSGraphicsContext.restoreGraphicsState()
    let name = scale == 1 ? "SmartZhuyinMenu.tiff" : "SmartZhuyinMenu@2x.tiff"
    try! rep.tiffRepresentation(using: .lzw, factor: 0)!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]).appendingPathComponent(name))
}
