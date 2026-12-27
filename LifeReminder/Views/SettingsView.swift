import SwiftUI
import UIKit
import UserNotifications

// MARK: - 设置页配色（黑白 + 冷蓝，浅色 / 深色自适应）

private enum SP {
    static let cyan = Color(hex: 0x38BDF8)
    static let blue = Color(hex: 0x2563EB)
    static let deepBlue = Color(hex: 0x1D4ED8)
    static let accent = Color.dynamic(light: 0x2563EB, dark: 0x60A5FA)
    static let ok = Color.dynamic(light: 0x15803D, dark: 0x4ADE80)
    static let warn = Color.dynamic(light: 0xB45309, dark: 0xFBBF24)
    static let danger = Color.dynamic(light: 0xDC2626, dark: 0xFF6B6B)
    static let heroGradient = LinearGradient(colors: [cyan, blue],
                                             startPoint: .topLeading,
                                             endPoint: .bottomTrailing)
    static let actionGradient = LinearGradient(colors: [blue, deepBlue],
                                               startPoint: .topLeading,
                                               endPoint: .bottomTrailing)
}

struct SettingsView: View {
    @EnvironmentObject private var settings: SettingsStore
    @EnvironmentObject private var store: AppStore
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var status: UNAuthorizationStatus = .notDetermined
    @State private var revealDeepSeek = false
    @State private var revealDashScope = false

    @State private var deepseekTesting = false
    @State private var deepseekResult: String?
    @State private var deepseekOK = false

    @State private var asrTesting = false
    @State private var asrResult: String?
    @State private var asrOK = false

    @State private var confirm: ConfirmAction?

    let toast: (String, Bool) -> Void

    init(toast: @escaping (String, Bool) -> Void) {
        self.toast = toast
    }

    private enum ConfirmAction: String, Identifiable, Equatable {
        case clearDone
        case resetAll

        var id: String { rawValue }
    }

    private enum ProbeState: Equatable {
        case idle
        case testing
        case success
        case failure

        var tint: Color {
            switch self {
            case .success: return SP.ok
            case .failure: return SP.danger
            default: return SP.accent
            }
        }

        var icon: String {
            switch self {
            case .success: return "checkmark.seal.fill"
            case .failure: return "exclamationmark.triangle.fill"
            case .testing, .idle: return "bolt.fill"
            }
        }

        var title: String {
            switch self {
            case .testing: return "正在连接…"
            case .success: return "连接正常"
            case .failure: return "连接失败"
            case .idle: return "测试连接"
            }
        }
    }

    private let leadOptions = [0, 5, 10, 15, 30, 60]

    private let leadColumns = [
        GridItem(.flexible(), spacing: 8),
        GridItem(.flexible(), spacing: 8),
        GridItem(.flexible(), spacing: 8)
    ]

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                header
                statusConsole
                aiSection
                asrSection
                generalSection
                dataSection
                footer
            }
            .background(ScrollTracker())
            .padding(.horizontal, 20)
            .padding(.top, 54)
            .padding(.bottom, 120)
        }
        .coordinateSpace(name: ScrollChrome.spaceName)
        .onAppear(perform: refreshStatus)
        .onChange(of: scenePhase) { phase in
            if phase == .active { refreshStatus() }
        }
    }

    // MARK: - 分区

    private var aiSection: some View {
        VStack(alignment: .leading, spacing: 18) {
            sectionLabel("AI 分析", trailingText: "DeepSeek")
            aiCard
            caption("DeepSeek V4.1 Flash（模型名 deepseek-flash），把一句想法拆成可执行的提醒。")
        }
    }

    private var asrSection: some View {
        VStack(alignment: .leading, spacing: 18) {
            sectionLabel("语音识别", trailingText: "阿里云百炼")
            asrCard
            caption("录音会先上传到百炼临时存储，再用 qwen-audio-3.1-asr-flash-filetrans 异步转写，最长支持长音频。")
        }
    }

    private var generalSection: some View {
        VStack(alignment: .leading, spacing: 18) {
            sectionLabel("通用", trailingText: "偏好")
            generalCard
        }
    }

    private var dataSection: some View {
        VStack(alignment: .leading, spacing: 18) {
            sectionLabel("数据", trailingText: "仅本机")
            dataCard
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack(alignment: .top, spacing: 14) {
            VStack(alignment: .leading, spacing: 7) {
                HStack(spacing: 6) {
                    Circle()
                        .fill(SP.ok)
                        .frame(width: 6, height: 6)
                    Text("本机控制台")
                        .font(Theme.font(12, .semibold))
                        .foregroundColor(Theme.label2)
                        .tracking(0.8)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Capsule().fill(Theme.fill))

                Text("设置")
                    .font(Theme.font(34, .bold))
                    .foregroundColor(Theme.label)
                    .tracking(-0.5)

                Text("管理 AI 服务、提醒偏好与本机数据")
                    .font(Theme.font(15))
                    .foregroundColor(Theme.label2)
            }

            Spacer(minLength: 0)

            consoleSeal
                .padding(.top, 4)
        }
        .padding(.bottom, 2)
    }

    private var consoleSeal: some View {
        ZStack {
            Circle()
                .fill(SP.heroGradient)
            Circle()
                .strokeBorder(
                    LinearGradient(colors: [Color.white.opacity(0.85), Color.white.opacity(0.05)],
                                   startPoint: .top,
                                   endPoint: .bottom),
                    lineWidth: 1
                )
            Image(systemName: "slider.horizontal.3")
                .font(.system(size: 21, weight: .semibold))
                .foregroundColor(.white)
        }
        .frame(width: 56, height: 56)
        .shadow(color: SP.blue.opacity(0.32), radius: 14, x: 0, y: 8)
        .accessibilityHidden(true)
    }

    // MARK: - 服务状态总览

    private var statusConsole: some View {
        GroupCard(radius: 24) {
            HStack(spacing: 0) {
                statusCell(title: "AI 分析",
                           icon: "sparkles",
                           ready: settings.hasDeepSeek)
                Rectangle()
                    .fill(Theme.separator)
                    .frame(width: 0.5, height: 40)
                statusCell(title: "语音转写",
                           icon: "waveform",
                           ready: settings.hasDashScope)
            }
            .padding(.vertical, 14)
        }
    }

    private func statusCell(title: String, icon: String, ready: Bool) -> some View {
        HStack(spacing: 10) {
            SettingsGlyph(icon: icon, tint: ready ? SP.accent : Theme.gray, size: 32)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(Theme.font(14, .semibold))
                    .foregroundColor(Theme.label)
                HStack(spacing: 5) {
                    Circle()
                        .fill(ready ? SP.ok : SP.warn)
                        .frame(width: 6, height: 6)
                    Text(ready ? "已就绪" : "待配置")
                        .font(Theme.font(12, .medium))
                        .foregroundColor(ready ? SP.ok : SP.warn)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title)\(ready ? "已就绪" : "待配置")")
    }

    // MARK: - 分组标题与说明

    private func sectionLabel(_ title: String, trailingText: String? = nil) -> some View {
        HStack(spacing: 8) {
            RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                .fill(LinearGradient(colors: [SP.cyan, SP.blue],
                                     startPoint: .top,
                                     endPoint: .bottom))
                .frame(width: 3, height: 13)
            Text(title)
                .font(Theme.font(13, .semibold))
                .foregroundColor(Theme.label2)
                .tracking(0.4)
            Spacer(minLength: 8)
            if let trailingText = trailingText {
                Text(trailingText)
                    .font(Theme.font(11, .medium))
                    .foregroundColor(Theme.label3)
                    .tracking(0.4)
            }
        }
        .padding(.horizontal, 6)
        .padding(.bottom, -6)
    }

    private func caption(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 6) {
            Image(systemName: "info.circle")
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(Theme.label3)
                .padding(.top, 2)
            Text(text)
                .font(Theme.font(12))
                .foregroundColor(Theme.label2)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 6)
        .padding(.top, -4)
    }

    // MARK: - AI 分析

    private var deepseekProbe: ProbeState {
        if deepseekTesting { return .testing }
        guard deepseekResult != nil else { return .idle }
        return deepseekOK ? .success : .failure
    }

    private var aiCard: some View {
        GroupCard(radius: 26) {
            VStack(alignment: .leading, spacing: 13) {
                serviceHeader(icon: "sparkles",
                              title: "DeepSeek 分析",
                              subtitle: "把一句话拆成可执行的提醒",
                              ready: settings.hasDeepSeek)

                fieldBlock("API Key") {
                    secretRow(placeholder: "粘贴 DeepSeek API Key",
                              text: $settings.deepseekKey,
                              reveal: $revealDeepSeek,
                              icon: "key.fill")
                }

                fieldBlock("模型") {
                    inputRow(placeholder: "deepseek-flash",
                             text: $settings.deepseekModel,
                             icon: "cpu")
                }

                testButton(state: deepseekProbe, action: testDeepSeek)

                if let result = deepseekResult, !deepseekTesting {
                    resultStrip(text: result, ok: deepseekOK)
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
            .padding(16)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.22), value: deepseekResult)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.22), value: deepseekTesting)
        }
    }

    // MARK: - 语音识别

    private var asrProbe: ProbeState {
        if asrTesting { return .testing }
        guard asrResult != nil else { return .idle }
        return asrOK ? .success : .failure
    }

    private var asrCard: some View {
        GroupCard(radius: 26) {
            VStack(alignment: .leading, spacing: 13) {
                serviceHeader(icon: "waveform",
                              title: "百炼语音转写",
                              subtitle: "录音转成文字，再交给 AI 整理",
                              ready: settings.hasDashScope)

                fieldBlock("API Key") {
                    secretRow(placeholder: "粘贴阿里云百炼 API Key",
                              text: $settings.dashscopeKey,
                              reveal: $revealDashScope,
                              icon: "key.fill")
                }

                fieldBlock("模型") {
                    inputRow(placeholder: "qwen-audio-3.1-asr-flash-filetrans",
                             text: $settings.asrModel,
                             icon: "waveform.badge.mic",
                             fontSize: 14)
                }

                fieldBlock("业务空间 ID（可选）") {
                    inputRow(placeholder: "留空即可",
                             text: $settings.workspaceId,
                             icon: "square.grid.2x2")
                }

                testButton(state: asrProbe, action: testASR)

                if let result = asrResult, !asrTesting {
                    resultStrip(text: result, ok: asrOK)
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
            .padding(16)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.22), value: asrResult)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.22), value: asrTesting)
        }
    }

    // MARK: - 服务卡片组件

    private func serviceHeader(icon: String, title: String, subtitle: String, ready: Bool) -> some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(SP.heroGradient)
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .strokeBorder(
                        LinearGradient(colors: [Color.white.opacity(0.7), Color.white.opacity(0.04)],
                                       startPoint: .top,
                                       endPoint: .bottom),
                        lineWidth: 0.8
                    )
                Image(systemName: icon)
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundColor(.white)
            }
            .frame(width: 40, height: 40)
            .shadow(color: SP.blue.opacity(0.28), radius: 8, x: 0, y: 5)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(Theme.font(17, .semibold))
                    .foregroundColor(Theme.label)
                Text(subtitle)
                    .font(Theme.font(12))
                    .foregroundColor(Theme.label2)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }

            Spacer(minLength: 6)

            serviceChip(ready: ready)
        }
    }

    private func serviceChip(ready: Bool) -> some View {
        HStack(spacing: 5) {
            Circle()
                .fill(ready ? SP.ok : SP.warn)
                .frame(width: 6, height: 6)
            Text(ready ? "已就绪" : "待配置")
                .font(Theme.font(12, .semibold))
                .foregroundColor(ready ? SP.ok : SP.warn)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(Capsule().fill((ready ? SP.ok : SP.warn).opacity(0.12)))
    }

    private func fieldBlock<Content: View>(_ label: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(Theme.font(11, .semibold))
                .foregroundColor(Theme.label3)
                .tracking(0.6)
                .padding(.leading, 2)

            content()
                .padding(.horizontal, 12)
                .frame(minHeight: 48)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Theme.fill)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(Theme.separator, lineWidth: 0.5)
                )
        }
    }

    private func fieldIcon(_ icon: String) -> some View {
        Image(systemName: icon)
            .font(.system(size: 12, weight: .semibold))
            .foregroundColor(Theme.label3)
            .frame(width: 16)
    }

    private func secretRow(placeholder: String,
                           text: Binding<String>,
                           reveal: Binding<Bool>,
                           icon: String) -> some View {
        HStack(spacing: 8) {
            fieldIcon(icon)
            Group {
                if reveal.wrappedValue {
                    TextField(placeholder, text: text)
                } else {
                    SecureField(placeholder, text: text)
                }
            }
            .font(Theme.font(15))
            .foregroundColor(Theme.label)
            .accentColor(SP.accent)
            .textInputAutocapitalization(.never)
            .disableAutocorrection(true)

            Button(action: {
                Haptics.tap()
                reveal.wrappedValue.toggle()
            }) {
                Image(systemName: reveal.wrappedValue ? "eye.slash" : "eye")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(reveal.wrappedValue ? SP.accent : Theme.label3)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(reveal.wrappedValue ? "隐藏 Key" : "显示 Key")
        }
    }

    private func inputRow(placeholder: String,
                          text: Binding<String>,
                          icon: String,
                          fontSize: CGFloat = 15) -> some View {
        HStack(spacing: 8) {
            fieldIcon(icon)
            TextField(placeholder, text: text)
                .font(Theme.font(fontSize))
                .foregroundColor(Theme.label)
                .accentColor(SP.accent)
                .textInputAutocapitalization(.never)
                .disableAutocorrection(true)
                .minimumScaleFactor(0.75)
        }
    }

    private func testButton(state: ProbeState, action: @escaping () -> Void) -> some View {
        Button(action: {
            guard state != .testing else { return }
            Haptics.tap()
            action()
        }) {
            HStack(spacing: 8) {
                if state == .testing {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: state.tint))
                        .scaleEffect(0.8)
                } else {
                    Image(systemName: state.icon)
                        .font(.system(size: 14, weight: .semibold))
                }
                Text(state.title)
                    .font(Theme.font(15, .semibold))
                Spacer(minLength: 0)
                if state != .testing {
                    Image(systemName: "arrow.right")
                        .font(.system(size: 12, weight: .bold))
                        .opacity(0.6)
                }
            }
            .foregroundColor(state.tint)
            .padding(.horizontal, 14)
            .frame(height: 46)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(state.tint.opacity(0.10))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(state.tint.opacity(0.24), lineWidth: 0.8)
            )
        }
        .buttonStyle(PressableStyle())
        .disabled(state == .testing)
        .accessibilityLabel(state.title)
    }

    private func resultStrip(text: String, ok: Bool) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: ok ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(ok ? SP.ok : SP.danger)
                .padding(.top, 1)
            Text(text)
                .font(Theme.font(12))
                .foregroundColor(ok ? SP.ok : SP.danger)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill((ok ? SP.ok : SP.danger).opacity(0.08))
        )
    }

    // MARK: - 通用

    private var generalCard: some View {
        GroupCard(radius: 26) {
            preferenceRow(icon: "moon.stars.fill",
                          tint: Theme.indigo,
                          title: "深色模式",
                          subtitle: settings.isDark ? "夜间外观已开启" : "当前为浅色外观") {
                EclipseSwitch(isOn: Binding(get: { settings.isDark }, set: { value in
                    Haptics.tap()
                    settings.isDark = value
                }))
            }

            CellDivider(inset: 60)

            preferenceRow(icon: "hand.tap.fill",
                          tint: Theme.pink,
                          title: "触感反馈",
                          subtitle: settings.hapticEnabled ? "操作时给一点轻微震动" : "已关闭震动反馈") {
                FluidGlassSwitch(isOn: $settings.hapticEnabled, label: "触感反馈")
            }

            CellDivider(inset: 60)

            preferenceRow(icon: "bell.fill",
                          tint: SP.danger,
                          title: "到点提醒",
                          subtitle: notifySubtitle) {
                FluidGlassSwitch(isOn: $settings.notifyEnabled, label: "到点提醒")
            }

            CellDivider(inset: 60)

            leadBlock

            if status == .denied {
                CellDivider(inset: 16)

                permissionRow
            }
        }
    }

    private var notifySubtitle: String {
        if !settings.notifyEnabled { return "已关闭，不会发送通知" }
        if status == .denied { return "系统通知权限未开启" }
        return "到期时发送本地通知"
    }

    private func preferenceRow<Content: View>(icon: String,
                                              tint: Color,
                                              title: String,
                                              subtitle: String,
                                              @ViewBuilder trailing: () -> Content) -> some View {
        HStack(spacing: 12) {
            SettingsGlyph(icon: icon, tint: tint, size: 32)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(Theme.font(16, .medium))
                    .foregroundColor(Theme.label)
                Text(subtitle)
                    .font(Theme.font(12))
                    .foregroundColor(Theme.label2)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }

            Spacer(minLength: 8)

            trailing()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(minHeight: 64)
    }

    private var leadBlock: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                SettingsGlyph(icon: "clock.fill", tint: SP.accent, size: 32)

                VStack(alignment: .leading, spacing: 2) {
                    Text("默认提前量")
                        .font(Theme.font(16, .medium))
                        .foregroundColor(Theme.label)
                    Text("新建提醒时默认提前多久通知")
                        .font(Theme.font(12))
                        .foregroundColor(Theme.label2)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                }

                Spacer(minLength: 8)

                Text(leadLabel(settings.defaultLeadMinutes))
                    .font(Theme.font(13, .semibold))
                    .foregroundColor(SP.accent)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(SP.accent.opacity(0.11)))
            }

            LazyVGrid(columns: leadColumns, spacing: 8) {
                ForEach(leadOptions, id: \.self) { minutes in
                    leadChip(minutes)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }

    private func leadChip(_ minutes: Int) -> some View {
        let selected = settings.defaultLeadMinutes == minutes
        return Button(action: {
            guard !selected else { return }
            Haptics.tap()
            withAnimation(switchAnimation) {
                settings.defaultLeadMinutes = minutes
            }
        }) {
            Text(leadLabel(minutes))
                .font(Theme.font(13, selected ? .semibold : .medium))
                .foregroundColor(selected ? .white : Theme.label2)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity)
                .frame(height: 44)
                .background(
                    Capsule().fill(
                        selected
                            ? SP.actionGradient
                            : LinearGradient(colors: [Theme.fill, Theme.fill],
                                             startPoint: .top,
                                             endPoint: .bottom)
                    )
                )
                .overlay(
                    Capsule().strokeBorder(selected ? Color.white.opacity(0.22) : Theme.separator,
                                           lineWidth: 0.5)
                )
                .shadow(color: selected ? SP.blue.opacity(0.28) : Color.clear, radius: 8, x: 0, y: 4)
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel(minutes <= 0 ? "准时提醒" : "提前 \(minutes) 分钟")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var switchAnimation: Animation? {
        reduceMotion ? nil : .spring(response: 0.32, dampingFraction: 0.85)
    }

    private var permissionRow: some View {
        Button(action: openSystemSettings) {
            HStack(spacing: 12) {
                SettingsGlyph(icon: "exclamationmark.triangle.fill", tint: SP.warn, size: 32)

                VStack(alignment: .leading, spacing: 2) {
                    Text("通知权限未开启")
                        .font(Theme.font(15, .semibold))
                        .foregroundColor(Theme.label)
                    Text("到点提醒无法送达，去系统设置里打开")
                        .font(Theme.font(12))
                        .foregroundColor(Theme.label2)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }

                Spacer(minLength: 8)

                Text("去设置")
                    .font(Theme.font(13, .semibold))
                    .foregroundColor(SP.warn)
                    .padding(.horizontal, 11)
                    .frame(height: 32)
                    .background(Capsule().fill(SP.warn.opacity(0.13)))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(minHeight: 64)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel("通知权限未开启，去系统设置")
    }

    // MARK: - 数据

    private var dataCard: some View {
        GroupCard(radius: 26) {
            statsRow

            CellDivider(inset: 16)

            if let action = confirm {
                confirmPanel(action)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            } else {
                VStack(spacing: 0) {
                    dataActionRow(icon: "trash.fill",
                                  tint: Theme.gray,
                                  title: "清空已完成",
                                  subtitle: completedSubtitle,
                                  isDestructive: false) {
                        Haptics.tap()
                        withAnimation(switchAnimation) {
                            confirm = .clearDone
                        }
                    }

                    CellDivider(inset: 16)

                    dataActionRow(icon: "exclamationmark.triangle.fill",
                                  tint: SP.danger,
                                  title: "清空全部数据",
                                  subtitle: "提醒、想法和纪念日都会删除",
                                  isDestructive: true) {
                        Haptics.warning()
                        withAnimation(switchAnimation) {
                            confirm = .resetAll
                        }
                    }
                }
                .transition(.opacity)
            }
        }
    }

    private var completedSubtitle: String {
        let count = store.completedTasks.count
        if count == 0 { return "目前没有已完成的提醒" }
        return "共 \(count) 件已完成提醒"
    }

    private var statsRow: some View {
        HStack(spacing: 0) {
            statCell(value: store.activeTasks.count, label: "待办")
            statDivider
            statCell(value: store.completedTasks.count, label: "已完成")
            statDivider
            statCell(value: store.anniversaries.count, label: "纪念日")
            statDivider
            statCell(value: store.ideas.count, label: "想法")
        }
        .padding(.vertical, 16)
    }

    private var statDivider: some View {
        Rectangle()
            .fill(Theme.separator)
            .frame(width: 0.5, height: 26)
    }

    private func statCell(value: Int, label: String) -> some View {
        VStack(spacing: 3) {
            Text("\(value)")
                .font(Theme.num(24))
                .foregroundColor(Theme.label)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(label)
                .font(Theme.font(11, .medium))
                .foregroundColor(Theme.label2)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(label) \(value) 件")
    }

    private func dataActionRow(icon: String,
                               tint: Color,
                               title: String,
                               subtitle: String,
                               isDestructive: Bool,
                               action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                SettingsGlyph(icon: icon, tint: tint, size: 32)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(Theme.font(16, .medium))
                        .foregroundColor(isDestructive ? SP.danger : Theme.label)
                    Text(subtitle)
                        .font(Theme.font(12))
                        .foregroundColor(Theme.label2)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                }

                Spacer(minLength: 8)

                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(Theme.label3)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(minHeight: 64)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
    }

    private func confirmPanel(_ action: ConfirmAction) -> some View {
        let isReset = action == .resetAll
        let tint = isReset ? SP.danger : SP.warn
        let title = isReset ? "清空全部数据？" : "清空已完成提醒？"
        let detail: String = {
            if isReset {
                return "所有提醒、想法和纪念日都会被删除，无法恢复。"
            }
            let count = store.completedTasks.count
            if count == 0 { return "目前没有已完成的提醒，清空不会有变化。" }
            return "\(count) 件已完成提醒会被删除，无法恢复。"
        }()
        let confirmTitle = isReset ? "全部清空" : "确认清空"

        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 12) {
                SettingsGlyph(icon: "exclamationmark.triangle.fill", tint: tint, size: 32)

                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(Theme.font(16, .semibold))
                        .foregroundColor(Theme.label)
                    Text(detail)
                        .font(Theme.font(12))
                        .foregroundColor(Theme.label2)
                        .lineSpacing(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            HStack(spacing: 10) {
                Button(action: {
                    Haptics.tap()
                    withAnimation(switchAnimation) {
                        confirm = nil
                    }
                }) {
                    Text("取消")
                        .font(Theme.font(15, .semibold))
                        .foregroundColor(Theme.label2)
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .background(Capsule().fill(Theme.fill))
                }
                .buttonStyle(PressableStyle())

                Button(action: {
                    Haptics.warning()
                    if isReset {
                        store.resetEverything()
                        toast("已清空全部数据", true)
                    } else {
                        store.clearCompleted()
                        toast("已清空已完成", true)
                    }
                    withAnimation(switchAnimation) {
                        confirm = nil
                    }
                }) {
                    Text(confirmTitle)
                        .font(Theme.font(15, .semibold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .background(Capsule().fill(tint))
                }
                .buttonStyle(PressableStyle())
            }
        }
        .padding(16)
        .accessibilityElement(children: .contain)
    }

    // MARK: - Footer

    private var footer: some View {
        VStack(spacing: 7) {
            HStack(spacing: 6) {
                Image(systemName: "lock.shield.fill")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(Theme.label3)
                Text("数据与 Key 只保存在本机")
                    .font(Theme.font(12, .medium))
                    .foregroundColor(Theme.label2)
            }
            Text("生活提醒 \(version) · 本机控制台")
                .font(Theme.font(11))
                .foregroundColor(Theme.label3)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 6)
    }

    // MARK: - Helpers

    private func leadLabel(_ minutes: Int) -> String {
        minutes <= 0 ? "准时" : "\(minutes) 分钟"
    }

    private var version: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }

    private func refreshStatus() {
        NotificationManager.shared.status { value in
            status = value
        }
    }

    private func openSystemSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }

    private func testDeepSeek() {
        guard !deepseekTesting else { return }
        guard settings.hasDeepSeek else {
            deepseekOK = false
            deepseekResult = "请先填写 DeepSeek API Key"
            return
        }
        deepseekTesting = true
        deepseekResult = nil
        let key = settings.trimmedDeepSeekKey
        let model = settings.resolvedModel

        Task {
            do {
                let reply = try await DeepSeekService.test(apiKey: key, model: model)
                await MainActor.run {
                    deepseekTesting = false
                    deepseekOK = true
                    deepseekResult = "正常：\(reply)"
                    Haptics.success()
                }
            } catch {
                await MainActor.run {
                    deepseekTesting = false
                    deepseekOK = false
                    deepseekResult = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
                    Haptics.warning()
                }
            }
        }
    }

    private func testASR() {
        guard !asrTesting else { return }
        guard settings.hasDashScope else {
            asrOK = false
            asrResult = "请先填写阿里云百炼 API Key"
            return
        }
        asrTesting = true
        asrResult = nil
        let key = settings.trimmedDashScopeKey
        let model = settings.resolvedASRModel

        Task {
            do {
                let reply = try await DashScopeASRService.test(apiKey: key, model: model)
                await MainActor.run {
                    asrTesting = false
                    asrOK = true
                    asrResult = reply
                    Haptics.success()
                }
            } catch {
                await MainActor.run {
                    asrTesting = false
                    asrOK = false
                    asrResult = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
                    Haptics.warning()
                }
            }
        }
    }
}

// MARK: - 柔和图标底托（设置页专用）

private struct SettingsGlyph: View {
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

// MARK: - 液态玻璃流体开关（定稿 Dinggao 组件 09 的 SwiftUI 重写）

private struct FluidGlassSwitch: View {
    @Binding var isOn: Bool
    let label: String
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var stretch: CGFloat = 1

    var body: some View {
        Button(action: toggle) {
            ZStack {
                Capsule()
                    .fill(Theme.fill2)
                Capsule()
                    .fill(SP.actionGradient)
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
        .accessibilityLabel(label)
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

// MARK: - 日蚀昼夜开关（参考拾光 · 日蚀昼夜开关的 SwiftUI 简化实现）

private struct EclipseSwitch: View {
    @Binding var isOn: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let nightTrack = Color(hex: 0x172033)

    private var dayTrack: Color {
        Color.dynamic(light: 0xE8EEF8, dark: 0x232B3D)
    }

    var body: some View {
        Button(action: toggle) {
            ZStack {
                Capsule()
                    .fill(dayTrack)
                Capsule()
                    .fill(nightTrack)
                    .opacity(isOn ? 1 : 0)

                // 夜间星点
                ZStack {
                    Circle().fill(Color.white.opacity(0.80)).frame(width: 2.2, height: 2.2).offset(x: -17, y: -7)
                    Circle().fill(Color.white.opacity(0.55)).frame(width: 1.6, height: 1.6).offset(x: -9, y: 8)
                    Circle().fill(Color.white.opacity(0.70)).frame(width: 1.8, height: 1.8).offset(x: -2, y: -3)
                }
                .opacity(isOn ? 1 : 0)

                // 未选中一侧的淡图标
                HStack {
                    Image(systemName: "sun.max.fill")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(Color(hex: 0xF5B23C).opacity(isOn ? 0.45 : 0))
                    Spacer()
                    Image(systemName: "moon.fill")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(Theme.label3.opacity(isOn ? 0 : 0.75))
                }
                .padding(.horizontal, 7)

                // 玻璃滑块
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(colors: [Color.white.opacity(0.96), Color.white.opacity(0.76)],
                                           startPoint: .topLeading,
                                           endPoint: .bottomTrailing)
                        )
                    Circle()
                        .strokeBorder(Color.white.opacity(0.85), lineWidth: 0.5)
                    Image(systemName: isOn ? "moon.stars.fill" : "sun.max.fill")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(isOn ? SP.blue : Theme.orange)
                }
                .frame(width: 28, height: 28)
                .shadow(color: Color.black.opacity(0.18), radius: 4, x: 0, y: 2)
                .offset(x: isOn ? 16 : -16)
            }
            .frame(width: 64, height: 34)
            .padding(5)
            .contentShape(Rectangle())
            .animation(reduceMotion ? nil : .spring(response: 0.48, dampingFraction: 0.82), value: isOn)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("深色模式")
        .accessibilityValue(isOn ? "已开启" : "已关闭")
    }

    private func toggle() {
        isOn.toggle()
    }
}
