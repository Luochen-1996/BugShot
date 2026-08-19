import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var store: ShotStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Group {
            if store.compactChrome {
                MiniCapsule()
            } else {
                fullPanel
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .foregroundStyle(.white)
        .preferredColorScheme(.dark)
        .clipShape(
            RoundedRectangle(
                cornerRadius: store.compactChrome ? Theme.miniCorner : Theme.windowCorner,
                style: .continuous
            )
        )
        .overlay(
            RoundedRectangle(
                cornerRadius: store.compactChrome ? Theme.miniCorner : Theme.windowCorner,
                style: .continuous
            )
            .strokeBorder(Theme.rim, lineWidth: 1)
        )
    }

    private var fullPanel: some View {
        ZStack {
            PanelSurface()

            VStack(spacing: 0) {
                HeaderBar()
                StatusLine()
                FilterBar()
                GridStage()
                FooterCTA()
            }
            .padding(.top, 10)

            if let banner = store.copiedBanner {
                CopiedToast(text: banner, animated: store.bannerAnimated && !reduceMotion)
                    .padding(.bottom, 78)
                    .frame(maxHeight: .infinity, alignment: .bottom)
                    .allowsHitTesting(false)
            }
        }
    }
}

private struct HeaderBar: View {
    @EnvironmentObject private var store: ShotStore

    var body: some View {
        ZStack {
            HStack(spacing: 8) {
                Button {
                    NSApp.terminate(nil)
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.white.opacity(0.88))
                        .frame(width: 22, height: 22)
                        .background(Circle().fill(Theme.fillStrong))
                }
                .buttonStyle(PressButtonStyle())
                .help("退出")

                ChromeIcon(
                    system: store.isPinned ? "pin.fill" : "pin.slash",
                    active: store.isPinned,
                    help: store.isPinned ? "取消置顶" : "置顶"
                ) {
                    store.togglePin()
                }

                ChromeIcon(
                    system: "minus",
                    help: "迷你"
                ) {
                    store.enterMini()
                }

                Spacer()

                HStack(spacing: 6) {
                    Text("自动")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Theme.mist)
                    Toggle("", isOn: $store.autoCopy)
                        .toggleStyle(.switch)
                        .controlSize(.mini)
                        .labelsHidden()
                }
                .onChange(of: store.autoCopy) { _, _ in store.persist() }
                .help("新截图出现后写入剪贴板")
            }

            Text("BugShot")
                .font(.system(size: 13, weight: .semibold))
                .tracking(-0.2)
                .allowsHitTesting(false)
        }
        .padding(.horizontal, Theme.inset)
        .padding(.bottom, 8)
    }
}

private struct StatusLine: View {
    @EnvironmentObject private var store: ShotStore

    var body: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(dotColor)
                .frame(width: 6, height: 6)
            Text(statusText)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Theme.mist)
            Spacer()
            if case .cataloging(let percent) = store.phase {
                Text("\(percent)%")
                    .font(.system(size: 11, weight: .semibold).monospacedDigit())
                    .foregroundStyle(Theme.gold)
            } else if store.phase == .ready {
                Text("\(store.filteredShots.count) 张")
                    .font(.system(size: 11, weight: .semibold).monospacedDigit())
                    .foregroundStyle(.white.opacity(0.72))
            }
        }
        .padding(.horizontal, Theme.inset)
        .padding(.bottom, 10)
    }

    private var dotColor: Color {
        switch store.phase {
        case .noDevice: return .white.opacity(0.25)
        case .deviceLocked: return Color(red: 1, green: 0.72, blue: 0.28)
        case .cataloging: return Theme.gold
        case .ready: return Color(red: 0.42, green: 0.86, blue: 0.48)
        }
    }

    private var statusText: String {
        switch store.phase {
        case .noDevice: return "没设备"
        case .deviceLocked: return "已看到 \(store.deviceName)"
        case .cataloging: return "正在读 \(store.deviceName)"
        case .ready: return store.deviceName
        }
    }
}

private struct FilterBar: View {
    @EnvironmentObject private var store: ShotStore

    var body: some View {
        HStack(spacing: 8) {
            CapsuleSegment(selection: $store.timeRange)
                .onChange(of: store.timeRange) { _, _ in store.persist() }

            Button {
                store.screenshotsOnly.toggle()
                store.persist()
            } label: {
                Text("截图")
                    .font(.system(size: 11, weight: .semibold))
                    .padding(.horizontal, 10)
                    .frame(height: 28)
                    .background(
                        Capsule().fill(store.screenshotsOnly ? Theme.fillStrong : Theme.fill)
                    )
                    .overlay(
                        Capsule().strokeBorder(Theme.hairline, lineWidth: 1)
                    )
            }
            .buttonStyle(PressButtonStyle())
            .help(store.screenshotsOnly ? "只看 PNG 截图" : "含实拍")
        }
        .padding(.horizontal, Theme.inset)
        .padding(.bottom, 10)
    }
}

private struct CapsuleSegment: View {
    @Binding var selection: TimeRange
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 0) {
            ForEach(TimeRange.allCases) { range in
                Button {
                    selection = range
                } label: {
                    Text(range.label)
                        .font(.system(size: 11, weight: .semibold))
                        .frame(maxWidth: .infinity)
                        .frame(height: 28)
                        .foregroundStyle(selection == range ? .white : Theme.faint)
                }
                .buttonStyle(.plain)
            }
        }
        .background(
            GeometryReader { geo in
                let count = CGFloat(TimeRange.allCases.count)
                let w = geo.size.width / count
                let index = CGFloat(TimeRange.allCases.firstIndex(of: selection) ?? 0)
                Capsule()
                    .fill(Theme.fillStrong)
                    .frame(width: w - 4, height: 24)
                    .offset(x: w * index + 2, y: 2)
                    .animation(reduceMotion ? nil : Theme.easeOut, value: selection)
            }
        )
        .background(Capsule().fill(Theme.fill))
        .overlay(Capsule().strokeBorder(Theme.hairline, lineWidth: 1))
        .frame(maxWidth: .infinity)
    }
}

private struct GridStage: View {
    @EnvironmentObject private var store: ShotStore

    var body: some View {
        Group {
            switch store.phase {
            case .noDevice:
                EmptyStage(
                    symbol: "iphone.slash",
                    title: "接上 iPhone",
                    detail: "解锁、点信任、屏幕亮着"
                )
            case .deviceLocked:
                EmptyStage(
                    symbol: "lock.iphone",
                    title: "已看到 \(store.deviceName)",
                    detail: "解锁并允许访问照片"
                )
            case .cataloging:
                EmptyStage(
                    symbol: "circle.dotted",
                    title: "在读相册",
                    detail: "先出列表，点了再取原图",
                    spinning: true
                )
            case .ready:
                if store.filteredShots.isEmpty {
                    EmptyStage(
                        symbol: "camera.viewfinder",
                        title: "没有截图",
                        detail: "换范围，或先截一张"
                    )
                } else {
                    ShotGrid()
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

private struct EmptyStage: View {
    let symbol: String
    let title: String
    let detail: String
    var spinning = false

    var body: some View {
        VStack(spacing: 12) {
            Group {
                if spinning {
                    ProgressView()
                        .controlSize(.regular)
                        .tint(Theme.gold)
                } else {
                    Image(systemName: symbol)
                        .font(.system(size: 28, weight: .regular))
                        .foregroundStyle(Theme.gold.opacity(0.9))
                }
            }
            Text(title)
                .font(.system(size: 15, weight: .semibold))
                .tracking(-0.2)
            Text(detail)
                .font(.system(size: 12))
                .foregroundStyle(Theme.mist)
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, 28)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

private struct ShotGrid: View {
    @EnvironmentObject private var store: ShotStore
    private let cols = [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)]

    var body: some View {
        ScrollView {
            LazyVGrid(columns: cols, spacing: 8) {
                ForEach(Array(store.filteredShots.enumerated()), id: \.element.id) { index, item in
                    ShotCell(item: item, latest: index == 0)
                        .onAppear {
                            var visible = Set(store.filteredShots.prefix(16).map(\.shotID))
                            visible.insert(item.shotID)
                            store.setVisible(visible)
                        }
                }
            }
            .padding(.horizontal, Theme.inset)
            .padding(.bottom, 8)
        }
        .id(store.gridNonce)
        .scrollIndicators(.never)
    }
}

private struct ShotCell: View {
    @EnvironmentObject private var store: ShotStore
    let item: ShotItem
    let latest: Bool
    @State private var hovered = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button {
            store.copy(item)
        } label: {
            ZStack(alignment: .bottomLeading) {
                thumb
                    .frame(maxWidth: .infinity)
                    .aspectRatio(9 / 19.5, contentMode: .fit)

                LinearGradient(
                    colors: [.clear, .black.opacity(0.55)],
                    startPoint: .center,
                    endPoint: .bottom
                )

                HStack {
                    Text(timeLabel)
                        .font(.system(size: 10, weight: .semibold).monospacedDigit())
                    Spacer()
                    if latest {
                        Text("最新")
                            .font(.system(size: 9, weight: .bold))
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(Theme.gold))
                            .foregroundStyle(Theme.ink)
                    }
                }
                .padding(7)

                if hovered {
                    Color.black.opacity(0.28)
                    Text("复制")
                        .font(.system(size: 12, weight: .semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(.white.opacity(0.92)))
                        .foregroundStyle(Theme.ink)
                }

                if item.copiedPulse > 0 {
                    Image(systemName: "checkmark")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Theme.ink)
                        .frame(width: 22, height: 22)
                        .background(Circle().fill(Theme.gold))
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                        .padding(6)
                }
            }
            .background(Color.white.opacity(0.08))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Theme.hairline, lineWidth: 1)
            )
        }
        .buttonStyle(PressButtonStyle(enabled: !reduceMotion))
        .onHover { hovered = $0 }
    }

    @ViewBuilder
    private var thumb: some View {
        if let image = item.thumbnail {
            Image(nsImage: image)
                .resizable()
                .scaledToFit()
        } else {
            ZStack {
                Color.white.opacity(0.08)
                ProgressView().controlSize(.small).tint(Theme.gold)
            }
        }
    }

    private var timeLabel: String {
        guard let date = item.capturedAt else { return item.displayName }
        let f = DateFormatter()
        f.dateFormat = Calendar.current.isDateInToday(date) ? "HH:mm" : "M/d HH:mm"
        return f.string(from: date)
    }
}

private struct FooterCTA: View {
    @EnvironmentObject private var store: ShotStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var copiedHold = false

    var body: some View {
        VStack(spacing: 6) {
            Button {
                store.copyLatest(keyboard: false)
            } label: {
                HStack(spacing: 8) {
                    if store.isCopying {
                        ProgressView().controlSize(.small).tint(Theme.ink)
                    }
                    Text(ctaTitle)
                        .font(.system(size: 14, weight: .semibold))
                        .blur(radius: morphing ? 2 : 0)
                        .opacity(morphing ? 0.7 : 1)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 40)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(ctaEnabled ? Theme.gold : Theme.fillStrong)
                )
                .foregroundStyle(ctaEnabled ? Theme.ink : Theme.faint)
            }
            .buttonStyle(PressButtonStyle(enabled: !reduceMotion))
            .disabled(!ctaEnabled)
            .help("Enter 或空格")

            Text("Enter / 空格 · 点缩略图也行")
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(Theme.faint)
        }
        .padding(.horizontal, Theme.inset)
        .padding(.bottom, 14)
        .padding(.top, 6)
        .background(
            VisualBlur(material: .hudWindow, blending: .withinWindow)
                .mask(LinearGradient(colors: [.clear, .black, .black], startPoint: .top, endPoint: .bottom))
                .allowsHitTesting(false)
        )
        .onChange(of: store.lastCopiedID) { _, _ in
            copiedHold = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) {
                copiedHold = false
            }
        }
    }

    private var ctaEnabled: Bool {
        store.phase == .ready && store.filteredShots.isEmpty == false && !store.isCopying
    }

    private var ctaTitle: String {
        if store.isCopying { return "取原图" }
        if copiedHold { return "已复制" }
        return "复制最新一张"
    }

    private var morphing: Bool {
        store.bannerAnimated && !reduceMotion && (store.isCopying || copiedHold)
    }
}

private struct CopiedToast: View {
    let text: String
    let animated: Bool

    var body: some View {
        Text(text)
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(Theme.ink)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(Theme.gold, in: Capsule())
            .shadow(color: .black.opacity(0.35), radius: 16, y: 8)
            .modifier(ToastMotion(animated: animated))
    }
}

private struct ToastMotion: ViewModifier {
    let animated: Bool

    func body(content: Content) -> some View {
        if animated {
            content
                .transition(.asymmetric(
                    insertion: .scale(scale: 0.96).combined(with: .opacity),
                    removal: .scale(scale: 0.96).combined(with: .opacity)
                ))
        } else {
            content
        }
    }
}

struct PressButtonStyle: ButtonStyle {
    var enabled = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && enabled ? 0.97 : 1)
            .animation(enabled ? Theme.press : nil, value: configuration.isPressed)
    }
}

private struct ChromeIcon: View {
    let system: String
    var active = false
    let help: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: system)
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(active ? Theme.gold : .white.opacity(0.88))
                .frame(width: 22, height: 22)
                .background(Circle().fill(active ? Theme.gold.opacity(0.22) : Theme.fillStrong))
        }
        .buttonStyle(PressButtonStyle())
        .help(help)
    }
}

private struct MiniCapsule: View {
    @EnvironmentObject private var store: ShotStore

    var body: some View {
        ZStack {
            PanelSurface()

            HStack(spacing: 8) {
                ZStack(alignment: .topTrailing) {
                    if let image = store.filteredShots.first?.thumbnail {
                        Image(nsImage: image)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 28, height: 28)
                            .background(Color.white.opacity(0.08))
                            .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                    } else {
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .fill(Theme.fill)
                            .frame(width: 28, height: 28)
                    }
                    Circle()
                        .fill(dotColor)
                        .frame(width: 7, height: 7)
                        .offset(x: 2, y: -2)
                }
                .allowsHitTesting(false)

                Spacer(minLength: 0)

                ChromeIcon(
                    system: store.isPinned ? "pin.fill" : "pin.slash",
                    active: store.isPinned,
                    help: store.isPinned ? "取消置顶" : "置顶"
                ) {
                    store.togglePin()
                }

                ChromeIcon(system: "chevron.up", help: "展开") {
                    store.expand()
                }
            }
            .padding(.horizontal, 10)

            Text("BugShot")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white)
                .allowsHitTesting(false)
        }
    }

    private var dotColor: Color {
        switch store.phase {
        case .noDevice: return .white.opacity(0.35)
        case .deviceLocked: return Color(red: 1, green: 0.72, blue: 0.28)
        case .cataloging: return Theme.gold
        case .ready: return Color(red: 0.42, green: 0.86, blue: 0.48)
        }
    }
}
