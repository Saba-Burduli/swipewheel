// Draws the app icon. Run from the project folder: swift scripts/make-icon.swift
import AppKit

func draw(_ size: Int) -> Data {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size, bitsPerSample: 8, samplesPerPixel: 4,
                               hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    let graphics = NSGraphicsContext(bitmapImageRep: rep)!
    NSGraphicsContext.current = graphics
    let context = graphics.cgContext
    context.scaleBy(x: CGFloat(size) / 1024, y: CGFloat(size) / 1024)

    func color(_ hex: Int, _ alpha: CGFloat = 1) -> NSColor {
        NSColor(srgbRed: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: alpha)
    }
    func rounded(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat) -> NSBezierPath {
        NSBezierPath(roundedRect: NSRect(x: x, y: y, width: w, height: h), xRadius: r, yRadius: r)
    }
    func shadow(_ alpha: CGFloat, _ blur: CGFloat, _ drop: CGFloat, _ body: () -> Void) {
        context.saveGState()
        context.setShadow(offset: CGSize(width: 0, height: -drop * CGFloat(size) / 1024), blur: blur * CGFloat(size) / 1024, color: NSColor.black.withAlphaComponent(alpha).cgColor)
        body()
        context.restoreGState()
    }

    let tile = rounded(100, 100, 824, 824, 186)
    shadow(0.3, 24, 10) { color(0x2B3FD6).setFill(); tile.fill() }
    NSGradient(starting: color(0x2A2FC9), ending: color(0x1FB6E8))!.draw(in: tile, angle: 65)

    // The swipe: three chevrons that get stronger as they speed up.
    for (index, alpha) in [0.35, 0.65, 1.0].enumerated() {
        let y = 690 + CGFloat(index) * 62
        let chevron = NSBezierPath()
        chevron.move(to: NSPoint(x: 432, y: y - 42))
        chevron.line(to: NSPoint(x: 512, y: y + 22))
        chevron.line(to: NSPoint(x: 592, y: y - 42))
        chevron.lineWidth = 36
        chevron.lineCapStyle = .round
        chevron.lineJoinStyle = .round
        color(0xFFFFFF, alpha).setStroke()
        chevron.stroke()
    }

    // The mouse.
    let body = rounded(362, 178, 300, 424, 150)
    shadow(0.28, 36, 16) { NSColor.white.setFill(); body.fill() }
    NSGradient(starting: color(0xDDE6F7), ending: .white)!.draw(in: body, angle: 90)
    NSGradient(starting: color(0x2A2FC9), ending: color(0x1FB6E8))!.draw(in: rounded(486, 416, 52, 118, 26), angle: 90)

    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

let files = FileManager.default
let set = files.temporaryDirectory.appendingPathComponent("Swipewheel-\(ProcessInfo.processInfo.processIdentifier).iconset")
try files.createDirectory(at: set, withIntermediateDirectories: true)
defer { try? files.removeItem(at: set) }
for points in [16, 32, 128, 256, 512] {
    try draw(points).write(to: set.appendingPathComponent("icon_\(points)x\(points).png"))
    try draw(points * 2).write(to: set.appendingPathComponent("icon_\(points)x\(points)@2x.png"))
}
try draw(256).write(to: URL(fileURLWithPath: "Resources/icon.png"))
let iconutil = Process()
iconutil.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
iconutil.arguments = ["-c", "icns", set.path, "-o", "Resources/AppIcon.icns"]
try iconutil.run()
iconutil.waitUntilExit()
print(iconutil.terminationStatus == 0 ? "Wrote Resources/AppIcon.icns and Resources/icon.png" : "iconutil failed")
