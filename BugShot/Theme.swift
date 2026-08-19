import SwiftUI

enum Theme {
    static let windowWidth: CGFloat = 312
    static let windowHeight: CGFloat = 680
    static let windowCorner: CGFloat = 22
    static let inset: CGFloat = 16

    static let gold = Color(red: 0.98, green: 0.78, blue: 0.18)
    static let goldPressed = Color(red: 0.90, green: 0.70, blue: 0.10)
    static let ink = Color(red: 0.07, green: 0.07, blue: 0.08)
    static let mist = Color.white.opacity(0.62)
    static let hairline = Color.white.opacity(0.10)

    static let easeOut = Animation.timingCurve(0.23, 1.00, 0.32, 1.00, duration: 0.18)
    static let press = Animation.timingCurve(0.23, 1.00, 0.32, 1.00, duration: 0.12)
    static let morph = Animation.timingCurve(0.23, 1.00, 0.32, 1.00, duration: 0.20)
}

struct VisualBlur: NSViewRepresentable {
    var material: NSVisualEffectView.Material = .hudWindow
    var blending: NSVisualEffectView.BlendingMode = .behindWindow

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = blending
        view.state = .active
        view.isEmphasized = true
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blending
    }
}
