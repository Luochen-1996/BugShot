import AppKit
import SwiftUI

final class FloatingPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

final class ShotPanelController: NSObject, NSWindowDelegate {
    let window: NSPanel
    private let store: ShotStore

    init(store: ShotStore) {
        self.store = store
        let panel = FloatingPanel(
            contentRect: NSRect(x: 0, y: 0, width: Theme.windowWidth, height: Theme.windowHeight),
            styleMask: [.titled, .closable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        self.window = panel
        super.init()

        panel.delegate = self
        panel.title = "BugShot"
        panel.titleVisibility = .hidden
        panel.titlebarAppearsTransparent = true
        panel.isFloatingPanel = true
        panel.level = .floating
        panel.hidesOnDeactivate = false
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.isMovableByWindowBackground = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.standardWindowButton(.miniaturizeButton)?.isHidden = true
        panel.standardWindowButton(.zoomButton)?.isHidden = true
        panel.standardWindowButton(.closeButton)?.isHidden = true
        panel.isReleasedWhenClosed = false
        panel.animationBehavior = .utilityWindow

        let root = ContentView()
            .environmentObject(store)
            .clipShape(RoundedRectangle(cornerRadius: Theme.windowCorner, style: .continuous))
        let host = NSHostingView(rootView: root)
        host.wantsLayer = true
        host.layer?.cornerRadius = Theme.windowCorner
        host.layer?.cornerCurve = .continuous
        host.layer?.masksToBounds = true
        panel.contentView = host
    }

    func showPinnedToRight() {
        if let saved = UserDefaults.standard.string(forKey: "windowFrame") {
            let rect = NSRectFromString(saved)
            if rect.width > 100, NSScreen.screens.contains(where: { $0.visibleFrame.intersects(rect) }) {
                window.setFrame(rect, display: true)
            } else {
                pinToRight()
            }
        } else {
            pinToRight()
        }
        window.makeKeyAndOrderFront(nil)
    }

    func makeKeyAndOrderFront() {
        if !window.isVisible { pinToRight() }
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

    private func pinToRight() {
        guard let screen = NSScreen.main ?? NSScreen.screens.first else { return }
        let visible = screen.visibleFrame
        let width = Theme.windowWidth
        let height = min(Theme.windowHeight, max(520, visible.height - 48))
        let x = visible.maxX - width - 16
        let y = visible.midY - height / 2
        window.setFrame(NSRect(x: x, y: y, width: width, height: height), display: true)
    }

    private func persistFrame() {
        UserDefaults.standard.set(NSStringFromRect(window.frame), forKey: "windowFrame")
    }
}
