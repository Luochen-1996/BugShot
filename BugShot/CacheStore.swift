import AppKit
import Foundation

final class CacheStore {
    static let shared = CacheStore()

    let root: URL
    private let io = DispatchQueue(label: "app.bugshot.cache", qos: .userInitiated)

    private init() {
        let base = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        root = base.appendingPathComponent("BugShot", isDirectory: true)
        try? FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    }

    func originalURL(for id: ShotID) -> URL {
        root.appendingPathComponent(safeName(id.cacheKey) + ".bin")
    }

    func thumbnailURL(for id: ShotID) -> URL {
        root.appendingPathComponent(safeName(id.cacheKey) + ".thumb.jpg")
    }

    func originalExists(for id: ShotID) -> Bool {
        FileManager.default.fileExists(atPath: originalURL(for: id).path)
    }

    func loadOriginal(for id: ShotID) -> Data? {
        try? Data(contentsOf: originalURL(for: id))
    }

    func loadThumbnail(for id: ShotID) -> NSImage? {
        let url = thumbnailURL(for: id)
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        return NSImage(contentsOf: url)
    }

    func storeOriginal(_ data: Data, for id: ShotID) {
        io.async {
            try? data.write(to: self.originalURL(for: id), options: .atomic)
        }
        try? data.write(to: originalURL(for: id), options: .atomic)
    }

    func storeThumbnail(_ image: NSImage, for id: ShotID) {
        guard let tiff = image.tiffRepresentation,
              let rep = NSBitmapImageRep(data: tiff),
              let jpeg = rep.representation(using: .jpeg, properties: [.compressionFactor: 0.72]) else { return }
        try? jpeg.write(to: thumbnailURL(for: id), options: .atomic)
    }

    func makeThumbnail(from original: Data, maxPixel: CGFloat = 360) -> NSImage? {
        guard let image = NSImage(data: original) else { return nil }
        let size = image.size
        guard size.width > 0, size.height > 0 else { return image }
        let scale = min(1, maxPixel / max(size.width, size.height))
        let target = NSSize(width: floor(size.width * scale), height: floor(size.height * scale))
        let thumb = NSImage(size: target)
        thumb.lockFocus()
        NSGraphicsContext.current?.imageInterpolation = .medium
        image.draw(in: NSRect(origin: .zero, size: target), from: NSRect(origin: .zero, size: size), operation: .copy, fraction: 1)
        thumb.unlockFocus()
        return thumb
    }

    private func safeName(_ key: String) -> String {
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-_"))
        let scalars = key.unicodeScalars.map { allowed.contains($0) ? Character($0) : "_" }
        return String(scalars)
    }
}

enum ClipboardService {
    /// 写入位图：public.png + public.tiff。不写文件 URL。
    static func copyBitmap(_ data: Data) -> Bool {
        let png: Data
        if isPNG(data) {
            png = data
        } else {
            guard let converted = pngData(from: data) else { return false }
            png = converted
        }
        let tiff = NSImage(data: png)?.tiffRepresentation
        let board = NSPasteboard.general
        board.clearContents()
        board.setData(png, forType: .png)
        if let tiff {
            board.setData(tiff, forType: .tiff)
        }
        return true
    }

    static func isPNG(_ data: Data) -> Bool {
        data.starts(with: [0x89, 0x50, 0x4E, 0x47])
    }

    static func pngData(from data: Data) -> Data? {
        guard let image = NSImage(data: data) else { return nil }
        guard let tiff = image.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff) else { return nil }
        return rep.representation(using: .png, properties: [:])
    }
}
