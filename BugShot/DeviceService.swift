import AppKit
import Foundation
import ImageCaptureCore

final class DeviceService: NSObject {
    static let shared = DeviceService()

    weak var store: ShotStore?

    private var browser: ICDeviceBrowser?
    private var camera: ICCameraDevice?
    private var filesByID: [ShotID: ICCameraFile] = [:]
    private var baselineKeys = Set<String>()
    private var firstScanDone = false
    private var isOperating = false
    private var visibleIDs = Set<ShotID>()
    private var pollTimer: Timer?
    private let processQueue = DispatchQueue(label: "app.bugshot.process", qos: .userInitiated)

    private override init() {
        super.init()
    }

    func start() {
        CrashReporting.log("device browser start")
        let browser = ICDeviceBrowser()
        browser.delegate = self
        let maskRaw = ICDeviceTypeMask.camera.rawValue | ICDeviceLocationTypeMask.local.rawValue
        browser.browsedDeviceTypeMask = ICDeviceTypeMask(rawValue: maskRaw) ?? .camera
        self.browser = browser
        browser.start()
        startPoll()
    }

    func stop() {
        pollTimer?.invalidate()
        pollTimer = nil
        if let camera, camera.hasOpenSession {
            camera.requestCloseSession()
        }
        browser?.stop()
        browser = nil
        forgetCamera()
    }

    func setVisible(_ ids: Set<ShotID>) {
        visibleIDs = ids
        for id in ids.prefix(12) {
            requestThumbnail(for: id)
        }
        if let first = store?.filteredShots.first?.shotID {
            prefetchOriginal(for: first)
        }
    }

    func copyShot(_ id: ShotID, triggeredByKeyboard: Bool) {
        guard let file = filesByID[id] else {
            store?.noteCopyFailed("这张已不在手机里")
            return
        }
        if isOperating {
            store?.noteBusyThenRetry(id, keyboard: triggeredByKeyboard)
            return
        }
        isOperating = true
        store?.setCopying(true)
        downloadOriginal(file: file, id: id) { [weak self] data in
            guard let self else { return }
            self.isOperating = false
            guard let data else {
                self.store?.setCopying(false)
                self.store?.noteCopyFailed("原图没取到")
                return
            }
            let ok = ClipboardService.copyBitmap(data)
            self.store?.setCopying(false)
            if ok {
                self.store?.noteCopied(id, animated: !triggeredByKeyboard)
                CrashReporting.log("copied \(id.cacheKey)")
            } else {
                self.store?.noteCopyFailed("写剪贴板失败")
            }
        }
    }

    func copyLatest(keyboard: Bool) {
        guard let latest = store?.filteredShots.first else { return }
        copyShot(latest.shotID, triggeredByKeyboard: keyboard)
    }

    func requestThumbnail(for id: ShotID) {
        if let cached = CacheStore.shared.loadThumbnail(for: id) {
            store?.updateThumbnail(id, image: cached)
            return
        }
        if let original = CacheStore.shared.loadOriginal(for: id),
           let thumb = CacheStore.shared.makeThumbnail(from: original) {
            CacheStore.shared.storeThumbnail(thumb, for: id)
            store?.updateThumbnail(id, image: thumb)
            return
        }
        guard let file = filesByID[id] else { return }
        let options: [ICCameraItemThumbnailOption: Any] = [
            .imageSourceThumbnailMaxPixelSize: 240
        ]
        file.requestThumbnailData(options: options) { [weak self] data, error in
            DispatchQueue.main.async {
                if let error {
                    CrashReporting.log("thumb error \(id.filename): \(error.localizedDescription)")
                    return
                }
                guard let data, let image = NSImage(data: data) else { return }
                CacheStore.shared.storeThumbnail(image, for: id)
                self?.store?.updateThumbnail(id, image: image)
            }
        }
    }

    private func prefetchOriginal(for id: ShotID) {
        guard CacheStore.shared.originalExists(for: id) == false else { return }
        guard let file = filesByID[id], !isOperating else { return }
        isOperating = true
        store?.markPrefetching(id, on: true)
        downloadOriginal(file: file, id: id) { [weak self] _ in
            self?.isOperating = false
            self?.store?.markPrefetching(id, on: false)
        }
    }

    private func downloadOriginal(file: ICCameraFile, id: ShotID, completion: @escaping (Data?) -> Void) {
        if let cached = CacheStore.shared.loadOriginal(for: id) {
            completion(cached)
            return
        }
        let dir = CacheStore.shared.root
        let saveName = CacheStore.shared.originalURL(for: id).lastPathComponent
        let options: [ICDownloadOption: Any] = [
            .downloadsDirectoryURL: dir,
            .saveAsFilename: saveName,
            .overwrite: true
        ]
        CrashReporting.log("download \(id.cacheKey)")
        _ = file.requestDownload(options: options) { [weak self] filename, error in
            self?.processQueue.async {
                if let error {
                    CrashReporting.log("download failed: \(error.localizedDescription)")
                    DispatchQueue.main.async { completion(nil) }
                    return
                }
                let url: URL
                if let filename {
                    url = dir.appendingPathComponent(filename)
                } else {
                    url = dir.appendingPathComponent(saveName)
                }
                let data = try? Data(contentsOf: url)
                if let data {
                    CacheStore.shared.storeOriginal(data, for: id)
                    if let thumb = CacheStore.shared.makeThumbnail(from: data) {
                        CacheStore.shared.storeThumbnail(thumb, for: id)
                        DispatchQueue.main.async {
                            self?.store?.updateThumbnail(id, image: thumb)
                        }
                    }
                }
                DispatchQueue.main.async { completion(data) }
            }
        }
    }

    private func startPoll() {
        pollTimer?.invalidate()
        pollTimer = Timer.scheduledTimer(withTimeInterval: 4, repeats: true) { [weak self] _ in
            self?.pollIfIdle()
        }
        pollTimer?.tolerance = 0.4
    }

    private func pollIfIdle() {
        guard !isOperating else { return }
        guard let camera, camera.hasOpenSession else { return }
        if camera.contentCatalogPercentCompleted < 100, !firstScanDone { return }
        reindex(from: camera, autoCopyNew: firstScanDone)
    }

    private func attach(_ device: ICCameraDevice) {
        guard camera == nil else { return }
        CrashReporting.log("attach \(device.name ?? "camera") kind=\(device.productKind ?? "") restricted=\(device.isAccessRestrictedAppleDevice)")
        camera = device
        device.delegate = self
        if device.capabilities.contains(ICDeviceCapability.cameraDeviceSupportsHEIF.rawValue) {
            device.mediaPresentation = .originalAssets
        }
        store?.deviceName = device.name ?? "iPhone"
        if device.isAccessRestrictedAppleDevice {
            store?.phase = .deviceLocked
        } else {
            store?.phase = .cataloging(percent: 0)
        }
        let options: [ICSessionOptions: Any] = [.enumerationChronologicalOrder: true]
        device.requestOpenSession(options: options) { [weak self] error in
            DispatchQueue.main.async {
                if let error {
                    CrashReporting.log("open session: \(error.localizedDescription)")
                    self?.store?.phase = .deviceLocked
                    self?.store?.statusDetail = error.localizedDescription
                }
            }
        }
    }

    private func forgetCamera() {
        camera?.delegate = nil
        camera = nil
        filesByID.removeAll()
        baselineKeys.removeAll()
        firstScanDone = false
        isOperating = false
        visibleIDs.removeAll()
        store?.resetForDisconnect()
    }

    private func reindex(from camera: ICCameraDevice, autoCopyNew: Bool) {
        let files = AlbumRules.collectShots(from: camera.contents, screenshotsOnly: false)
        var next: [ShotID: ICCameraFile] = [:]
        var items: [ShotItem] = []
        for file in files {
            let id = AlbumRules.shotID(for: file)
            next[id] = file
            let kind: ShotKind = AlbumRules.isPNG(file) ? .screenshot : .photo
            items.append(
                ShotItem(
                    shotID: id,
                    displayName: file.originalFilename ?? file.name ?? "图",
                    capturedAt: AlbumRules.resolvedDate(for: file),
                    kind: kind,
                    thumbnail: CacheStore.shared.loadThumbnail(for: id),
                    isPrefetching: false,
                    copiedPulse: 0
                )
            )
        }
        filesByID = next
        let pngKeys = Set(items.filter { $0.kind == .screenshot }.map(\.shotID.cacheKey))
        let newcomers: [ShotItem]
        if firstScanDone {
            newcomers = items.filter { $0.kind == .screenshot && !baselineKeys.contains($0.shotID.cacheKey) }
            baselineKeys.formUnion(pngKeys)
        } else {
            newcomers = []
            baselineKeys = pngKeys
        }
        store?.replaceShots(items)
        if !firstScanDone, camera.contentCatalogPercentCompleted >= 100 {
            firstScanDone = true
            store?.phase = .ready
            CrashReporting.log("first scan baseline \(baselineKeys.count) png")
            if let first = items.first(where: { $0.kind == .screenshot }) {
                prefetchOriginal(for: first.shotID)
            }
        }
        if autoCopyNew, store?.autoCopy == true, let fresh = newcomers.first {
            copyShot(fresh.shotID, triggeredByKeyboard: false)
        }
    }
}

extension DeviceService: ICDeviceBrowserDelegate {
    func deviceBrowser(_ browser: ICDeviceBrowser, didAdd device: ICDevice, moreComing: Bool) {
        guard let camera = device as? ICCameraDevice else { return }
        let kind = (camera.productKind ?? "").lowercased()
        let isPhone = kind.contains("iphone") || kind.contains("ipad") || kind.contains("ipod")
        let isLocal = (camera.type.rawValue & ICDeviceLocationTypeMask.local.rawValue) != 0
        guard isLocal else { return }
        if self.camera == nil || isPhone {
            attach(camera)
        }
        if !moreComing, self.camera == nil {
            store?.phase = .noDevice
        }
    }

    func deviceBrowser(_ browser: ICDeviceBrowser, didRemove device: ICDevice, moreGoing: Bool) {
        if device === camera {
            CrashReporting.log("device removed")
            forgetCamera()
        }
        if browser.devices?.isEmpty != false {
            store?.phase = .noDevice
        }
    }
}

extension DeviceService: ICCameraDeviceDelegate {
    func device(_ device: ICDevice, didOpenSessionWithError error: Error?) {
        if let error {
            CrashReporting.log("didOpenSession \(error.localizedDescription)")
            store?.phase = .deviceLocked
            store?.statusDetail = error.localizedDescription
            return
        }
        if let camera = device as? ICCameraDevice, camera.isAccessRestrictedAppleDevice {
            store?.phase = .deviceLocked
        } else {
            store?.phase = .cataloging(percent: Int((device as? ICCameraDevice)?.contentCatalogPercentCompleted ?? 0))
        }
    }

    func device(_ device: ICDevice, didCloseSessionWithError error: Error?) {
        if let error {
            CrashReporting.log("close session \(error.localizedDescription)")
        }
    }

    func didRemove(_ device: ICDevice) {
        if device === camera {
            forgetCamera()
        }
    }

    func cameraDevice(_ camera: ICCameraDevice, didAdd items: [ICCameraItem]) {
        reindex(from: camera, autoCopyNew: firstScanDone)
    }

    func cameraDevice(_ camera: ICCameraDevice, didRemove items: [ICCameraItem]) {
        reindex(from: camera, autoCopyNew: false)
    }

    func cameraDevice(_ camera: ICCameraDevice, didReceiveThumbnail thumbnail: CGImage?, for item: ICCameraItem, error: Error?) {
        guard let file = item as? ICCameraFile, let thumbnail else { return }
        let id = AlbumRules.shotID(for: file)
        let image = NSImage(cgImage: thumbnail, size: .zero)
        CacheStore.shared.storeThumbnail(image, for: id)
        store?.updateThumbnail(id, image: image)
    }

    func cameraDevice(_ camera: ICCameraDevice, didReceiveMetadata metadata: [AnyHashable: Any]?, for item: ICCameraItem, error: Error?) {}

    func cameraDevice(_ camera: ICCameraDevice, didRenameItems items: [ICCameraItem]) {
        reindex(from: camera, autoCopyNew: false)
    }

    func cameraDeviceDidChangeCapability(_ camera: ICCameraDevice) {}

    func cameraDevice(_ camera: ICCameraDevice, didReceivePTPEvent eventData: Data) {}

    func deviceDidBecomeReady(withCompleteContentCatalog device: ICCameraDevice) {
        CrashReporting.log("catalog complete percent=\(device.contentCatalogPercentCompleted) restricted=\(device.isAccessRestrictedAppleDevice)")
        if device.isAccessRestrictedAppleDevice {
            store?.phase = .deviceLocked
            return
        }
        reindex(from: device, autoCopyNew: false)
        firstScanDone = true
        store?.phase = .ready
        if let first = store?.shots.first(where: { $0.kind == .screenshot }) {
            prefetchOriginal(for: first.shotID)
        }
    }

    func cameraDeviceDidRemoveAccessRestriction(_ device: ICDevice) {
        CrashReporting.log("access restriction removed")
        store?.phase = .cataloging(percent: 0)
        if let camera = device as? ICCameraDevice, !camera.hasOpenSession {
            camera.requestOpenSession()
        }
    }

    func cameraDeviceDidEnableAccessRestriction(_ device: ICDevice) {
        CrashReporting.log("access restriction enabled")
        store?.phase = .deviceLocked
        filesByID.removeAll()
        store?.replaceShots([])
        firstScanDone = false
        baselineKeys.removeAll()
    }

    func cameraDevice(_ cameraDevice: ICCameraDevice, shouldGetThumbnailOf item: ICCameraItem) -> Bool {
        guard let file = item as? ICCameraFile else { return false }
        return visibleIDs.contains(AlbumRules.shotID(for: file))
    }

    func deviceDidBecomeReady(_ device: ICDevice) {
        if let camera = device as? ICCameraDevice {
            store?.phase = .cataloging(percent: Int(camera.contentCatalogPercentCompleted))
        }
    }

    func device(_ device: ICDevice, didReceiveStatusInformation status: [ICDeviceStatus: Any]) {
        if let camera = device as? ICCameraDevice, store?.phase != .deviceLocked, store?.phase != .ready {
            store?.phase = .cataloging(percent: Int(camera.contentCatalogPercentCompleted))
        }
    }

    func device(_ device: ICDevice, didEncounterError error: Error?) {
        if let error {
            CrashReporting.log("device error \(error.localizedDescription)")
            store?.statusDetail = error.localizedDescription
        }
    }
}
