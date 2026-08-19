import AppKit
import Combine
import Foundation

final class ShotStore: ObservableObject {
    @Published var phase: DevicePhase = .noDevice
    @Published var deviceName = "iPhone"
    @Published var statusDetail = ""
    @Published var shots: [ShotItem] = []
    @Published var timeRange: TimeRange = .today
    @Published var screenshotsOnly = true
    @Published var autoCopy = true
    @Published var isPinned = true
    @Published var isMini = false
    /// What chrome ContentView actually draws. Stays mini until the window is full-size, so the grid is not born in a 44pt frame.
    @Published var compactChrome = false
    @Published var gridNonce = 0
    @Published var isCopying = false
    var onMiniChange: ((Bool) -> Void)?
    @Published var copiedBanner: String?
    @Published var bannerAnimated = true
    @Published var lastCopiedID: ShotID?
    @Published var copiedHold = false

    private var bannerHide: DispatchWorkItem?
    private var pendingCopy: (ShotID, Bool)?

    var filteredShots: [ShotItem] {
        shots.filter { item in
            if screenshotsOnly, item.kind != .screenshot { return false }
            return timeRange.contains(item.capturedAt)
        }
    }

    func bind() {
        DeviceService.shared.store = self
        autoCopy = UserDefaults.standard.object(forKey: "autoCopy") as? Bool ?? true
        screenshotsOnly = UserDefaults.standard.object(forKey: "screenshotsOnly") as? Bool ?? true
        isPinned = UserDefaults.standard.object(forKey: "isPinned") as? Bool ?? true
        isMini = UserDefaults.standard.object(forKey: "isMini") as? Bool ?? false
        compactChrome = isMini
        if let raw = UserDefaults.standard.string(forKey: "timeRange"), let range = TimeRange(rawValue: raw) {
            timeRange = range
        }
    }

    func persist() {
        UserDefaults.standard.set(autoCopy, forKey: "autoCopy")
        UserDefaults.standard.set(screenshotsOnly, forKey: "screenshotsOnly")
        UserDefaults.standard.set(timeRange.rawValue, forKey: "timeRange")
        UserDefaults.standard.set(isPinned, forKey: "isPinned")
        UserDefaults.standard.set(isMini, forKey: "isMini")
    }

    func resetForDisconnect() {
        shots = []
        phase = .noDevice
        statusDetail = ""
        isCopying = false
        lastCopiedID = nil
        copiedBanner = nil
        copiedHold = false
        pendingCopy = nil
    }

    func replaceShots(_ items: [ShotItem]) {
        let thumbs = Dictionary(uniqueKeysWithValues: shots.compactMap { item -> (ShotID, NSImage)? in
            guard let thumb = item.thumbnail else { return nil }
            return (item.shotID, thumb)
        })
        let pulses = Dictionary(uniqueKeysWithValues: shots.map { ($0.shotID, $0.copiedPulse) })
        shots = items.map { item in
            var next = item
            if next.thumbnail == nil { next.thumbnail = thumbs[item.shotID] }
            next.copiedPulse = pulses[item.shotID] ?? 0
            return next
        }
        if case .ready = phase { return }
        if !items.isEmpty { phase = .ready }
    }

    func updateThumbnail(_ id: ShotID, image: NSImage) {
        guard let index = shots.firstIndex(where: { $0.shotID == id }) else { return }
        shots[index].thumbnail = image
    }

    func markPrefetching(_ id: ShotID, on: Bool) {
        guard let index = shots.firstIndex(where: { $0.shotID == id }) else { return }
        shots[index].isPrefetching = on
    }

    func setCopying(_ on: Bool) {
        isCopying = on
    }

    func noteCopied(_ id: ShotID, animated: Bool) {
        lastCopiedID = id
        copiedHold = true
        if let index = shots.firstIndex(where: { $0.shotID == id }) {
            shots[index].copiedPulse += 1
        }
        if !isMini {
            showBanner("已复制", animated: animated)
        }
        bannerHide?.cancel()
        let work = DispatchWorkItem { [weak self] in
            self?.copiedHold = false
            if self?.isMini == false {
                self?.copiedBanner = nil
            }
        }
        bannerHide = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.4, execute: work)
        if let pending = pendingCopy {
            pendingCopy = nil
            DeviceService.shared.copyShot(pending.0, triggeredByKeyboard: pending.1)
        }
    }

    func togglePin() {
        isPinned.toggle()
        persist()
    }

    func enterMini() {
        compactChrome = true
        isMini = true
        persist()
        onMiniChange?(true)
    }

    func expand() {
        isMini = false
        persist()
        onMiniChange?(false)
    }

    func revealFullChrome() {
        guard !isMini else { return }
        compactChrome = false
        hydrateVisibleThumbnails()
    }

    func hydrateVisibleThumbnails() {
        gridNonce += 1
        for index in shots.indices where shots[index].thumbnail == nil {
            shots[index].thumbnail = CacheStore.shared.loadThumbnail(for: shots[index].shotID)
        }
        setVisible(Set(filteredShots.prefix(16).map(\.shotID)))
    }

    func noteCopyFailed(_ message: String) {
        showBanner(message, animated: true)
        pendingCopy = nil
    }

    func noteBusyThenRetry(_ id: ShotID, keyboard: Bool) {
        pendingCopy = (id, keyboard)
        showBanner("排在后面", animated: !keyboard)
    }

    func copyLatest(keyboard: Bool) {
        DeviceService.shared.copyLatest(keyboard: keyboard)
    }

    func copy(_ item: ShotItem, keyboard: Bool = false) {
        DeviceService.shared.copyShot(item.shotID, triggeredByKeyboard: keyboard)
    }

    func setVisible(_ ids: Set<ShotID>) {
        DeviceService.shared.setVisible(ids)
    }

    private func showBanner(_ text: String, animated: Bool) {
        bannerAnimated = animated
        copiedBanner = text
        bannerHide?.cancel()
        let work = DispatchWorkItem { [weak self] in
            self?.copiedBanner = nil
        }
        bannerHide = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.4, execute: work)
    }
}
