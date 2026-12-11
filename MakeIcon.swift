import AppKit
import Foundation

let destination = CommandLine.arguments[1]
try FileManager.default.createDirectory(atPath: destination, withIntermediateDirectories: true)
let image = NSImage(size: NSSize(width: 1024, height: 1024))
image.lockFocus()
let background = NSBezierPath(roundedRect: NSRect(x: 62, y: 62, width: 900, height: 900), xRadius: 200, yRadius: 200)
NSGradient(starting: NSColor(calibratedRed: 0.05, green: 0.28, blue: 0.38, alpha: 1), ending: NSColor(calibratedRed: 0.08, green: 0.72, blue: 0.65, alpha: 1))!.draw(in: background, angle: 45)
NSColor.white.withAlphaComponent(0.3).setFill()
NSBezierPath(roundedRect: NSRect(x: 255, y: 285, width: 395, height: 510), xRadius: 42, yRadius: 42).fill()
NSColor.white.setFill()
NSBezierPath(roundedRect: NSRect(x: 365, y: 220, width: 395, height: 510), xRadius: 42, yRadius: 42).fill()
NSColor(calibratedRed: 0.05, green: 0.40, blue: 0.46, alpha: 1).setFill()
for y in [560, 470, 380] {
    NSBezierPath(roundedRect: NSRect(x: 435, y: y, width: y == 380 ? 145 : 250, height: 26), xRadius: 13, yRadius: 13).fill()
}
image.unlockFocus()
for size in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let pixels = size * scale
        let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
        image.draw(in: NSRect(x: 0, y: 0, width: pixels, height: pixels))
        NSGraphicsContext.restoreGraphicsState()
        let suffix = scale == 2 ? "@2x" : ""
        try bitmap.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: destination).appendingPathComponent("icon_\(size)x\(size)\(suffix).png"))
    }
}
