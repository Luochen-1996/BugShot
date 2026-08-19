import SwiftUI

enum Theme {
    static let windowWidth: CGFloat = 312
    static let windowHeight: CGFloat = 680
    static let windowCorner: CGFloat = 20
    static let miniWidth: CGFloat = 252
    static let miniHeight: CGFloat = 46
    static let miniCorner: CGFloat = 12
    static let inset: CGFloat = 16

    static let gold = Color(red: 1.00, green: 0.74, blue: 0.28)
    static let goldPressed = Color(red: 0.92, green: 0.64, blue: 0.16)
    static let ink = Color(red: 0.10, green: 0.07, blue: 0.03)
    /// Warm dark fill so the panel stays readable on white / gray wallpaper.
    static let scrim = Color(red: 0.08, green: 0.07, blue: 0.05).opacity(0.78)
    static let mist = Color.white.opacity(0.82)
    static let faint = Color.white.opacity(0.62)
    static let hairline = Color.white.opacity(0.20)
    static let rim = Color(red: 1.00, green: 0.78, blue: 0.38).opacity(0.28)
    static let fill = Color.white.opacity(0.10)
    static let fillStrong = Color.white.opacity(0.18)

    static let easeOut = Animation.timingCurve(0.23, 1.00, 0.32, 1.00, duration: 0.18)
    static let press = Animation.timingCurve(0.23, 1.00, 0.32, 1.00, duration: 0.12)
    static let morph = Animation.timingCurve(0.23, 1.00, 0.32, 1.00, duration: 0.20)
}

struct PanelSurface: View {
    var body: some View {
        ZStack {
            VisualBlur(material: .hudWindow, blending: .behindWindow)
            Theme.scrim
        }
    }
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
        view.appearance = NSAppearance(named: .darkAqua)
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blending
        nsView.appearance = NSAppearance(named: .darkAqua)
    }
}
