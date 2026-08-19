import AppKit
import Foundation

let sizes: [CGFloat] = [16, 32, 64, 128, 256, 512, 1024]
let outDir = URL(fileURLWithPath: CommandLine.arguments.count > 1
    ? CommandLine.arguments[1]
    : FileManager.default.currentDirectoryPath)

func drawIcon(size: CGFloat) -> NSImage {
    let image = NSImage(size: NSSize(width: size, height: size))
    image.lockFocus()
    let rect = NSRect(x: 0, y: 0, width: size, height: size)

    NSColor(calibratedRed: 0.10, green: 0.10, blue: 0.11, alpha: 1).setFill()
    rect.fill()

    let s = size
    let cx = s / 2
    let cy = s / 2 + s * 0.02
    let gold = NSColor(calibratedRed: 0.98, green: 0.78, blue: 0.18, alpha: 1)
    let ink = NSColor(calibratedRed: 0.10, green: 0.10, blue: 0.11, alpha: 1)

    func ring(_ radius: CGFloat, line: CGFloat, alpha: CGFloat) {
        let path = NSBezierPath(ovalIn: NSRect(x: cx - radius, y: cy - radius, width: radius * 2, height: radius * 2))
        path.lineWidth = line
        gold.withAlphaComponent(alpha).setStroke()
        path.stroke()
    }

    let outer = s * 0.32
    ring(outer, line: max(1.5, s * 0.028), alpha: 1)
    ring(outer * 0.72, line: max(1.2, s * 0.018), alpha: 0.55)
    ring(outer * 0.46, line: max(1, s * 0.014), alpha: 0.35)

    let blades = 6
    for i in 0..<blades {
        let angle = (CGFloat(i) / CGFloat(blades)) * .pi * 2 - .pi / 2
        let inner = outer * 0.22
        let mid = outer * 0.58
        let path = NSBezierPath()
        path.move(to: NSPoint(x: cx + cos(angle) * inner, y: cy + sin(angle) * inner))
        path.line(to: NSPoint(x: cx + cos(angle + 0.38) * mid, y: cy + sin(angle + 0.38) * mid))
        path.line(to: NSPoint(x: cx + cos(angle + 0.08) * outer * 0.92, y: cy + sin(angle + 0.08) * outer * 0.92))
        path.close()
        gold.withAlphaComponent(0.88).setFill()
        path.fill()
    }

    let coreR = outer * 0.16
    gold.setFill()
    NSBezierPath(ovalIn: NSRect(x: cx - coreR, y: cy - coreR, width: coreR * 2, height: coreR * 2)).fill()
    ink.setFill()
    let hole = coreR * 0.38
    NSBezierPath(ovalIn: NSRect(x: cx - hole, y: cy - hole, width: hole * 2, height: hole * 2)).fill()

    let spark = s * 0.045
    let sparkCenter = NSPoint(x: cx + outer * 0.92, y: cy + outer * 0.78)
    let sparkPath = NSBezierPath()
    sparkPath.move(to: NSPoint(x: sparkCenter.x, y: sparkCenter.y + spark * 1.6))
    sparkPath.line(to: NSPoint(x: sparkCenter.x + spark * 0.35, y: sparkCenter.y + spark * 0.35))
    sparkPath.line(to: NSPoint(x: sparkCenter.x + spark * 1.6, y: sparkCenter.y))
    sparkPath.line(to: NSPoint(x: sparkCenter.x + spark * 0.35, y: sparkCenter.y - spark * 0.35))
    sparkPath.line(to: NSPoint(x: sparkCenter.x, y: sparkCenter.y - spark * 1.6))
    sparkPath.line(to: NSPoint(x: sparkCenter.x - spark * 0.35, y: sparkCenter.y - spark * 0.35))
    sparkPath.line(to: NSPoint(x: sparkCenter.x - spark * 1.6, y: sparkCenter.y))
    sparkPath.line(to: NSPoint(x: sparkCenter.x - spark * 0.35, y: sparkCenter.y + spark * 0.35))
    sparkPath.close()
    gold.setFill()
    sparkPath.fill()

    image.unlockFocus()
    return image
}

func pngData(_ image: NSImage, pixel: Int) -> Data {
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: pixel,
        pixelsHigh: pixel,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    )!
    rep.size = NSSize(width: pixel, height: pixel)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    image.draw(in: NSRect(x: 0, y: 0, width: CGFloat(pixel), height: CGFloat(pixel)))
    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

try? FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)
for size in sizes {
    let img = drawIcon(size: size)
    let data = pngData(img, pixel: Int(size))
    let url = outDir.appendingPathComponent("icon_\(Int(size)).png")
    try! data.write(to: url)
    fputs("wrote \(url.path)\n", stderr)
}
