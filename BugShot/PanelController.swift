import AppKit
import Combine
import SwiftUI

final class FloatingPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

final class ShotPanelController: NSObject, NSWindowDelegate {
    let window: NSPanel
    private let store: ShotStore
    private var bags = Set<AnyCancellable>()
    private var lastFullFrame: NSRect?
    private weak var hostView: NSView?

    init(store: ShotStore) {
        self.store = store
        let panel = FloatingPanel(
            contentRect: NSRect(x: 0, y: 0, width: Theme.windowWidth, height: Theme.windowHeight),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        self.window = panel
        super.init()

        panel.delegate = self
        panel.isFloatingPanel = true
        panel.hidesOnDeactivate = false
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.isMovableByWindowBackground = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.isReleasedWhenClosed = false
        panel.animationBehavior = .none
        panel.appearance = NSAppearance(named: .darkAqua)
        applyPin(store.isPinned)

        let root = ContentView()
            .environmentObject(store)
        let host = NSHostingView(rootView: root)
        host.sizingOptions = []
        host.autoresizingMask = [.width, .height]
        host.wantsLayer = true
        host.layer?.masksToBounds = true
        hostView = host
        panel.contentView = host
        applyCorner()

        store.$isPinned
            .receive(on: DispatchQueue.main)
            .sink { [weak self] pinned in self?.applyPin(pinned) }
            .store(in: &bags)

        store.onMiniChange = { [weak self] mini in
            self?.applyMode(mini)
        }
    }

    func showPinnedToRight() {
        if let saved = UserDefaults.standard.string(forKey: "windowFrame") {
            let rect = NSRectFromString(saved)
            if isUsableFullFrame(rect) {
                lastFullFrame = rect
                window.setFrame(rect, display: true)
            } else {
                pinToRight()
            }
        } else {
            pinToRight()
        }
        applyMode(store.isMini, animated: false)
        window.makeKeyAndOrderFront(nil)
    }

    func makeKeyAndOrderFront() {
        if !window.isVisible {
            pinToRight()
            applyMode(store.isMini, animated: false)
        }
        window.makeKeyAndOrderFront(nil)
        NSApp.activate()
    }

    func windowDidMove(_ notification: Notification) {
        persistFrame()
    }

    func windowDidResize(_ notification: Notification) {
        persistFrame()
    }

    func windowShouldClose(_ sender: NSWindow) -> Bool {
        NSApp.terminate(nil)
        return false
    }

    private func applyPin(_ pinned: Bool) {
        window.level = pinned ? .floating : .normal
    }

    private func applyMode(_ mini: Bool, animated: Bool? = nil) {
        _ = animated
        if mini {
            if isUsableFullFrame(window.frame) {
                lastFullFrame = window.frame
            }
            let size = NSSize(width: Theme.miniWidth, height: Theme.miniHeight)
            var frame = window.frame
            frame.origin.x = frame.maxX - size.width
            frame.origin.y = frame.maxY - size.height
            frame.size = size
            window.setFrame(frame, display: true, animate: false)
        } else {
            let frame = sanitizedFullFrame()
            lastFullFrame = frame
            window.setFrame(frame, display: true, animate: false)
            store.revealFullChrome()
        }
        applyCorner()
        hostView?.needsLayout = true
        hostView?.layoutSubtreeIfNeeded()
    }

    private func applyCorner() {
        let radius = store.isMini ? Theme.miniCorner : Theme.windowCorner
        hostView?.layer?.cornerRadius = radius
        hostView?.layer?.cornerCurve = .continuous
        hostView?.layer?.masksToBounds = true
    }

    private func pinToRight() {
        let frame = defaultPinFrame()
        lastFullFrame = frame
        window.setFrame(frame, display: true)
    }

    private func sanitizedFullFrame() -> NSRect {
        if let saved = lastFullFrame, isUsableFullFrame(saved) {
            return saved
        }
        return defaultPinFrame()
    }

    private func defaultPinFrame() -> NSRect {
        guard let screen = NSScreen.main ?? NSScreen.screens.first else {
            return NSRect(x: 80, y: 80, width: Theme.windowWidth, height: Theme.windowHeight)
        }
        let visible = screen.visibleFrame
        let width = Theme.windowWidth
        let height = min(Theme.windowHeight, max(560, visible.height - 48))
        let x = visible.maxX - width - 16
        let y = visible.midY - height / 2
        return NSRect(x: x, y: y, width: width, height: height)
    }

    private func isUsableFullFrame(_ rect: NSRect) -> Bool {
        guard rect.width >= 280, rect.height >= 560 else { return false }
        return NSScreen.screens.contains { $0.visibleFrame.intersects(rect) }
    }

    private func persistFrame() {
        guard !store.isMini else { return }
        guard isUsableFullFrame(window.frame) else { return }
        lastFullFrame = window.frame
        UserDefaults.standard.set(NSStringFromRect(window.frame), forKey: "windowFrame")
    }
}
