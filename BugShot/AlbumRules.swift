import Foundation
import ImageCaptureCore

enum AlbumRules {
    static let pngBudget = 80

    static func isPNG(_ file: ICCameraFile) -> Bool {
        let name = (file.originalFilename ?? file.name ?? "").lowercased()
        if name.hasSuffix(".png") { return true }
        if let uti = file.uti, uti.lowercased() == "public.png" { return true }
        return false
    }

    static func isImageFile(_ file: ICCameraFile) -> Bool {
        let name = (file.originalFilename ?? file.name ?? "").lowercased()
        let imageExt = [".png", ".jpg", ".jpeg", ".heic", ".heif", ".tif", ".tiff", ".gif", ".webp"]
        if imageExt.contains(where: { name.hasSuffix($0) }) { return true }
        if let uti = file.uti?.lowercased() {
            return uti.hasPrefix("public.image") || uti == "public.png" || uti == "public.jpeg" || uti == "public.heic"
        }
        return false
    }

    static func folderPath(of item: ICCameraItem) -> String {
        var parts: [String] = []
        var current = item.parentFolder
        while let folder = current {
            if let name = folder.name, !name.isEmpty {
                parts.append(name)
            }
            current = folder.parentFolder
        }
        return parts.reversed().joined(separator: "/")
    }

    static func shotID(for file: ICCameraFile) -> ShotID {
        let filename = file.originalFilename ?? file.name ?? "unknown"
        let folder = folderPath(of: file)
        let timestamp = resolvedDate(for: file)?.timeIntervalSince1970 ?? 0
        return ShotID(folder: folder, filename: filename, timestamp: timestamp)
    }

    static func resolvedDate(for file: ICCameraFile) -> Date? {
        let candidates: [Date?] = [
            file.exifCreationDate,
            file.fileCreationDate,
            file.fileModificationDate,
            file.creationDate,
            file.modificationDate
        ]
        for date in candidates {
            if let date, isPlausible(date) { return date }
        }
        if let raw = file.metadata?["DateTimeOriginal"] as? String, let parsed = parseExplorerDate(raw), isPlausible(parsed) {
            return parsed
        }
        return nil
    }

    static func isPlausible(_ date: Date) -> Bool {
        let year = Calendar.current.component(.year, from: date)
        return year >= 2000 && year < 2100
    }

    /// Windows 资源管理器常见「2026/8/18 21:32」以及补零格式。
    static func parseExplorerDate(_ raw: String) -> Date? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let formats = [
            "yyyy/M/d H:mm",
            "yyyy/M/d HH:mm",
            "yyyy/M/d H:mm:ss",
            "yyyy/M/d HH:mm:ss",
            "yyyy/MM/dd HH:mm",
            "yyyy/MM/dd HH:mm:ss",
            "yyyy-MM-dd HH:mm:ss",
            "yyyy:MM:dd HH:mm:ss"
        ]
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone.current
        for format in formats {
            formatter.dateFormat = format
            if let date = formatter.date(from: trimmed), isPlausible(date) {
                return date
            }
        }
        return nil
    }

    static func isAlbumFolderName(_ name: String?) -> Bool {
        guard let name, !name.isEmpty else { return false }
        if name.range(of: #"^\d{6}__$"#, options: .regularExpression) != nil { return true }
        if name.range(of: #"^\d{3}APPLE$"#, options: .regularExpression) != nil { return true }
        if name.range(of: #"^\d{3}MSDCF$"#, options: .regularExpression) != nil { return true }
        return false
    }

    /// 找相册根：有 DCIM 用 DCIM；否则当前层已是年月 / nAPPLE / nMSDCF 则停在这一层。不往月份里再钻去找 DCIM。
    static func albumRoot(from contents: [ICCameraItem]?) -> ICCameraFolder? {
        guard let contents, !contents.isEmpty else { return nil }
        for item in contents {
            guard let storage = item as? ICCameraFolder else { continue }
            let kids = storage.contents ?? []
            if let dcim = kids.first(where: { ($0.name ?? "").caseInsensitiveCompare("DCIM") == .orderedSame }) as? ICCameraFolder {
                return dcim
            }
            if kids.contains(where: { isAlbumFolderName($0.name) }) {
                return storage
            }
            if isAlbumFolderName(storage.name) {
                return storage.parentFolder ?? storage
            }
        }
        return contents.first as? ICCameraFolder
    }

    static func albumFolders(in root: ICCameraFolder) -> [ICCameraFolder] {
        let kids = (root.contents ?? []).compactMap { $0 as? ICCameraFolder }
        let albums = kids.filter { isAlbumFolderName($0.name) }
        if albums.isEmpty {
            if isAlbumFolderName(root.name) { return [root] }
            return kids.isEmpty ? [root] : kids
        }
        return albums.sorted(by: albumSortDesc)
    }

    static func albumSortDesc(_ a: ICCameraFolder, _ b: ICCameraFolder) -> Bool {
        albumRank(a.name) > albumRank(b.name)
    }

    static func albumRank(_ name: String?) -> Int {
        guard let name else { return 0 }
        if let match = name.range(of: #"^(\d{6})__$"#, options: .regularExpression) {
            return Int(name[match].prefix(6)) ?? 0
        }
        if name.count >= 3, name.hasSuffix("APPLE") || name.hasSuffix("MSDCF"), let n = Int(name.prefix(3)) {
            return n
        }
        return 0
    }

    /// 从编号/日期最大的相册往回读，截图够用就停。
    static func collectShots(from contents: [ICCameraItem]?, screenshotsOnly: Bool) -> [ICCameraFile] {
        guard let root = albumRoot(from: contents) else { return [] }
        let albums = albumFolders(in: root)
        var files: [ICCameraFile] = []
        for album in albums {
            let inAlbum = (album.contents ?? []).compactMap { $0 as? ICCameraFile }
            let picked = inAlbum.filter { screenshotsOnly ? isPNG($0) : isImageFile($0) }
            files.append(contentsOf: picked)
            let pngCount = files.filter { isPNG($0) }.count
            if pngCount >= pngBudget { break }
        }
        return files.sorted { lhs, rhs in
            let ld = resolvedDate(for: lhs) ?? .distantPast
            let rd = resolvedDate(for: rhs) ?? .distantPast
            if ld != rd { return ld > rd }
            return (lhs.name ?? "") > (rhs.name ?? "")
        }
    }
}
