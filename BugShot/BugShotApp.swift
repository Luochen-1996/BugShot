import AppKit
import SwiftUI

@main
struct BugShotApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        Settings {
            EmptyView()
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    let store = ShotStore()
    private var panel: ShotPanelController?
    private var keyMonitor: Any?

    func applicationDidFinishLaunching(_ notification: Notification) {
        CrashReporting.install()
        CrashReporting.log("launch")

        if claimExistingInstance() { return }

        NSApp.setActivationPolicy(.regular)
        NSApp.appearance = NSAppearance(named: .darkAqua)
        store.bind()
        DeviceService.shared.start()

        let panel = ShotPanelController(store: store)
        self.panel = panel
        panel.showPinnedToRight()

        DispatchQueue.main.async { [weak self] in
            guard let keep = self?.panel?.window else { return }
            for win in NSApp.windows where win !== keep {
                win.close()
            }
        }

        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            self?.handleKey(event) ?? event
        }

        NSApp.activate()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        panel?.makeKeyAndOrderFront()
        return false
    }

    func applicationWillTerminate(_ notification: Notification) {
        if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
        DeviceService.shared.stop()
        CrashReporting.log("terminate")
    }

    func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool { true }

    private func claimExistingInstance() -> Bool {
        let bundle = Bundle.main.bundleIdentifier ?? "app.bugshot.mac"
        let others = NSRunningApplication.runningApplications(withBundleIdentifier: bundle)
            .filter { $0.processIdentifier != ProcessInfo.processInfo.processIdentifier }
        guard let other = others.first else { return false }
        other.activate()
        let alert = NSAlert()
        alert.messageText = "BugShot 已在运行"
        alert.informativeText = "不会再开一个窗口。"
        alert.alertStyle = .informational
        alert.addButton(withTitle: "好")
        alert.runModal()
        NSApp.terminate(nil)
        return true
    }

    private func handleKey(_ event: NSEvent) -> NSEvent? {
        guard panel?.window.isKeyWindow == true else { return event }
        let mods = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        guard mods.isEmpty || mods == .numericPad else { return event }
        switch event.keyCode {
        case 36, 76, 49:
            store.copyLatest(keyboard: true)
            return nil
        default:
            return event
        }
    }
}
