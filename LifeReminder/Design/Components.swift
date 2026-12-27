import SwiftUI
import Combine
import UIKit

struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .opacity(configuration.isPressed ? 0.9 : 1)
            .animation(.spring(response: 0.26, dampingFraction: 0.75), value: configuration.isPressed)
    }
}

struct IconTile: View {
    let color: Color
    let icon: String
    var size: CGFloat = 30
    var circle: Bool = false

    var body: some View {
        ZStack {
            Group {
                if circle {
                    Circle().fill(color)
                } else {
                    RoundedRectangle(cornerRadius: size * 0.27, style: .continuous).fill(color)
                }
            }
            Image(systemName: icon)
                .font(.system(size: size * (circle ? 0.5 : 0.55), weight: .semibold))
                .foregroundColor(.white)
        }
        .frame(width: size, height: size)
    }
}

struct GroupCard<Content: View>: View {
    var radius: CGFloat = 24
    var solid: Bool = false
    let content: Content

    init(radius: CGFloat = 24, solid: Bool = false, @ViewBuilder content: () -> Content) {
        self.radius = radius
        self.solid = solid
        self.content = content()
    }

    var body: some View {
        if solid {
            VStack(spacing: 0) { content }
                .solidCard(radius: radius)
        } else {
            VStack(spacing: 0) { content }
                .glassCard(radius: radius)
        }
    }
}

struct CellDivider: View {
    var inset: CGFloat = 16

    var body: some View {
        Rectangle()
            .fill(Theme.separator)
            .frame(height: 0.5)
            .padding(.leading, inset)
    }
}

struct FormCell<Content: View>: View {
    var icon: String? = nil
    var iconColor: Color = Theme.blue
    var title: String? = nil
    var minHeight: CGFloat = 54
    let content: Content

    init(icon: String? = nil,
         iconColor: Color = Theme.blue,
         title: String? = nil,
         minHeight: CGFloat = 54,
         @ViewBuilder content: () -> Content) {
        self.icon = icon
        self.iconColor = iconColor
        self.title = title
        self.minHeight = minHeight
        self.content = content()
    }

    var body: some View {
        HStack(spacing: 12) {
            if let icon = icon {
                IconTile(color: iconColor, icon: icon)
            }
            if let title = title {
                Text(title)
                    .font(Theme.font(17))
                    .foregroundColor(Theme.label)
                    .frame(width: 96, alignment: .leading)
            }
            content
        }
        .padding(.horizontal, 16)
        .frame(minHeight: minHeight)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct SectionTitle: View {
    var title: String
    var trailing: String? = nil
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(Theme.font(22, .bold))
                .foregroundColor(Theme.label)
            Spacer(minLength: 8)
            if let actionTitle = actionTitle, let action = action {
                Button(action: {
                    Haptics.tap()
                    action()
                }) {
                    Text(actionTitle)
                        .font(Theme.font(15, .medium))
                        .foregroundColor(Theme.blue)
                }
                .buttonStyle(.plain)
            } else if let trailing = trailing {
                Text(trailing)
                    .font(Theme.font(15))
                    .foregroundColor(Theme.label2)
            }
        }
    }
}

/// 液态玻璃分段胶囊：选中项是带高光的流体渐变药丸，切换时随弹簧滑动。
struct SegmentedControl: View {
    let items: [String]
    @Binding var selection: Int
    @Namespace private var namespace
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 0) {
            ForEach(items.indices, id: \.self) { index in
                Button(action: {
                    guard selection != index else { return }
                    Haptics.tap()
                    withAnimation(reduceMotion ? nil : .spring(response: 0.42, dampingFraction: 0.78)) {
                        selection = index
                    }
                }) {
                    Text(items[index])
                        .font(Theme.font(14, selection == index ? .semibold : .medium))
                        .foregroundColor(selection == index ? .white : Theme.label2)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .frame(maxWidth: .infinity)
                        .frame(height: 36)
                        .background {
                            if selection == index {
                                ZStack {
                                    Capsule()
                                        .fill(LinearGradient(colors: [Color(hex: 0x38BDF8), Color(hex: 0x2563EB)],
                                                             startPoint: .topLeading,
                                                             endPoint: .bottomTrailing))
                                    Capsule()
                                        .fill(LinearGradient(colors: [Color.white.opacity(0.48), Color.clear],
                                                             startPoint: .top,
                                                             endPoint: .center))
                                    Capsule()
                                        .strokeBorder(Color.white.opacity(0.5), lineWidth: 0.5)
                                }
                                .matchedGeometryEffect(id: "segment", in: namespace)
                                .shadow(color: Color(hex: 0x2563EB).opacity(0.32), radius: 8, x: 0, y: 4)
                            }
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(items[index])
            }
        }
        .padding(3)
        .background(
            ZStack {
                Capsule().fill(Material.ultraThinMaterial)
                Capsule().fill(Theme.fill)
            }
        )
        .overlay(Capsule().strokeBorder(Theme.glassBorder.opacity(0.6), lineWidth: 0.5))
        .overlay(
            Capsule().strokeBorder(
                LinearGradient(colors: [Theme.glassHighlight, Color.clear], startPoint: .top, endPoint: .bottom),
                lineWidth: 0.6
            )
        )
    }
}

struct RingProgress: View {
    var progress: Double

    var body: some View {
        let value = min(1, max(0, progress))
        ZStack {
            GeometryReader { _ in
                ZStack {
                    Circle()
                        .stroke(Theme.fill, lineWidth: 10)
                        .padding(10)
                    Circle()
                        .stroke(Theme.label3, style: StrokeStyle(lineWidth: 1.4, dash: [1, 8.1]))
                        .padding(1)
                    Circle()
                        .trim(from: 0, to: CGFloat(max(0.001, value)))
                        .stroke(
                            LinearGradient(colors: [Color(hex: 0x5AC8FA), Theme.indigo],
                                           startPoint: .topLeading,
                                           endPoint: .bottomTrailing),
                            style: StrokeStyle(lineWidth: 10, lineCap: .round)
                        )
                        .padding(10)
                        .rotationEffect(.degrees(-90))
                        .animation(.easeOut(duration: 1.1), value: value)
                }
            }

            VStack(spacing: 0) {
                HStack(alignment: .firstTextBaseline, spacing: 1) {
                    Text("\(Int((value * 100).rounded()))")
                        .font(Theme.num(36))
                        .foregroundColor(Theme.label)
                    Text("%")
                        .font(Theme.font(15, .semibold))
                        .foregroundColor(Theme.label2)
                }
                Text("已临近")
                    .font(Theme.font(11, .medium))
                    .foregroundColor(Theme.label2)
            }
        }
        .frame(width: 120, height: 120)
    }
}

struct TaskCheck: View {
    let done: Bool
    let color: Color
    var action: () -> Void

    var body: some View {
        Button(action: {
            Haptics.success()
            withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                action()
            }
        }) {
            ZStack {
                Circle()
                    .strokeBorder(done ? Color.clear : color, lineWidth: 1.5)
                if done {
                    Circle().fill(color)
                    Image(systemName: "checkmark")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.white)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .frame(width: 26, height: 26)
            .scaleEffect(done ? 1.06 : 1)
        }
        .buttonStyle(.plain)
    }
}

struct StatTile: View {
    let icon: String
    let tint: Color
    let value: String
    let label: String
    var action: () -> Void = {}

    var body: some View {
        Button(action: {
            Haptics.tap()
            action()
        }) {
            VStack(alignment: .leading, spacing: 8) {
                IconTile(color: tint, icon: icon, size: 34, circle: true)
                Text(value)
                    .font(Theme.num(30))
                    .foregroundColor(Theme.label)
                Text(label)
                    .font(Theme.font(15, .semibold))
                    .foregroundColor(Theme.label2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .glassCard(radius: 22)
        }
        .buttonStyle(PressableStyle())
    }
}

struct PrimaryButton: View {
    let title: String
    var icon: String? = nil
    var isLoading: Bool = false
    var enabled: Bool = true
    var action: () -> Void

    var body: some View {
        Button(action: {
            guard enabled && !isLoading else { return }
            Haptics.tap()
            action()
        }) {
            HStack(spacing: 8) {
                if isLoading {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        .scaleEffect(0.8)
                } else if let icon = icon {
                    Image(systemName: icon)
                        .font(.system(size: 17, weight: .semibold))
                }
                Text(title)
                    .font(Theme.font(17, .semibold))
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background(Capsule().fill(Theme.blue))
            .shadow(color: Theme.blue.opacity(enabled ? 0.35 : 0), radius: 12, x: 0, y: 8)
            .opacity(enabled ? 1 : 0.35)
        }
        .buttonStyle(PressableStyle())
        .disabled(!enabled || isLoading)
    }
}

struct SecondaryButton: View {
    let title: String
    var icon: String? = nil
    var action: () -> Void

    var body: some View {
        Button(action: {
            Haptics.tap()
            action()
        }) {
            HStack(spacing: 8) {
                if let icon = icon {
                    Image(systemName: icon)
                        .font(.system(size: 17, weight: .semibold))
                }
                Text(title)
                    .font(Theme.font(17, .semibold))
            }
            .foregroundColor(Theme.blue)
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background(Capsule().fill(Theme.fill))
        }
        .buttonStyle(PressableStyle())
    }
}

struct MiniPillButton: View {
    let title: String
    var enabled: Bool = true
    var action: () -> Void

    var body: some View {
        Button(action: {
            guard enabled else { return }
            Haptics.tap()
            action()
        }) {
            Text(title)
                .font(Theme.font(14, .semibold))
                .foregroundColor(Theme.blue)
                .padding(.horizontal, 14)
                .frame(height: 32)
                .background(Capsule().fill(Theme.fill))
                .opacity(enabled ? 1 : 0.4)
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }
}

struct GlassCircleButton: View {
    let icon: String
    var size: CGFloat = 44
    var tint: Color = Theme.blue
    var action: () -> Void

    var body: some View {
        Button(action: {
            Haptics.tap()
            action()
        }) {
            Image(systemName: icon)
                .font(.system(size: size * 0.42, weight: .semibold))
                .foregroundColor(tint)
                .frame(width: size, height: size)
                .background(
                    ZStack {
                        Circle().fill(Material.ultraThinMaterial)
                        Circle().fill(Theme.tabGlass)
                    }
                )
                .overlay(Circle().strokeBorder(Theme.glassBorder, lineWidth: 0.5))
                .shadow(color: Theme.shadow, radius: 14, x: 0, y: 8)
        }
        .buttonStyle(PressableStyle())
    }
}

struct WaveformView: View {
    var isRecording: Bool

    var body: some View {
        Group {
            if isRecording {
                TimelineView(.animation) { context in
                    bars(time: context.date.timeIntervalSinceReferenceDate)
                }
            } else {
                bars(time: 0)
            }
        }
        .frame(height: 44)
        .animation(.easeOut(duration: 0.2), value: isRecording)
    }

    private func bars(time: TimeInterval) -> some View {
        HStack(spacing: 3) {
            ForEach(0..<40, id: \.self) { index in
                Capsule()
                    .fill(isRecording ? Theme.red : Theme.label3)
                    .frame(width: 3, height: height(index: index, time: time))
            }
        }
    }

    private func height(index: Int, time: TimeInterval) -> CGFloat {
        guard isRecording else { return 4 }
        let center = 1 - abs(Double(index) - 19.5) / 20
        let wave = abs(sin(time * 6 + Double(index) * 0.6))
        return 4 + CGFloat(wave * 38 * center) + 2
    }
}

struct EmptyStateView: View {
    let icon: String
    let message: String

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 42, weight: .light))
                .foregroundColor(Theme.label3)
            Text(message)
                .font(Theme.font(15))
                .foregroundColor(Theme.label2)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 44)
    }
}

struct ToastBanner: View {
    let text: String
    var ok: Bool = true

    var body: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(ok ? Theme.blue : Theme.red)
                .frame(width: 8, height: 8)
            Text(text)
                .font(Theme.font(15, .semibold))
                .foregroundColor(Theme.label)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 11)
        .background(
            ZStack {
                Capsule().fill(Material.ultraThinMaterial)
                Capsule().fill(Theme.tabGlass)
            }
        )
        .overlay(Capsule().strokeBorder(Theme.glassBorder, lineWidth: 0.5))
        .shadow(color: Theme.shadow, radius: 16, x: 0, y: 8)
    }
}

struct GFCaption: View {
    var text: String

    var body: some View {
        Text(text)
            .font(Theme.font(13))
            .foregroundColor(Theme.label2)
            .lineSpacing(3)
    }
}

// MARK: - 滚动联动（顶栏毛玻璃渐显 + tab bar 自动收起）

/// tab bar 的收起状态单独抽一个对象，避免滚动时每帧带着它一起重绘。
final class TabMiniState: ObservableObject {
    @Published var mini = false
}

/// 对应 HTML 里的 lastY / --p 逻辑，独立成 ObservableObject，
/// 让滚动时不触发 RootView 整体重绘。
final class ScrollChrome: ObservableObject {
    static let spaceName = "life-scroll"

    let miniState = TabMiniState()

    /// 只在顶栏透明度真的变化时才发布，避免整段滚动每帧刷新。
    @Published private(set) var y: CGFloat = 0

    private var raw: CGFloat = 0
    private var publishedOpacity: Double = 0
    private var lastY: CGFloat = 0

    /// 顶栏不透明度：clamp((y - 24) / 28)
    var topBarOpacity: Double {
        Double(min(1, max(0, (raw - 24) / 28)))
    }

    func update(_ value: CGFloat) {
        guard abs(value - raw) > 0.4 else { return }
        raw = value

        let delta = value - lastY
        if abs(delta) > 8 {
            let next = delta > 0 && value > 70
            if next != miniState.mini {
                withAnimation(.spring(response: 0.45, dampingFraction: 0.88)) {
                    miniState.mini = next
                }
            }
            lastY = value
        }

        let opacity = topBarOpacity
        if abs(opacity - publishedOpacity) > 0.01 {
            publishedOpacity = opacity
            y = value
        }
    }

    func reset() {
        raw = 0
        publishedOpacity = 0
        lastY = 0
        if y != 0 { y = 0 }
        if miniState.mini {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.88)) {
                miniState.mini = false
            }
        }
    }
}

struct ScrollOffsetKey: PreferenceKey {
    static var defaultValue: CGFloat = 0

    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

/// 放进每个页面 ScrollView 内容的最内层 VStack 背景里。
/// 用全局坐标 + 首次出现时的基准值，避免命名坐标空间在部分系统版本上取不到值。
struct ScrollTracker: View {
    @State private var base: CGFloat?

    var body: some View {
        GeometryReader { geo in
            let y = geo.frame(in: .global).minY
            Color.clear
                .onAppear {
                    if base == nil { base = y }
                }
                .preference(
                    key: ScrollOffsetKey.self,
                    value: max(0, (base ?? y) - y)
                )
        }
    }
}

/// 监听键盘高度：用于显示「收起键盘」按钮，并避免 tab bar 被键盘顶飞。
final class KeyboardObserver: ObservableObject {
    @Published private(set) var height: CGFloat = 0

    private var tokens: [NSObjectProtocol] = []

    init() {
        let center = NotificationCenter.default
        tokens.append(center.addObserver(forName: UIResponder.keyboardWillShowNotification,
                                         object: nil,
                                         queue: .main) { [weak self] note in
            guard let frame = note.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else { return }
            withAnimation(.easeOut(duration: 0.25)) {
                self?.height = frame.height
            }
        })
        tokens.append(center.addObserver(forName: UIResponder.keyboardWillHideNotification,
                                         object: nil,
                                         queue: .main) { [weak self] _ in
            withAnimation(.easeOut(duration: 0.25)) {
                self?.height = 0
            }
        })
    }

    deinit {
        tokens.forEach { NotificationCenter.default.removeObserver($0) }
    }
}

// MARK: - 液态玻璃基础件

/// 柔和的图标底托（与设置页同款，供其他页面复用）。
struct GlassGlyph: View {
    let icon: String
    let tint: Color
    var size: CGFloat = 32

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.31, style: .continuous)
                .fill(tint.opacity(0.13))
            RoundedRectangle(cornerRadius: size * 0.31, style: .continuous)
                .strokeBorder(tint.opacity(0.18), lineWidth: 0.5)
            Image(systemName: icon)
                .font(.system(size: size * 0.46, weight: .semibold))
                .foregroundColor(tint)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// 液态玻璃流体开关：切换时滑块横向拉伸再回弹。
struct LiquidSwitch: View {
    @Binding var isOn: Bool
    var label: String = ""
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var stretch: CGFloat = 1

    var body: some View {
        Button(action: toggle) {
            ZStack {
                Capsule()
                    .fill(Theme.fill2)
                Capsule()
                    .fill(LinearGradient(colors: [Color(hex: 0x38BDF8), Color(hex: 0x2563EB)],
                                         startPoint: .topLeading,
                                         endPoint: .bottomTrailing))
                    .opacity(isOn ? 1 : 0)
                Capsule()
                    .strokeBorder(Theme.separator, lineWidth: 0.5)

                Circle()
                    .fill(
                        LinearGradient(colors: [Color.white, Color.white.opacity(0.82)],
                                       startPoint: .topLeading,
                                       endPoint: .bottomTrailing)
                    )
                    .overlay(Circle().strokeBorder(Color.white.opacity(0.85), lineWidth: 0.5))
                    .frame(width: 26, height: 26)
                    .shadow(color: Color.black.opacity(0.18), radius: 4, x: 0, y: 2)
                    .scaleEffect(x: stretch, y: 1, anchor: isOn ? .trailing : .leading)
                    .offset(x: isOn ? 11 : -11)
            }
            .frame(width: 56, height: 32)
            .padding(6)
            .contentShape(Rectangle())
            .animation(reduceMotion ? nil : .spring(response: 0.34, dampingFraction: 0.72), value: isOn)
            .animation(reduceMotion ? nil : .spring(response: 0.34, dampingFraction: 0.62), value: stretch)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label.isEmpty ? "开关" : label)
        .accessibilityValue(isOn ? "已开启" : "已关闭")
    }

    private func toggle() {
        Haptics.tap()
        if !reduceMotion {
            stretch = 1.22
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                stretch = 1
            }
        }
        isOn.toggle()
    }
}

// MARK: - 沿边流光输入框

/// 五条彩色光束沿圆角矩形外框匀速绕行；处理中加速、加亮。
struct BorderBeam: View {
    var radius: CGFloat = 26
    var fast: Bool = false
    var lineWidth: CGFloat = 1.4
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let colors: [Color] = [
        Color(hex: 0x6AFCDD), Color(hex: 0x70B7FF), Color(hex: 0xB998FF),
        Color(hex: 0xFF91CE), Color(hex: 0xFFB169)
    ]

    var body: some View {
        Group {
            if reduceMotion {
                canvas(time: 2.4)
            } else {
                TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { context in
                    canvas(time: context.date.timeIntervalSinceReferenceDate)
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func canvas(time: TimeInterval) -> some View {
        Canvas { context, size in
            let inset = lineWidth / 2 + 1
            let rect = CGRect(x: inset, y: inset, width: max(1, size.width - inset * 2), height: max(1, size.height - inset * 2))
            let path = Path(roundedRect: rect, cornerRadius: radius)
            let r = min(radius, min(rect.width, rect.height) / 2)
            let perimeter = max(1, 2 * (rect.width + rect.height - 4 * r) + 2 * CGFloat.pi * r)
            let speed: Double = fast ? 0.52 : 0.15
            let d = time * speed
            let travel = CGFloat(d - floor(d))
            let len = perimeter * (fast ? 0.16 : 0.095)

            for (index, color) in colors.enumerated() {
                let raw = travel + CGFloat(index) * 0.2
                let phase = -(raw - raw.rounded(.down)) * perimeter

                var glow = context
                glow.opacity = fast ? 0.36 : 0.18
                glow.stroke(path, with: .color(color),
                            style: StrokeStyle(lineWidth: lineWidth * 3.4, lineCap: .round,
                                               dash: [len * 1.1, perimeter - len * 1.1], dashPhase: phase))

                var mid = context
                mid.opacity = fast ? 0.95 : 0.62
                mid.stroke(path, with: .color(color),
                           style: StrokeStyle(lineWidth: lineWidth, lineCap: .round,
                                              dash: [len, perimeter - len], dashPhase: phase))

                var core = context
                core.opacity = fast ? 0.95 : 0.72
                core.stroke(path, with: .color(.white),
                            style: StrokeStyle(lineWidth: lineWidth * 0.55, lineCap: .round,
                                               dash: [len * 0.32, perimeter - len * 0.32], dashPhase: phase - len * 0.3))
            }
        }
    }
}

// MARK: - 思考粒子球

enum OrbMode: Equatable {
    case thinking
    case aggregating
    case done
}

/// 三维点阵投影成球：思考时旋转、聚合时收拢成团、完成时排成圆环并画出对勾。
struct ThinkingOrbView: View {
    var mode: OrbMode = .thinking
    var size: CGFloat = 120
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let points: [(x: Double, y: Double, z: Double)] = {
        var result: [(x: Double, y: Double, z: Double)] = []
        result.reserveCapacity(192)
        for i in 0..<192 {
            let lat = Double.pi * (Double(i % 12) + 0.5) / 12
            let lon = 2 * Double.pi * Double(i / 12) / 16
            result.append((sin(lat) * cos(lon), cos(lat), sin(lat) * sin(lon)))
        }
        return result
    }()

    var body: some View {
        Group {
            if reduceMotion {
                orbCanvas(time: 1.2)
            } else {
                TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { context in
                    orbCanvas(time: context.date.timeIntervalSinceReferenceDate)
                }
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    private func orbCanvas(time: TimeInterval) -> some View {
        Canvas { context, canvasSize in
            let t = time
            let w = Double(canvasSize.width)
            let h = Double(canvasSize.height)
            let cx = w / 2
            let cy = h / 2
            let baseScale = w * 0.31
            let dotScale = w / 460.0

            var projected: [(x: Double, y: Double, z: Double)] = []
            projected.reserveCapacity(192)

            for (i, p) in Self.points.enumerated() {
                var tx = p.x
                var ty = p.y
                var tz = p.z
                if mode == .aggregating {
                    let a = t * 0.8 + Double(i) * 2.4
                    let b = t * 1.4 + Double(i) * 0.71
                    tx = 0.54 * cos(a) * sin(b)
                    ty = 0.54 * cos(b)
                    tz = 0.56 * sin(a) * sin(b)
                } else if mode == .done {
                    let a = Double(i) * Double.pi / 96
                    tx = 0.82 * cos(a)
                    ty = 0.82 * sin(a)
                    tz = 0
                }

                let rot = mode == .done ? 0 : t * 0.88
                let u = tx * cos(rot) + tz * sin(rot)
                let v = tz * cos(rot) - tx * sin(rot)
                let tilt = mode == .done ? 0 : 0.34 + 0.26 * sin(t)
                let py = ty * cos(tilt) - v * sin(tilt)
                let pz = ty * sin(tilt) + v * cos(tilt)
                projected.append((u, py, pz))
            }

            projected.sort { $0.z < $1.z }

            for dot in projected {
                let depth = (1 + dot.z) / 2
                let factor = baseScale / (1 - dot.z * 0.16)
                let px = cx + dot.x * factor
                let py = cy + dot.y * factor
                let radius = (mode == .done ? 2.0 : (1.65 + 3.7 * depth * depth)) * dotScale * 1.3
                let color: Color = mode == .done ? Color(hex: 0x9DFFDA) : Color(hex: 0xDCF2FF)

                let glow = CGRect(x: px - radius * 2.3, y: py - radius * 2.3, width: radius * 4.6, height: radius * 4.6)
                context.fill(Path(ellipseIn: glow), with: .color(color.opacity(0.07 + 0.08 * depth)))

                let core = CGRect(x: px - radius, y: py - radius, width: radius * 2, height: radius * 2)
                context.fill(Path(ellipseIn: core), with: .color(color.opacity(0.18 + 0.82 * depth * depth)))
            }

            if mode == .done {
                var check = Path()
                check.move(to: CGPoint(x: cx - w * 0.105, y: cy + 0.005 * h))
                check.addLine(to: CGPoint(x: cx - w * 0.025, y: cy + h * 0.078))
                check.addLine(to: CGPoint(x: cx + w * 0.118, y: cy - h * 0.07))
                context.stroke(check, with: .color(Color(hex: 0x9DFFDA)),
                               style: StrokeStyle(lineWidth: max(2.5, w * 0.024), lineCap: .round, lineJoin: .round))
            }
        }
    }
}

// MARK: - 双极能量环

/// 两组极坐标光流按不同频率错位，冷暖两色叠加；外圈 80 根短刻度 + 一条进度弧显示真实比例。
/// 进度用弹簧插值，数字同步滚动；完成瞬间触发一次向外扩散的光环与粒子。
struct EnergyRingView: View {
    var progress: Double
    var size: CGFloat = 120
    var caption: String = "已临近"
    var celebrates: Bool = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var burstStart: Date?
    @State private var lastProgress: Double = -1

    private var clamped: Double { min(1, max(0, progress)) }
    private var completed: Bool { clamped >= 0.999 }

    var body: some View {
        ZStack {
            Circle()
                .fill(RadialGradient(colors: [Color(hex: 0x38BDF8).opacity(completed ? 0.26 : 0.13),
                                               Color(hex: 0x2563EB).opacity(0.10),
                                               Color.clear],
                                      center: .center,
                                      startRadius: 0,
                                      endRadius: size * 0.62))
                .frame(width: size * 1.16, height: size * 1.16)
                .blur(radius: 10)

            if reduceMotion {
                EnergyRingAnimated(progress: clamped, time: 1.6, burst: -1, ringSize: size)
            } else {
                TimelineView(.animation(minimumInterval: 1.0 / 24.0)) { context in
                    EnergyRingAnimated(progress: clamped,
                                       time: context.date.timeIntervalSinceReferenceDate,
                                       burst: burstAge(at: context.date),
                                       ringSize: size)
                }
            }

            VStack(spacing: 0) {
                HStack(alignment: .firstTextBaseline, spacing: 1) {
                    EnergyRingNumber(value: clamped * 100, fontSize: size * 0.29)
                        .foregroundColor(Theme.label)
                    Text("%")
                        .font(Theme.font(size * 0.125, .semibold))
                        .foregroundColor(Theme.label2)
                }
                if !caption.isEmpty {
                    Text(caption)
                        .font(Theme.font(max(10, size * 0.09), .medium))
                        .foregroundColor(completed ? Color(hex: 0x4ADE80) : Theme.label2)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
            }
        }
        .frame(width: size, height: size)
        .animation(reduceMotion ? nil : .spring(response: 0.85, dampingFraction: 0.78), value: clamped)
        .onAppear { lastProgress = clamped }
        .onChange(of: clamped) { value in
            if celebrates, value >= 0.999, lastProgress >= 0, lastProgress < 0.999, !reduceMotion {
                burstStart = Date()
                Haptics.success()
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                    burstStart = nil
                }
            }
            lastProgress = value
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("进度 \(Int((clamped * 100).rounded()))%")
    }

    private func burstAge(at date: Date) -> Double {
        guard let start = burstStart else { return -1 }
        let age = date.timeIntervalSince(start)
        return age >= 0 && age <= 1.1 ? age : -1
    }
}

private struct EnergyRingAnimated: View, Animatable {
    var progress: Double
    let time: TimeInterval
    let burst: Double
    let ringSize: CGFloat

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    var body: some View {
        EnergyRingCanvas(progress: progress, time: time, burst: burst, ringSize: ringSize)
    }
}

private struct EnergyRingNumber: View, Animatable {
    var value: Double
    let fontSize: CGFloat

    var animatableData: Double {
        get { value }
        set { value = newValue }
    }

    var body: some View {
        Text("\(Int(min(100, max(0, value)).rounded()))")
            .font(Theme.num(fontSize))
            .lineLimit(1)
            .minimumScaleFactor(0.7)
    }
}

private struct EnergyRingCanvas: View {
    let progress: Double
    let time: TimeInterval
    let burst: Double
    let ringSize: CGFloat

    private let canvasScale: CGFloat = 1.45

    var body: some View {
        Canvas { context, canvasSize in
            let side = min(canvasSize.width, canvasSize.height) / canvasScale
            let scale = side / 260.0
            let tau = Double.pi * 2
            let t = time
            let now = progress * 100
            let done = progress >= 0.999

            context.translateBy(x: canvasSize.width / 2, y: canvasSize.height / 2)
            context.scaleBy(x: scale, y: scale)

            // 外圈 80 根短刻度：随进度逐根点亮
            context.drawLayer { layer in
                for i in 0..<80 {
                    let lit = i < Int((0.8 * now).rounded())
                    let color = lit ? Color(hex: 0x9CC8FF).opacity(done ? 0.96 : 0.82) : Color.white.opacity(0.14)
                    let rect = CGRect(x: 0, y: -123, width: 1.4, height: i % 10 == 0 ? 6 : 3)
                    layer.fill(Path(rect), with: .color(color))
                    layer.rotate(by: .radians(tau / 80))
                }
            }

            // 进度弧 + 头部光点
            if progress > 0.002 {
                let radius: CGFloat = 108
                var arc = Path()
                arc.addArc(center: .zero,
                           radius: radius,
                           startAngle: .degrees(-90),
                           endAngle: .degrees(-90 + 360 * progress),
                           clockwise: false)
                var glow = context
                glow.blendMode = .plusLighter
                glow.opacity = 0.26
                glow.stroke(arc, with: .color(Color(hex: 0x38BDF8)),
                            style: StrokeStyle(lineWidth: 8, lineCap: .round))
                var stroke = context
                stroke.blendMode = .plusLighter
                stroke.stroke(arc,
                              with: .linearGradient(Gradient(colors: [Color(hex: 0x2563EB), Color(hex: 0x38BDF8), Color(hex: 0xE0F2FF)]),
                                                    startPoint: CGPoint(x: -radius, y: 0),
                                                    endPoint: CGPoint(x: radius, y: 0)),
                              style: StrokeStyle(lineWidth: 2.4, lineCap: .round))
                let angle = -Double.pi / 2 + tau * progress
                let head = CGPoint(x: cos(angle) * Double(radius), y: sin(angle) * Double(radius))
                let headGradient = Gradient(stops: [
                    .init(color: Color.white.opacity(0.95), location: 0),
                    .init(color: Color(hex: 0x7DD3FC).opacity(0.55), location: 0.35),
                    .init(color: Color(hex: 0x38BDF8).opacity(0), location: 1)
                ])
                var headContext = context
                headContext.blendMode = .plusLighter
                headContext.fill(Path(ellipseIn: CGRect(x: head.x - 12, y: head.y - 12, width: 24, height: 24)),
                                 with: .radialGradient(headGradient, center: head, startRadius: 0, endRadius: 12))
                headContext.fill(Path(ellipseIn: CGRect(x: head.x - 2.2, y: head.y - 2.2, width: 4.4, height: 4.4)),
                                 with: .color(.white))
            }

            // 冷暖两色极坐标光流
            context.blendMode = .plusLighter
            for p in 0..<2 {
                let phase = Double(p) * Double.pi + t * (done ? 0.64 : 0.44) - 0.87
                let col: (Double, Double, Double) = p == 1 ? (78, 177, 255) : (255, 93, 46)
                let base = Color(.sRGB, red: col.0 / 255, green: col.1 / 255, blue: col.2 / 255, opacity: 1)
                let bx = 86 * cos(phase)
                let by = 86 * sin(phase)
                let blobCenter = CGPoint(x: bx, y: by)

                let bgGradient = Gradient(stops: [
                    .init(color: base.opacity(0.42), location: 0),
                    .init(color: base.opacity(0.038), location: 0.6),
                    .init(color: base.opacity(0), location: 1)
                ])
                let bgRect = CGRect(x: bx - 100, y: by - 100, width: 200, height: 200)
                context.fill(Path(ellipseIn: bgRect),
                             with: .radialGradient(bgGradient, center: blobCenter, startRadius: 0, endRadius: 100))

                let lightGradient = Gradient(stops: [
                    .init(color: base.opacity(0.72), location: 0),
                    .init(color: base.opacity(0.30), location: 0.22),
                    .init(color: base.opacity(0.07), location: 0.6),
                    .init(color: base.opacity(0), location: 1)
                ])
                let shading = GraphicsContext.Shading.radialGradient(lightGradient,
                                                                     center: blobCenter,
                                                                     startRadius: 0,
                                                                     endRadius: 179)

                for j in -2..<11 {
                    var path = Path()
                    let segments = 72
                    for i in 0...segments {
                        let a = Double(i) / Double(segments) * tau + phase - Double.pi
                        let hh = abs(sin((a - phase) * 0.5))
                        let m = j < 0 ? 0.0 : Double(j - 5)
                        let r = 86
                            + sin(a * 4 + t * 2.7 + m * 0.08) * 5
                            + (6 + now * 0.08) * sin(a * 7 - t * 2 + m * 0.14) * exp(-hh * 5)
                            + m * (1 + hh * 0.6) * sin(a * 3 + t)
                        let pt = CGPoint(x: cos(a) * r, y: sin(a) * r)
                        if i == 0 {
                            path.move(to: pt)
                        } else {
                            path.addLine(to: pt)
                        }
                    }
                    var layer = context
                    layer.opacity = j < 0 ? 0.06 : 0.46
                    layer.stroke(path, with: shading,
                                 style: StrokeStyle(lineWidth: j < 0 ? CGFloat(-j) * 8 : 0.85, lineCap: .round))
                }
            }

            // 完成瞬间：向外扩散的光环 + 粒子
            if burst >= 0 && burst <= 1.1 {
                let p = min(1, burst / 1.0)
                let ease = 1 - pow(1 - p, 3)
                var ring = context
                ring.blendMode = .plusLighter
                let pulseRadius = 122 + CGFloat(ease) * 46
                ring.opacity = Double(1 - p) * 0.8
                ring.stroke(Path(ellipseIn: CGRect(x: -pulseRadius, y: -pulseRadius, width: pulseRadius * 2, height: pulseRadius * 2)),
                            with: .color(Color(hex: 0x7DD3FC)),
                            style: StrokeStyle(lineWidth: 2.2))

                var flash = context
                flash.blendMode = .plusLighter
                flash.opacity = Double(1 - p) * 0.22
                let flashRect = CGRect(x: -90, y: -90, width: 180, height: 180)
                flash.fill(Path(ellipseIn: flashRect),
                           with: .radialGradient(Gradient(colors: [Color(hex: 0x7DD3FC), Color.clear]),
                                                 center: .zero, startRadius: 0, endRadius: 90))

                for i in 0..<22 {
                    let angle = Double(i) / 22 * tau + 0.15
                    let distance = 110 + CGFloat(ease) * CGFloat(38 + (i % 3) * 8)
                    let pt = CGPoint(x: cos(angle) * Double(distance), y: sin(angle) * Double(distance))
                    let dotSize: CGFloat = i % 4 == 0 ? 4.2 : 2.6
                    let dotColor: Color = i % 3 == 0 ? Color(hex: 0xFFB169) : (i % 2 == 0 ? Color(hex: 0x7DD3FC) : Color.white)
                    var dot = context
                    dot.blendMode = .plusLighter
                    dot.opacity = Double(1 - p)
                    dot.fill(Path(ellipseIn: CGRect(x: pt.x - dotSize / 2, y: pt.y - dotSize / 2, width: dotSize, height: dotSize)),
                             with: .color(dotColor))
                }
            }
        }
        .frame(width: ringSize * canvasScale, height: ringSize * canvasScale)
    }
}

// MARK: - iOS 刻度倒计时

/// 60 根短刻度围着中心数字；一小时内按分钟熄灭，最后一分钟按秒熄灭，数字从下方滑入。
struct TickCountdownRing: View {
    var secondsLeft: TimeInterval
    var size: CGFloat = 140
    var tint: Color = Theme.blue
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var litCount: Int {
        if secondsLeft <= 0 { return 0 }
        if secondsLeft <= 60 { return max(1, min(60, Int(ceil(secondsLeft)))) }
        return max(1, min(60, Int(ceil(secondsLeft / 60))))
    }

    private var timeText: String {
        if secondsLeft <= 0 { return "00:00" }
        let parts = Fmt.countdown(secondsLeft)
        if parts.hours > 0 {
            return String(format: "%d:%02d", parts.hours, parts.minutes)
        }
        return String(format: "%02d:%02d", parts.minutes, parts.seconds)
    }

    private var captionText: String {
        if secondsLeft <= 0 { return "已到时间" }
        let parts = Fmt.countdown(secondsLeft)
        if parts.hours > 0 { return "\(parts.hours) 时 \(String(format: "%02d", parts.minutes)) 分后" }
        return "距到期"
    }

    var body: some View {
        ZStack {
            ForEach(0..<60, id: \.self) { index in
                let major = index % 5 == 0
                let lit = index < litCount
                Capsule()
                    .fill(lit ? tint.opacity(0.95) : Theme.label3.opacity(0.5))
                    .frame(width: major ? 2.4 : 1.6, height: major ? 10 : 6)
                    .offset(y: -(size / 2 - 7))
                    .rotationEffect(.degrees(Double(index) * 6))
            }

            ZStack {
                Text(timeText)
                    .font(Theme.num(secondsLeft >= 3600 ? size * 0.17 : size * 0.235))
                    .foregroundColor(secondsLeft <= 0 ? Theme.red : tint)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .id(timeText)
                    .transition(.asymmetric(
                        insertion: .move(edge: .bottom).combined(with: .opacity),
                        removal: .move(edge: .top).combined(with: .opacity)
                    ))
            }
            .frame(width: size * 0.68)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.21), value: timeText)

            Text(captionText)
                .font(Theme.font(11, .medium))
                .foregroundColor(secondsLeft <= 0 ? Theme.red : Theme.label2)
                .offset(y: size * 0.16)
        }
        .frame(width: size, height: size)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.5), value: litCount)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(secondsLeft <= 0 ? "已到时间" : "剩余 \(timeText)")
    }
}

// MARK: - 长虹玻璃时钟

/// 深色控制台风格：大号时间被竖直棱条分段偏折；拖动玻璃把手改变分割位置，点右上角切换细棱 / 宽棱。
struct FlutedGlassClock: View {
    @State private var divider: CGFloat = 0.58
    @State private var fine = false

    var body: some View {
        TimelineView(.periodic(from: Date(), by: 1)) { context in
            GeometryReader { geo in
                let edge = divider * geo.size.width
                ZStack(alignment: .topLeading) {
                    LinearGradient(colors: [Color(hex: 0x05070D), Color(hex: 0x0A1222), Color(hex: 0x0F2140)],
                                   startPoint: .topLeading,
                                   endPoint: .bottomTrailing)

                    Circle()
                        .fill(Color(hex: 0x38BDF8).opacity(0.24))
                        .frame(width: 170, height: 170)
                        .blur(radius: 44)
                        .offset(x: -70, y: -70)
                    Circle()
                        .fill(Color(hex: 0x2563EB).opacity(0.30))
                        .frame(width: 180, height: 180)
                        .blur(radius: 46)
                        .offset(x: geo.size.width - 100, y: geo.size.height - 90)

                    Canvas { ctx, canvasSize in
                        let date = context.date
                        let timeString = Self.hourMinute(date)
                        let dateString = "\(Fmt.dateLine(date)) · 现在"
                        let bigFont = Font.system(size: canvasSize.width * 0.205, weight: .bold, design: .rounded)
                        let smallFont = Font.system(size: max(11, canvasSize.width * 0.036), weight: .medium)
                        let clock = Text(verbatim: timeString).font(bigFont).foregroundColor(.white)
                        let sub = Text(verbatim: dateString).font(smallFont).foregroundColor(Color.white.opacity(0.62))
                        let center = CGPoint(x: canvasSize.width * 0.5, y: canvasSize.height * 0.46)
                        let subPoint = CGPoint(x: canvasSize.width * 0.5, y: canvasSize.height * 0.78)

                        var plain = ctx
                        plain.clip(to: Path(CGRect(x: 0, y: 0, width: max(0, edge), height: canvasSize.height)))
                        plain.draw(clock, at: center)
                        plain.draw(sub, at: subPoint)

                        let step: CGFloat = fine ? 10 : 24
                        let ridge = max(8, edge)
                        var x = ridge
                        while x < canvasSize.width {
                            let wave = sin((x - ridge) * 2 * CGFloat.pi / step)
                            let cut = Path(CGRect(x: x, y: 0, width: 1.3, height: canvasSize.height))
                            var band = ctx
                            band.clip(to: cut)
                            band.draw(clock, at: CGPoint(x: center.x + wave * step * 0.26, y: center.y))
                            band.draw(sub, at: CGPoint(x: subPoint.x + wave * step * 0.26, y: subPoint.y))
                            band.fill(cut, with: .color(.white.opacity(Double((1 + wave) * 0.11))))
                            if Int(x) % 3 == 0 {
                                band.fill(cut, with: .color(Color(hex: 0x38BDF8).opacity(Double(max(0, wave) * 0.24))))
                            }
                            x += 1
                        }

                        let lineRect = CGRect(x: ridge - 1, y: 0, width: 2, height: canvasSize.height)
                        ctx.fill(Path(lineRect), with: .color(.white.opacity(0.26)))
                        let glowRect = CGRect(x: ridge - 6, y: 0, width: 12, height: canvasSize.height)
                        ctx.fill(Path(glowRect), with: .color(Color(hex: 0x38BDF8).opacity(0.08)))
                    }

                    Capsule()
                        .fill(Material.ultraThinMaterial)
                        .overlay(Capsule().fill(Color(hex: 0x0B1220).opacity(0.55)))
                        .overlay(Capsule().strokeBorder(Color.white.opacity(0.42), lineWidth: 0.8))
                        .overlay(Capsule().fill(Color.white.opacity(0.9)).frame(width: 3, height: 34))
                        .frame(width: 30, height: 68)
                        .shadow(color: Color.black.opacity(0.5), radius: 8, x: 0, y: 4)
                        .position(x: edge, y: geo.size.height / 2)
                        .gesture(
                            DragGesture(minimumDistance: 0, coordinateSpace: .named("fluted-clock"))
                                .onChanged { value in
                                    divider = min(0.9, max(0.16, value.location.x / max(1, geo.size.width)))
                                }
                        )

                    HStack {
                        labelPill("长虹玻璃")
                        Spacer()
                        Button(action: {
                            Haptics.soft()
                            withAnimation(.easeOut(duration: 0.2)) { fine.toggle() }
                        }) {
                            labelPill(fine ? "宽棱" : "细棱")
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(14)
                }
                .coordinateSpace(name: "fluted-clock")
            }
        }
        .frame(height: 142)
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous)
            .strokeBorder(LinearGradient(colors: [Color.white.opacity(0.24), Color.white.opacity(0.06)],
                                         startPoint: .top, endPoint: .bottom), lineWidth: 0.8))
        .shadow(color: Color.black.opacity(0.55), radius: 20, x: 0, y: 12)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("玻璃时钟，当前时间")
    }

    private func labelPill(_ text: String) -> some View {
        Text(text)
            .font(Theme.font(11, .semibold))
            .foregroundColor(Color.white.opacity(0.88))
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .background(Capsule().fill(Color.white.opacity(0.10)))
            .overlay(Capsule().strokeBorder(Color.white.opacity(0.18), lineWidth: 0.5))
    }

    private static let formatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "HH:mm"
        return f
    }()

    private static func hourMinute(_ date: Date) -> String {
        formatter.string(from: date)
    }
}

// MARK: - 按住显影卡

/// 内容默认被磨砂与颗粒遮住，按住约 1 秒后圆形显影；松手立即恢复遮挡。
struct HoldRevealCard<Revealed: View>: View {
    let eyebrow: String
    let title: String
    let hint: String
    let lockedText: String
    let revealed: Revealed

    @GestureState private var holding = false
    @State private var progress: CGFloat = 0
    @State private var unlocked = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(eyebrow: String,
         title: String,
         hint: String,
         lockedText: String,
         @ViewBuilder revealed: () -> Revealed) {
        self.eyebrow = eyebrow
        self.title = title
        self.hint = hint
        self.lockedText = lockedText
        self.revealed = revealed()
    }

    var body: some View {
        let revealedNow = holding && unlocked
        ZStack {
            LinearGradient(colors: [Color(hex: 0x0B1220), Color(hex: 0x16233F), Color(hex: 0x0B1220)],
                           startPoint: .topLeading,
                           endPoint: .bottomTrailing)

            Circle()
                .fill(Color(hex: 0x38BDF8).opacity(0.34))
                .frame(width: 180, height: 180)
                .blur(radius: 46)
                .offset(x: -110, y: -50)
            Circle()
                .fill(Color(hex: 0x6155F5).opacity(0.34))
                .frame(width: 160, height: 160)
                .blur(radius: 46)
                .offset(x: 120, y: 60)

            if revealedNow {
                Circle()
                    .fill(RadialGradient(colors: [Color.white.opacity(0.22), Color.white.opacity(0.04), Color.clear],
                                          center: .center,
                                          startRadius: 0,
                                          endRadius: 150))
                    .frame(width: 300, height: 300)
                    .transition(.scale(scale: 0.3).combined(with: .opacity))
            }

            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .center, spacing: 10) {
                    Image(systemName: revealedNow ? "lock.open.fill" : "lock.fill")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(revealedNow ? Color(hex: 0x6AFCDD) : Color.white.opacity(0.65))
                        .frame(width: 26, height: 26)
                        .background(Circle().fill(Color.white.opacity(0.12)))

                    VStack(alignment: .leading, spacing: 1) {
                        Text(eyebrow)
                            .font(Theme.font(11, .semibold))
                            .foregroundColor(Color.white.opacity(0.55))
                            .tracking(0.6)
                        Text(title)
                            .font(Theme.font(15, .semibold))
                            .foregroundColor(.white)
                    }

                    Spacer(minLength: 0)

                    ZStack {
                        Circle().stroke(Color.white.opacity(0.18), lineWidth: 2.5)
                        Circle()
                            .trim(from: 0, to: progress)
                            .stroke(Color(hex: 0x6AFCDD), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        Image(systemName: revealedNow ? "checkmark" : "touchid")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(revealedNow ? Color(hex: 0x6AFCDD) : Color.white.opacity(0.85))
                    }
                    .frame(width: 30, height: 30)
                }

                ZStack(alignment: .leading) {
                    if revealedNow {
                        revealed
                            .transition(.opacity.combined(with: .scale(scale: 0.96, anchor: .leading)))
                    } else {
                        Text(lockedText)
                            .font(Theme.font(18, .bold))
                            .foregroundColor(Color.white.opacity(0.84))
                            .blur(radius: 4.5)
                            .overlay(GrainOverlay().opacity(0.55))
                            .transition(.opacity)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .frame(minHeight: 46, alignment: .leading)

                Text(hint)
                    .font(Theme.font(12))
                    .foregroundColor(Color.white.opacity(0.58))
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
            }
            .padding(18)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous)
            .strokeBorder(Color.white.opacity(0.14), lineWidth: 0.8))
        .shadow(color: Color(hex: 0x0B1220).opacity(0.35), radius: 16, x: 0, y: 10)
        .contentShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .gesture(
            DragGesture(minimumDistance: 0)
                .updating($holding) { _, down, _ in down = true }
                .onEnded { _ in Haptics.soft() }
        )
        .task(id: holding) {
            if !holding {
                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.22)) {
                    progress = 0
                    unlocked = false
                }
                return
            }
            unlocked = false
            progress = 0
            let steps = 24
            for step in 1...steps {
                if Task.isCancelled || !holding { return }
                try? await Task.sleep(nanoseconds: 40_000_000)
                if Task.isCancelled || !holding { return }
                withAnimation(reduceMotion ? nil : .linear(duration: 0.04)) {
                    progress = CGFloat(step) / CGFloat(steps)
                }
            }
            if holding && !Task.isCancelled {
                unlocked = true
                Haptics.success()
            }
        }
        .animation(reduceMotion ? nil : .spring(response: 0.4, dampingFraction: 0.82), value: revealedNow)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title)，\(revealedNow ? hint : "按住显影")")
    }
}

private struct GrainOverlay: View {
    var body: some View {
        Canvas { ctx, size in
            var seed: UInt64 = 0x9E3779B97F4A7C15
            for _ in 0..<140 {
                seed = seed &* 6364136223846793005 &+ 1442695040888963407
                let rx = Double((seed >> 33) & 0xFFFFFF) / Double(0xFFFFFF)
                seed = seed &* 6364136223846793005 &+ 1442695040888963407
                let ry = Double((seed >> 33) & 0xFFFFFF) / Double(0xFFFFFF)
                let rect = CGRect(x: rx * Double(size.width), y: ry * Double(size.height), width: 1.2, height: 1.2)
                ctx.fill(Path(ellipseIn: rect), with: .color(.white.opacity(0.35)))
            }
        }
        .blendMode(.overlay)
        .allowsHitTesting(false)
    }
}

// MARK: - 云层融合气泡

struct CloudBubbleItem: Identifiable {
    let id = UUID()
    let icon: String
    let value: String
    let label: String
}

/// 三枚圆形玻璃气泡默认融成一团，点「展开指数」拉开；点单个气泡切换主读数。
struct CloudBubbleCluster: View {
    let eyebrow: String
    let title: String
    let defaultMain: String
    let defaultCaption: String
    let items: [CloudBubbleItem]
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var open = false
    @State private var selected: Int?

    private var motion: Animation? {
        reduceMotion ? nil : .spring(response: 0.54, dampingFraction: 0.74)
    }

    private var mainValue: String {
        if let selected = selected, items.indices.contains(selected) {
            return items[selected].value
        }
        return defaultMain
    }

    private var mainCaption: String {
        if let selected = selected, items.indices.contains(selected) {
            return items[selected].label
        }
        return defaultCaption
    }

    var body: some View {
        VStack(spacing: 14) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "cloud.fill")
                        .font(.system(size: 12, weight: .semibold))
                    Text(eyebrow)
                        .font(Theme.font(12, .semibold))
                        .tracking(0.6)
                }
                .foregroundColor(Color.white.opacity(0.84))
                Spacer()
                Text(title)
                    .font(Theme.font(12, .medium))
                    .foregroundColor(Color.white.opacity(0.62))
            }

            VStack(spacing: 2) {
                Text(mainValue)
                    .font(Theme.num(46))
                    .foregroundColor(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.55)
                Text(mainCaption)
                    .font(Theme.font(13, .medium))
                    .foregroundColor(Color.white.opacity(0.8))
            }
            .animation(motion, value: selected)

            ZStack {
                Capsule()
                    .fill(Color.white.opacity(0.16))
                    .frame(width: 190, height: 78)
                    .blur(radius: 16)
                    .opacity(open ? 0 : 0.9)

                HStack(spacing: open ? 26 : 2) {
                    ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                        Button(action: {
                            Haptics.soft()
                            withAnimation(motion) {
                                selected = selected == index ? nil : index
                                open = true
                            }
                        }) {
                            VStack(spacing: 3) {
                                Image(systemName: item.icon)
                                    .font(.system(size: 17, weight: .semibold))
                                Text(item.value)
                                    .font(Theme.num(17))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.7)
                                Text(item.label)
                                    .font(Theme.font(10, .medium))
                                    .opacity(0.78)
                            }
                            .foregroundColor(.white)
                            .frame(width: 74, height: 74)
                            .background(
                                ZStack {
                                    Circle().fill(Material.ultraThinMaterial)
                                    Circle().fill(Color.white.opacity(selected == index ? 0.32 : 0.16))
                                }
                            )
                            .overlay(Circle().strokeBorder(Color.white.opacity(selected == index ? 0.78 : 0.32), lineWidth: 0.8))
                            .shadow(color: Color.black.opacity(open ? 0.18 : 0.08), radius: open ? 12 : 6, x: 0, y: 6)
                            .scaleEffect(selected == index ? 1.06 : 1)
                            .offset(y: open && index == 1 ? -22 : 0)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("\(item.label) \(item.value)")
                    }
                }
            }
            .frame(height: 122)

            Button(action: {
                Haptics.tap()
                withAnimation(motion) {
                    open.toggle()
                }
            }) {
                HStack(spacing: 6) {
                    Text(open ? "收拢指数" : "展开指数")
                    Image(systemName: open ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right")
                        .font(.system(size: 11, weight: .semibold))
                }
                .font(Theme.font(13, .semibold))
                .foregroundColor(.white)
                .padding(.horizontal, 16)
                .frame(height: 36)
                .background(Capsule().fill(Color.white.opacity(0.16)))
                .overlay(Capsule().strokeBorder(Color.white.opacity(0.32), lineWidth: 0.6))
            }
            .buttonStyle(PressableStyle())
            .accessibilityLabel(open ? "收拢指数" : "展开指数")
        }
        .padding(18)
        .frame(maxWidth: .infinity)
        .background(
            ZStack {
                LinearGradient(colors: [Color(hex: 0x1D4ED8), Color(hex: 0x2563EB), Color(hex: 0x6155F5)],
                               startPoint: .topLeading,
                               endPoint: .bottomTrailing)
                Circle()
                    .fill(Color(hex: 0x38BDF8).opacity(0.55))
                    .frame(width: 190, height: 190)
                    .blur(radius: 50)
                    .offset(x: -120, y: -80)
                Circle()
                    .fill(Color(hex: 0xFF8D28).opacity(0.34))
                    .frame(width: 160, height: 160)
                    .blur(radius: 50)
                    .offset(x: 130, y: 90)
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous)
            .strokeBorder(Color.white.opacity(0.24), lineWidth: 0.8))
        .shadow(color: Color(hex: 0x1D4ED8).opacity(0.28), radius: 18, x: 0, y: 10)
    }
}

// MARK: - 声量极光面板 + 潮汐音量柱

enum VoicePanelPhase: Equatable {
    case idle
    case listening
    case transcribing
}

private struct WaveLiquid: Shape {
    var level: CGFloat
    var phase: Double

    var animatableData: CGFloat {
        get { level }
        set { level = newValue }
    }

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let clamped = min(1, max(0, level))
        let baseY = rect.height * (1 - clamped)
        let amp = clamped <= 0.001 ? 0 : 2.0 + clamped * 2.6
        let steps = 24
        path.move(to: CGPoint(x: 0, y: rect.height))
        for i in 0...steps {
            let ratio = CGFloat(i) / CGFloat(steps)
            let x = rect.width * ratio
            let wave = CGFloat(sin(Double(ratio) * Double.pi * 2 * 1.5 + phase)) * amp
                + CGFloat(sin(Double(ratio) * Double.pi * 2 * 2.2 - phase * 1.4)) * amp * 0.4
            path.addLine(to: CGPoint(x: x, y: min(rect.height, max(0, baseY + wave))))
        }
        path.addLine(to: CGPoint(x: rect.width, y: rect.height))
        path.closeSubpath()
        return path
    }
}

struct TidalLevelBar: View {
    var level: CGFloat
    var width: CGFloat = 34
    var height: CGFloat = 86
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Group {
            if reduceMotion {
                TidalTube(level: level, phase: 0)
            } else {
                TimelineView(.animation(minimumInterval: 1.0 / 24.0)) { context in
                    TidalTube(level: level, phase: context.date.timeIntervalSinceReferenceDate * 2.4)
                }
            }
        }
        .frame(width: width, height: height)
        .animation(.spring(response: 0.42, dampingFraction: 0.42), value: level)
        .accessibilityHidden(true)
    }
}

private struct TidalTube: View {
    var level: CGFloat
    var phase: Double

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            ZStack(alignment: .bottom) {
                Capsule().fill(Color.white.opacity(0.09))
                WaveLiquid(level: level, phase: phase)
                    .fill(LinearGradient(colors: [Color(hex: 0x6AFCDD), Color(hex: 0x38BDF8), Color(hex: 0x2563EB)],
                                         startPoint: .top,
                                         endPoint: .bottom))
                    .opacity(0.9)
                Capsule()
                    .fill(LinearGradient(colors: [Color.white.opacity(0.5), Color.white.opacity(0)],
                                         startPoint: .top,
                                         endPoint: .bottom))
                    .frame(width: w * 0.26, height: h * 0.68)
                    .offset(x: -w * 0.16)
                    .blur(radius: 3)
                    .opacity(0.5)

                VStack {
                    ForEach(0..<5, id: \.self) { i in
                        HStack {
                            Spacer()
                            Rectangle()
                                .fill(Color.white.opacity(0.35))
                                .frame(width: i % 2 == 0 ? 9 : 5, height: 1)
                        }
                        if i < 4 { Spacer() }
                    }
                }
                .padding(.vertical, 10)
                .padding(.trailing, 5)
            }
            .clipShape(Capsule())
            .overlay(Capsule().strokeBorder(Color.white.opacity(0.38), lineWidth: 0.8))
            .overlay(Capsule().strokeBorder(
                LinearGradient(colors: [Color.white.opacity(0.6), Color.clear],
                               startPoint: .topLeading,
                               endPoint: .bottomTrailing),
                lineWidth: 0.6))
        }
    }
}

struct VoiceAuroraPanel: View {
    var phase: VoicePanelPhase
    var level: CGFloat
    var durationText: String
    var title: String
    var subtitle: String
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let colors: [Color] = [
        Color(hex: 0x6AFCDD), Color(hex: 0x70B7FF), Color(hex: 0xB998FF),
        Color(hex: 0xFF91CE), Color(hex: 0xFFB169)
    ]

    private var isExpanded: Bool { phase != .idle }

    private var targetEnergy: CGFloat {
        switch phase {
        case .idle: return 0.14
        case .listening: return max(0.28, min(1.15, level * 1.25 + 0.18))
        case .transcribing: return 0.55
        }
    }

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: 0x131A2B), Color(hex: 0x090C14)],
                           startPoint: .top,
                           endPoint: .bottom)

            aurora

            VStack(alignment: .leading, spacing: isExpanded ? 12 : 8) {
                HStack(spacing: 8) {
                    Circle()
                        .fill(phase == .listening ? Color(hex: 0xFF5A5F)
                              : phase == .transcribing ? Color(hex: 0x6AFCDD)
                              : Color.white.opacity(0.4))
                        .frame(width: 7, height: 7)
                    Text(title)
                        .font(Theme.font(15, .semibold))
                        .foregroundColor(.white)
                    Spacer(minLength: 4)
                    if phase == .transcribing {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                            .scaleEffect(0.75)
                    } else if !durationText.isEmpty {
                        Text(durationText)
                            .font(Theme.num(15))
                            .foregroundColor(Color.white.opacity(0.9))
                    }
                }

                if isExpanded {
                    HStack(alignment: .bottom, spacing: 12) {
                        VStack(alignment: .leading, spacing: 10) {
                            VoiceBars(active: phase == .listening, level: level)
                                .frame(height: 34)
                            Text(subtitle)
                                .font(Theme.font(12))
                                .foregroundColor(Color.white.opacity(0.64))
                                .lineLimit(2)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 0)
                        TidalLevelBar(level: targetEnergy, width: 32, height: 76)
                    }
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
                } else {
                    Text(subtitle)
                        .font(Theme.font(12))
                        .foregroundColor(Color.white.opacity(0.56))
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                }
            }
            .padding(16)
        }
        .frame(maxWidth: .infinity)
        .frame(height: isExpanded ? 156 : 86)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous)
            .strokeBorder(Color.white.opacity(0.12), lineWidth: 0.8))
        .shadow(color: Color.black.opacity(0.28), radius: 16, x: 0, y: 10)
        .animation(reduceMotion ? nil : .spring(response: 0.42, dampingFraction: 0.82), value: phase)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title)，\(subtitle)")
    }

    @ViewBuilder
    private var aurora: some View {
        if reduceMotion {
            auroraLayer(time: 0.8)
        } else {
            TimelineView(.animation(minimumInterval: 1.0 / 24.0)) { context in
                auroraLayer(time: context.date.timeIntervalSinceReferenceDate)
            }
        }
    }

    private func auroraLayer(time: TimeInterval) -> some View {
        GeometryReader { geo in
            let t = time
            let amp = targetEnergy
            let w = geo.size.width
            let h = geo.size.height
            ZStack {
                ForEach(0..<5, id: \.self) { i in
                    let x = w / 2 + CGFloat(sin(t * 1.7 + Double(i) * 1.1)) * w * 0.19 * amp
                    let y = h - (h * 0.1 + amp * (h * 0.34 + CGFloat(22 * cos(Double(i) * 2.5 - t * 3.3))))
                    Circle()
                        .fill(colors[i])
                        .frame(width: 150, height: 110)
                        .blur(radius: 26)
                        .rotationEffect(.degrees(sin(Double(i) + t) * 18 * Double(amp)))
                        .position(x: x, y: y)
                        .opacity(0.42 + 0.45 * Double(min(1, amp)))
                }
            }
            .drawingGroup()
        }
        .allowsHitTesting(false)
    }
}

private struct VoiceBars: View {
    var active: Bool
    var level: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Group {
            if reduceMotion || !active {
                bars(time: 0, energy: active ? max(0.2, level) : 0.12)
            } else {
                TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { context in
                    bars(time: context.date.timeIntervalSinceReferenceDate,
                         energy: max(0.18, min(1.1, level * 1.3 + 0.12)))
                }
            }
        }
        .accessibilityHidden(true)
    }

    private func bars(time: TimeInterval, energy: CGFloat) -> some View {
        HStack(alignment: .center, spacing: 3) {
            ForEach(0..<21, id: \.self) { i in
                let h = 4 + energy * (22
                    + CGFloat(14 * cos(Double(i) * 2.1 + time * 8))
                    + CGFloat(7 * cos(Double(i) - time * 12)))
                Capsule()
                    .fill(LinearGradient(colors: [Color(hex: 0x6AFCDD), Color(hex: 0x70B7FF)],
                                         startPoint: .top,
                                         endPoint: .bottom))
                    .frame(width: 3, height: min(34, max(4, h)))
            }
        }
    }
}
