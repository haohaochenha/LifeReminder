import Combine
import Foundation
import SwiftUI
import UIKit

// MARK: - 今天页配色（与设置页本机控制台一致的深色 + 冷蓝）

private enum TP {
    static let cyan = Color(hex: 0x38BDF8)
    static let blue = Color(hex: 0x2563EB)
    static let deepBlue = Color(hex: 0x1D4ED8)
    static let accent = Color(hex: 0x60A5FA)
    static let ok = Color(hex: 0x4ADE80)
    static let warn = Color(hex: 0xFBBF24)
    static let danger = Color(hex: 0xFF6B6B)
}

struct TodayView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var weather = WeatherStore()

    let openCapture: () -> Void
    let openTasks: (Int) -> Void
    let addTask: () -> Void
    let editTask: (TaskItem) -> Void
    let addAnniversary: () -> Void
    let editAnniversary: (Anniversary) -> Void
    let toast: (String, Bool) -> Void

    private let accents: [Color] = [TP.cyan, TP.blue, Color(hex: 0x818CF8), TP.ok, TP.warn, TP.danger]

    init(openCapture: @escaping () -> Void,
         openTasks: @escaping (Int) -> Void,
         addTask: @escaping () -> Void,
         editTask: @escaping (TaskItem) -> Void,
         addAnniversary: @escaping () -> Void,
         editAnniversary: @escaping (Anniversary) -> Void,
         toast: @escaping (String, Bool) -> Void) {
        self.openCapture = openCapture
        self.openTasks = openTasks
        self.addTask = addTask
        self.editTask = editTask
        self.addAnniversary = addAnniversary
        self.editAnniversary = editAnniversary
        self.toast = toast
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                header
                completeSection
                weatherSection
                timeSection
                overviewSection
                summaryReveal
                anniversarySection
                quickCapture
                todaySection
            }
            .background(ScrollTracker())
            .padding(.horizontal, 20)
            .padding(.top, 54)
            .padding(.bottom, 120)
        }
        .coordinateSpace(name: ScrollChrome.spaceName)
        .onAppear { weather.refreshIfNeeded() }
        .onChange(of: scenePhase) { phase in
            if phase == .active { weather.refreshIfNeeded() }
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack(alignment: .top, spacing: 14) {
            VStack(alignment: .leading, spacing: 7) {
                HStack(spacing: 6) {
                    Circle()
                        .fill(TP.ok)
                        .frame(width: 6, height: 6)
                    Text("今日控制台")
                        .font(Theme.font(12, .semibold))
                        .foregroundColor(Theme.label2)
                        .tracking(0.8)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Capsule().fill(Theme.fill))

                Text(Fmt.greeting(Date()))
                    .font(Theme.font(34, .bold))
                    .foregroundColor(Theme.label)
                    .tracking(-0.5)

                Text(subtitle)
                    .font(Theme.font(15))
                    .foregroundColor(Theme.label2)
            }

            Spacer(minLength: 0)

            consoleSeal
                .padding(.top, 4)
        }
        .padding(.bottom, 2)
    }

    private var subtitle: String {
        let count = store.todayTasks.count
        let base = Fmt.dateLine(Date())
        if count == 0 { return "\(base) · 今天都清空了，好好休息" }
        return "\(base) · 今天还有 \(count) 件事，慢慢来"
    }

    private var consoleSeal: some View {
        ZStack {
            Circle()
                .fill(LinearGradient(colors: [TP.cyan, TP.blue],
                                     startPoint: .topLeading,
                                     endPoint: .bottomTrailing))
            Circle()
                .strokeBorder(
                    LinearGradient(colors: [Color.white.opacity(0.85), Color.white.opacity(0.05)],
                                   startPoint: .top,
                                   endPoint: .bottom),
                    lineWidth: 1
                )
            Image(systemName: "calendar")
                .font(.system(size: 21, weight: .semibold))
                .foregroundColor(.white)
        }
        .frame(width: 56, height: 56)
        .shadow(color: TP.blue.opacity(0.32), radius: 14, x: 0, y: 8)
        .accessibilityHidden(true)
    }

    // MARK: - 分区标题

    private func sectionLabel(_ title: String,
                              trailingText: String? = nil,
                              actionTitle: String? = nil,
                              action: (() -> Void)? = nil) -> some View {
        HStack(spacing: 8) {
            RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                .fill(LinearGradient(colors: [TP.cyan, TP.blue],
                                     startPoint: .top,
                                     endPoint: .bottom))
                .frame(width: 3, height: 13)
            Text(title)
                .font(Theme.font(13, .semibold))
                .foregroundColor(Theme.label2)
                .tracking(0.4)
            Spacer(minLength: 8)
            if let actionTitle = actionTitle, let action = action {
                Button(action: {
                    Haptics.tap()
                    action()
                }) {
                    HStack(spacing: 3) {
                        Image(systemName: "plus")
                            .font(.system(size: 9, weight: .bold))
                        Text(actionTitle)
                            .font(Theme.font(11, .semibold))
                    }
                    .foregroundColor(TP.accent)
                    .padding(.horizontal, 9)
                    .frame(height: 24)
                    .background(Capsule().fill(TP.accent.opacity(0.11)))
                    .overlay(Capsule().strokeBorder(TP.accent.opacity(0.22), lineWidth: 0.5))
                }
                .buttonStyle(PressableStyle())
                .accessibilityLabel("添加\(title)")
            } else if let trailingText = trailingText {
                Text(trailingText)
                    .font(Theme.font(11, .medium))
                    .foregroundColor(Theme.label3)
                    .tracking(0.4)
            }
        }
        .padding(.horizontal, 4)
    }

    // MARK: - 今日完成（大号能量环）

    private var todayProgress: Double {
        guard store.todayTotal > 0 else { return 0 }
        return Double(store.todayDone) / Double(store.todayTotal)
    }

    private var remainingToday: Int {
        max(0, store.todayTotal - store.todayDone)
    }

    private var allTodayDone: Bool {
        store.todayTotal > 0 && remainingToday == 0
    }

    private var completeCaption: String {
        if store.todayTotal == 0 { return "还没有安排" }
        if allTodayDone { return "全部完成" }
        return "今日已完成"
    }

    private var completeHint: String {
        if store.todayTotal == 0 { return "今天还没有任务，先去安排一件小事" }
        if allTodayDone { return "今天的安排都完成了，好好休息" }
        return "还差 \(remainingToday) 件，按自己的节奏来"
    }

    private var completeSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionLabel("今日完成",
                         trailingText: store.todayTotal == 0 ? "还没有任务" : "\(store.todayDone)/\(store.todayTotal) 件")

            ZStack {
                LinearGradient(colors: [Color(hex: 0x05070D), Color(hex: 0x0A1424), Color(hex: 0x0C1A33)],
                               startPoint: .topLeading,
                               endPoint: .bottomTrailing)

                Circle()
                    .fill(TP.cyan.opacity(0.22))
                    .frame(width: 200, height: 200)
                    .blur(radius: 46)
                    .offset(x: -96, y: -66)
                Circle()
                    .fill(TP.blue.opacity(0.26))
                    .frame(width: 190, height: 190)
                    .blur(radius: 48)
                    .offset(x: 110, y: 76)

                HStack(spacing: 14) {
                    EnergyRingView(progress: todayProgress,
                                   size: 156,
                                   caption: completeCaption)

                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 6) {
                            Circle()
                                .fill(allTodayDone ? TP.ok : TP.accent)
                                .frame(width: 6, height: 6)
                            Text(allTodayDone ? "全部完成" : (store.todayTotal == 0 ? "待安排" : "进行中"))
                                .font(Theme.font(12, .semibold))
                                .foregroundColor(Theme.label2)
                                .tracking(0.6)
                        }
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(Color.white.opacity(0.08)))

                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            Text("\(store.todayDone)")
                                .font(Theme.num(38))
                                .foregroundColor(.white)
                            Text("/ \(store.todayTotal) 件")
                                .font(Theme.font(15, .medium))
                                .foregroundColor(Color.white.opacity(0.62))
                        }
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)

                        Text(completeHint)
                            .font(Theme.font(13))
                            .foregroundColor(Color.white.opacity(0.66))
                            .fixedSize(horizontal: false, vertical: true)

                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Color.white.opacity(0.12))
                                Capsule()
                                    .fill(LinearGradient(colors: [TP.cyan, TP.blue],
                                                         startPoint: .leading,
                                                         endPoint: .trailing))
                                    .frame(width: max(4, geo.size.width * CGFloat(min(1, max(0, todayProgress)))))
                            }
                        }
                        .frame(height: 5)
                        .padding(.top, 2)

                        HStack(spacing: 5) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundColor(TP.ok)
                            Text("已完成 \(store.todayDone) 件")
                            Spacer(minLength: 4)
                            Text("未完成 \(remainingToday) 件")
                        }
                        .font(Theme.font(11, .medium))
                        .foregroundColor(Color.white.opacity(0.55))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 18)
            }
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous)
                .strokeBorder(LinearGradient(colors: [Color.white.opacity(0.20), Color.white.opacity(0.05)],
                                             startPoint: .top,
                                             endPoint: .bottom),
                              lineWidth: 0.8))
            .shadow(color: Color.black.opacity(0.5), radius: 20, x: 0, y: 12)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("今日完成 \(store.todayDone) / \(store.todayTotal)")
        }
    }

    // MARK: - 天气

    private var weatherSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionLabel("天气",
                         trailingText: weather.snapshot.map { "\($0.city) · 实时" } ?? "Open-Meteo 免费接口")
            WeatherConsoleCard(weather: weather)
        }
    }

    // MARK: - 时间

    private var timeSection: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 12) {
                sectionLabel("现在时间", trailingText: "可拖动玻璃棱条")
                FlutedGlassClock()
            }

            VStack(alignment: .leading, spacing: 12) {
                sectionLabel("下一件事", trailingText: store.nextTask == nil ? "无" : "倒计时")
                nextTaskCard
            }
        }
    }

    private var nextTaskCard: some View {
        // 只让这一张卡按秒刷新，页面其余部分不再每秒整体重绘
        TimelineView(.periodic(from: Date(), by: 1)) { _ in
            nextTaskContent
        }
    }

    @ViewBuilder
    private var nextTaskContent: some View {
        if let next = store.nextTask {
            let ratio = min(1, max(0, next.progress))
            VStack(spacing: 0) {
                HStack(alignment: .center, spacing: 16) {
                    TickCountdownRing(secondsLeft: next.secondsLeft, size: 126, tint: TP.cyan)

                    VStack(alignment: .leading, spacing: 7) {
                        HStack(spacing: 6) {
                            Circle()
                                .fill(next.priority.color)
                                .frame(width: 6, height: 6)
                            Text("下一件事")
                                .font(Theme.font(12, .semibold))
                                .foregroundColor(Theme.label2)
                                .tracking(0.6)
                            Spacer(minLength: 0)
                        }

                        Text(next.title)
                            .font(Theme.font(18, .bold))
                            .foregroundColor(Theme.label)
                            .lineLimit(2)
                            .fixedSize(horizontal: false, vertical: true)

                        HStack(spacing: 5) {
                            Image(systemName: "calendar")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(Theme.label3)
                            Text(Fmt.due(next.dueDate))
                                .font(Theme.font(13))
                                .foregroundColor(Theme.label2)
                            Text("·")
                                .font(Theme.font(13))
                                .foregroundColor(Theme.label3)
                            Text(next.priority.label)
                                .font(Theme.font(13, .medium))
                                .foregroundColor(next.priority.color)
                        }
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)

                        HStack(spacing: 5) {
                            Image(systemName: "bell.fill")
                                .font(.system(size: 11))
                                .foregroundColor(TP.accent)
                            Text(next.remindText)
                                .font(Theme.font(13))
                                .foregroundColor(Theme.label2)
                                .lineLimit(1)
                                .minimumScaleFactor(0.78)
                        }
                    }

                    Spacer(minLength: 0)
                }
                .padding(18)

                CellDivider(inset: 18)

                HStack(spacing: 10) {
                    Text("已过")
                        .font(Theme.font(12))
                        .foregroundColor(Theme.label3)
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Theme.fill)
                            Capsule()
                                .fill(LinearGradient(colors: [TP.cyan, TP.blue],
                                                     startPoint: .leading,
                                                     endPoint: .trailing))
                                .frame(width: max(6, geo.size.width * CGFloat(ratio)))
                        }
                    }
                    .frame(height: 5)
                    Text("\(Int((ratio * 100).rounded()))%")
                        .font(Theme.num(12))
                        .foregroundColor(Theme.label2)
                        .frame(minWidth: 34, alignment: .trailing)
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
            }
            .glassCard(radius: 26)
        } else {
            Button(action: {
                Haptics.tap()
                openCapture()
            }) {
                HStack(spacing: 14) {
                    GlassGlyph(icon: "checkmark.seal.fill", tint: TP.ok, size: 42)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("今天没有待办了")
                            .font(Theme.font(17, .bold))
                            .foregroundColor(Theme.label)
                        Text("有新想法就记一句，AI 帮你安排")
                            .font(Theme.font(13))
                            .foregroundColor(Theme.label2)
                    }
                    Spacer(minLength: 0)
                    Text("去记录")
                        .font(Theme.font(12, .semibold))
                        .foregroundColor(TP.accent)
                        .padding(.horizontal, 11)
                        .frame(height: 28)
                        .background(Capsule().fill(TP.accent.opacity(0.11)))
                }
                .padding(16)
                .glassCard(radius: 26)
            }
            .buttonStyle(PressableStyle())
        }
    }

    // MARK: - 四个统一磁贴

    private var overviewSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionLabel("概览", trailingText: "点按查看")

            VStack(spacing: 10) {
                HStack(spacing: 10) {
                    ConsoleStatTile(icon: "list.bullet",
                                    tint: TP.accent,
                                    value: "\(store.activeTasks.count)",
                                    label: "待办",
                                    progress: activeRatio) {
                        openTasks(0)
                    }
                    ConsoleStatTile(icon: "clock.fill",
                                    tint: TP.danger,
                                    value: "\(store.overdueCount)",
                                    label: "逾期",
                                    progress: overdueRatio) {
                        openTasks(0)
                    }
                }
                HStack(spacing: 10) {
                    ConsoleStatTile(icon: "checkmark.circle.fill",
                                    tint: TP.ok,
                                    value: "\(Int((todayProgress * 100).rounded()))%",
                                    label: "今日完成",
                                    progress: todayProgress) {
                        openTasks(2)
                    }
                    ConsoleStatTile(icon: "sparkles",
                                    tint: TP.warn,
                                    value: "\(store.ideas.count)",
                                    label: "想法",
                                    progress: convertedRatio) {
                        openCapture()
                    }
                }
            }
        }
    }

    private var activeRatio: Double {
        let total = store.tasks.count
        guard total > 0 else { return 0 }
        return Double(store.activeTasks.count) / Double(total)
    }

    private var overdueRatio: Double {
        let active = store.activeTasks.count
        guard active > 0 else { return 0 }
        return Double(store.overdueCount) / Double(active)
    }

    private var convertedRatio: Double {
        guard !store.ideas.isEmpty else { return 0 }
        let converted = store.ideas.filter { $0.converted > 0 }.count
        return Double(converted) / Double(store.ideas.count)
    }

    // MARK: - 长按显影 · 今日小结

    private var summaryReveal: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionLabel("今日小结", trailingText: "按住显影")
            HoldRevealCard(eyebrow: "本机手记",
                           title: "按住显影",
                           hint: "松手自动遮住 · 内容只保存在本机",
                           lockedText: "今日手记已遮挡") {
                VStack(alignment: .leading, spacing: 4) {
                    Text("完成 \(store.todayDone)/\(store.todayTotal) · 待办 \(store.activeTasks.count) · 逾期 \(store.overdueCount)")
                        .font(Theme.font(15, .bold))
                        .foregroundColor(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)
                    Text(store.ideas.isEmpty ? "还没有记下想法" : "最近想法：\(store.ideas[0].text)")
                        .font(Theme.font(12))
                        .foregroundColor(Color.white.opacity(0.76))
                        .lineLimit(2)
                }
            }
        }
    }

    // MARK: - 纪念日

    private var anniversarySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionLabel("纪念日",
                         trailingText: "\(store.anniversaries.count) 个",
                         actionTitle: "添加",
                         action: addAnniversary)
            anniversaryRail
        }
    }

    private var anniversaryRail: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(Array(store.anniversaries.enumerated()), id: \.element.id) { index, item in
                    AnniversaryCard(item: item,
                                    accent: accents[index % accents.count],
                                    onDelete: {
                                        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                                            store.deleteAnniversary(item)
                                        }
                                        toast("已删除纪念日", true)
                                    },
                                    onEdit: {
                                        Haptics.tap()
                                        editAnniversary(item)
                                    })
                }

                Button(action: {
                    Haptics.tap()
                    addAnniversary()
                }) {
                    VStack(spacing: 10) {
                        GlassGlyph(icon: "plus", tint: TP.accent, size: 44)
                        Text("添加纪念日")
                            .font(Theme.font(14, .medium))
                            .foregroundColor(Theme.label2)
                    }
                    .frame(width: 176, height: 184)
                    .background(RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .fill(Color.clear))
                    .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .strokeBorder(Theme.label3, style: StrokeStyle(lineWidth: 1.5, dash: [6, 6])))
                }
                .buttonStyle(PressableStyle())
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 4)
        }
        .padding(.horizontal, -20)
    }

    // MARK: - Quick capture

    private var quickCapture: some View {
        Button(action: {
            Haptics.tap()
            openCapture()
        }) {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(LinearGradient(colors: [TP.cyan, TP.blue],
                                             startPoint: .topLeading,
                                             endPoint: .bottomTrailing))
                    Image(systemName: "mic.fill")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(.white)
                }
                .frame(width: 42, height: 42)
                .shadow(color: TP.blue.opacity(0.32), radius: 10, x: 0, y: 6)

                VStack(alignment: .leading, spacing: 2) {
                    Text("随手记一句")
                        .font(Theme.font(16, .semibold))
                        .foregroundColor(Theme.label)
                    Text("按住说话，AI 帮你变成任务")
                        .font(Theme.font(12))
                        .foregroundColor(Theme.label2)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(Theme.label3)
            }
            .padding(14)
            .glassCard(radius: 22)
        }
        .buttonStyle(PressableStyle())
    }

    // MARK: - Today list

    private var todaySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionLabel("今天的安排",
                         trailingText: store.todayTasks.isEmpty ? "清空" : "\(store.todayTasks.count) 件")

            GroupCard(radius: 26) {
                if store.todayTasks.isEmpty {
                    EmptyStateView(icon: "checkmark.circle", message: "今天没有待办，去记录一个想法吧")
                } else {
                    ForEach(Array(store.todayTasks.enumerated()), id: \.element.id) { index, task in
                        TaskRow(task: task,
                                showDivider: index > 0,
                                onToggle: { store.toggle(task) },
                                onEdit: { editTask(task) },
                                onDelete: { store.delete(task) })
                    }
                }
            }
        }
    }
}

// MARK: - Anniversary card

private struct AnniversaryCard: View {
    let item: Anniversary
    let accent: Color
    let onDelete: () -> Void
    let onEdit: () -> Void

    @State private var flipped = false
    @State private var cover: UIImage?

    var body: some View {
        ZStack {
            front
                .opacity(flipped ? 0 : 1)
                .rotation3DEffect(.degrees(flipped ? 90 : 0), axis: (x: 0, y: 1, z: 0))

            back
                .opacity(flipped ? 1 : 0)
                .rotation3DEffect(.degrees(flipped ? 0 : -90), axis: (x: 0, y: 1, z: 0))
        }
        .frame(width: 176, height: 184)
        .background(cardBackground)
        .glassCard(radius: 26)
        .onTapGesture {
            Haptics.soft()
            withAnimation(.easeInOut(duration: 0.32)) {
                flipped.toggle()
            }
        }
        .onAppear { cover = AnniversaryImageStore.load(item.imageFile) }
        .onChange(of: item.imageFile) { _ in
            cover = AnniversaryImageStore.load(item.imageFile)
        }
    }

    private var cardBackground: some View {
        ZStack {
            if let cover = cover {
                Image(uiImage: cover)
                    .resizable()
                    .scaledToFill()
                // 让照片上方的文字始终可读
                Color(hex: 0x05070D).opacity(0.62)
            }
            LinearGradient(colors: [accent.opacity(0.20), accent.opacity(0.03)],
                           startPoint: .topTrailing,
                           endPoint: .bottomLeading)
        }
    }

    private var front: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                if let cover = cover {
                    Image(uiImage: cover)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 32, height: 32)
                        .clipShape(Circle())
                        .overlay(Circle().strokeBorder(Color.white.opacity(0.65), lineWidth: 1))
                } else {
                    GlassGlyph(icon: "flag.fill", tint: accent, size: 32)
                }

                Spacer(minLength: 0)

                if item.isRepeating {
                    Text(item.repeatMode.label)
                        .font(Theme.font(10, .semibold))
                        .foregroundColor(accent)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(accent.opacity(0.14)))
                }
            }

            Text(item.title)
                .font(Theme.font(15, .semibold))
                .foregroundColor(Theme.label)
                .lineLimit(1)
                .padding(.top, 2)

            Text(item.displayLabel)
                .font(Theme.font(12))
                .foregroundColor(Theme.label2)

            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text("\(item.displayCount)")
                    .font(Theme.num(42))
                    .foregroundColor(Theme.label)
                Text("天")
                    .font(Theme.font(14, .medium))
                    .foregroundColor(Theme.label2)
            }

            Text(item.displayCaption)
                .font(Theme.font(12))
                .foregroundColor(Theme.label2)
                .lineLimit(1)
                .minimumScaleFactor(0.8)

            Spacer(minLength: 4)

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Theme.fill)
                    Capsule().fill(accent)
                        .frame(width: max(4, geo.size.width * CGFloat(item.displayProgress)))
                }
            }
            .frame(height: 4)
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    private var back: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Text(item.title)
                    .font(Theme.font(16, .bold))
                    .foregroundColor(Theme.label)
                    .lineLimit(1)
                Spacer(minLength: 0)
                Button(action: onEdit) {
                    Image(systemName: "pencil")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(TP.accent)
                        .frame(width: 28, height: 28)
                        .background(Circle().fill(TP.accent.opacity(0.12)))
                }
                .buttonStyle(.plain)
            }

            VStack(alignment: .leading, spacing: 6) {
                detailRow("开始", Fmt.yearDate(item.date))
                detailRow("方式", item.repeatMode.label)
                detailRow("下次", item.nextText)
            }

            Spacer(minLength: 0)

            Button(action: {
                Haptics.warning()
                onDelete()
            }) {
                HStack(spacing: 5) {
                    Image(systemName: "trash")
                        .font(.system(size: 11, weight: .semibold))
                    Text("删除纪念日")
                        .font(Theme.font(13, .medium))
                }
                .foregroundColor(TP.danger)
                .frame(maxWidth: .infinity)
                .frame(height: 34)
                .background(Capsule().fill(TP.danger.opacity(0.10)))
            }
            .buttonStyle(.plain)
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    private func detailRow(_ title: String, _ value: String) -> some View {
        HStack(spacing: 6) {
            Text(title)
                .font(Theme.font(11, .medium))
                .foregroundColor(Theme.label2)
                .frame(width: 30, alignment: .leading)
            Text(value)
                .font(Theme.font(12, .medium))
                .foregroundColor(Theme.label)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
    }
}

// MARK: - Task row

struct TaskRow: View {
    let task: TaskItem
    var showDivider: Bool = true
    var onToggle: () -> Void
    var onEdit: () -> Void
    var onDelete: () -> Void

    @State private var offset: CGFloat = 0
    @State private var open = false

    init(task: TaskItem,
         showDivider: Bool = true,
         onToggle: @escaping () -> Void,
         onEdit: @escaping () -> Void,
         onDelete: @escaping () -> Void) {
        self.task = task
        self.showDivider = showDivider
        self.onToggle = onToggle
        self.onEdit = onEdit
        self.onDelete = onDelete
    }

    var body: some View {
        ZStack(alignment: .trailing) {
            Button(action: {
                Haptics.warning()
                withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                    onDelete()
                }
            }) {
                Text("删除")
                    .font(Theme.font(16, .semibold))
                    .foregroundColor(.white)
                    .frame(width: 88)
                    .frame(maxHeight: .infinity)
                    .background(Theme.red)
            }
            .buttonStyle(.plain)
            .opacity(offset < -1 ? 1 : 0)
            .allowsHitTesting(offset < -1)

            rowContent
                .background(offset < -1 ? Theme.card : Color.clear)
                .offset(x: offset)
                .gesture(dragGesture)
        }
        .clipped()
    }

    private var rowContent: some View {
        VStack(spacing: 0) {
            HStack(spacing: 14) {
                TaskCheck(done: task.isDone, color: task.priority.color, action: onToggle)

                VStack(alignment: .leading, spacing: 2) {
                    Text(task.title)
                        .font(Theme.font(17, .medium))
                        .foregroundColor(task.isDone ? Theme.label3 : Theme.label)
                        .strikethrough(task.isDone, color: Theme.label3)
                        .lineLimit(1)

                    Text(metaText)
                        .font(Theme.font(14))
                        .foregroundColor(task.isOverdue ? Theme.red : Theme.label2)
                        .lineLimit(1)
                }

                Spacer(minLength: 6)

                if task.priority != .normal && !task.isDone {
                    Text(task.priority.label)
                        .font(Theme.font(13, .semibold))
                        .foregroundColor(task.priority.color)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .contentShape(Rectangle())
            .onTapGesture {
                if open {
                    closeRow()
                } else {
                    Haptics.tap()
                    onEdit()
                }
            }

            if showDivider {
                CellDivider(inset: 56)
            }
        }
    }

    private var metaText: String {
        let base = task.isOverdue ? "已逾期 · \(Fmt.due(task.dueDate))" : Fmt.due(task.dueDate)
        if task.note.isEmpty { return base }
        return "\(base) · \(task.note)"
    }

    private var dragGesture: some Gesture {
        DragGesture(minimumDistance: 12)
            .onChanged { value in
                let base = open ? -88.0 : 0.0
                offset = min(0, max(-280, base + value.translation.width))
            }
            .onEnded { value in
                let base = open ? -88.0 : 0.0
                let x = base + value.translation.width

                // 和 HTML 一致：滑过 -210 直接删除
                if x < -210 {
                    withAnimation(.easeIn(duration: 0.2)) {
                        offset = -420
                    }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                        onDelete()
                    }
                    return
                }

                let shouldOpen = x < -44
                withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                    open = shouldOpen
                    offset = shouldOpen ? -88 : 0
                }
                if shouldOpen { Haptics.soft() }
            }
    }

    private func closeRow() {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
            open = false
            offset = 0
        }
    }
}

// MARK: - 控制台统计磁贴（四个图标统一设计）

private struct ConsoleStatTile: View {
    let icon: String
    let tint: Color
    let value: String
    let label: String
    let progress: Double
    let action: () -> Void

    var body: some View {
        Button(action: {
            Haptics.tap()
            action()
        }) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top) {
                    GlassGlyph(icon: icon, tint: tint, size: 34)
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(Theme.label3)
                        .padding(.top, 6)
                }

                Spacer(minLength: 8)

                Text(value)
                    .font(Theme.num(28))
                    .foregroundColor(Theme.label)
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
                Text(label)
                    .font(Theme.font(14, .semibold))
                    .foregroundColor(Theme.label2)
                    .padding(.top, 1)

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Theme.fill)
                        Capsule()
                            .fill(LinearGradient(colors: [tint.opacity(0.95), tint.opacity(0.55)],
                                                 startPoint: .leading,
                                                 endPoint: .trailing))
                            .frame(width: max(3, geo.size.width * CGFloat(min(1, max(0, progress)))))
                    }
                }
                .frame(height: 3)
                .padding(.top, 10)
            }
            .padding(14)
            .frame(maxWidth: .infinity)
            .frame(height: 138, alignment: .leading)
            .glassCard(radius: 22)
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel("\(label) \(value)")
    }
}

// MARK: - 天气卡（Open-Meteo 免费接口 + 云层融合气泡）

private struct WeatherConsoleCard: View {
    @ObservedObject var weather: WeatherStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var open = false
    @State private var selected: Int?

    private var motion: Animation? {
        reduceMotion ? nil : .spring(response: 0.54, dampingFraction: 0.74)
    }

    var body: some View {
        Group {
            if let snap = weather.snapshot {
                content(snap)
            } else {
                placeholder
            }
        }
    }

    private func content(_ snap: WeatherSnapshot) -> some View {
        let cond = WeatherSnapshot.condition(code: snap.weatherCode, isDay: snap.isDay)
        let items: [CloudBubbleItem] = [
            CloudBubbleItem(icon: "thermometer.medium",
                            value: "\(Int(snap.feelsLike.rounded()))°",
                            label: "体感"),
            CloudBubbleItem(icon: "humidity.fill",
                            value: "\(snap.humidity)%",
                            label: "湿度"),
            CloudBubbleItem(icon: "wind",
                            value: "\(Int(snap.windSpeed.rounded()))",
                            label: "风速 km/h")
        ]

        return VStack(spacing: 14) {
            HStack(alignment: .top, spacing: 12) {
                GlassGlyph(icon: cond.icon, tint: TP.cyan, size: 46)

                VStack(alignment: .leading, spacing: 2) {
                    HStack(alignment: .firstTextBaseline, spacing: 2) {
                        Text("\(Int(snap.temperature.rounded()))")
                            .font(Theme.num(44))
                            .foregroundColor(Theme.label)
                        Text("°")
                            .font(Theme.font(22, .semibold))
                            .foregroundColor(Theme.label2)
                    }
                    Text("\(cond.text) · \(snap.city)")
                        .font(Theme.font(14, .semibold))
                        .foregroundColor(Theme.label)
                    Text("最高 \(Int(snap.high.rounded()))° / 最低 \(Int(snap.low.rounded()))° · 降水 \(snap.precip)%")
                        .font(Theme.font(12))
                        .foregroundColor(Theme.label2)
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)
                }

                Spacer(minLength: 4)

                VStack(alignment: .trailing, spacing: 6) {
                    Button(action: {
                        Haptics.tap()
                        weather.refresh()
                    }) {
                        Group {
                            if weather.loading {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle(tint: TP.accent))
                                    .scaleEffect(0.72)
                            } else {
                                Image(systemName: "arrow.clockwise")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundColor(TP.accent)
                            }
                        }
                        .frame(width: 34, height: 34)
                        .background(Circle().fill(Theme.fill))
                        .overlay(Circle().strokeBorder(Theme.separator, lineWidth: 0.5))
                    }
                    .buttonStyle(PressableStyle())
                    .disabled(weather.loading)
                    .accessibilityLabel("刷新天气")

                    Text("更新 \(Fmt.time(snap.updatedAt))")
                        .font(Theme.font(11))
                        .foregroundColor(Theme.label3)
                        .lineLimit(1)
                }
            }

            CellDivider(inset: 0)

            // 云层融合气泡：三枚气泡默认叠在一起，点「展开指数」拉开
            ZStack {
                Capsule()
                    .fill(TP.cyan.opacity(0.12))
                    .frame(width: 190, height: 70)
                    .blur(radius: 14)
                    .opacity(open ? 0 : 1)

                HStack(spacing: open ? 20 : -12) {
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
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundColor(TP.accent)
                                Text(item.value)
                                    .font(Theme.num(15))
                                    .foregroundColor(Theme.label)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.65)
                                Text(item.label)
                                    .font(Theme.font(10, .medium))
                                    .foregroundColor(Theme.label2)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.7)
                            }
                            .frame(width: 72, height: 72)
                            .background(
                                ZStack {
                                    Circle().fill(Material.ultraThinMaterial)
                                    Circle().fill(TP.cyan.opacity(selected == index ? 0.22 : (index == 1 ? 0.10 : 0.05)))
                                }
                            )
                            .overlay(Circle().strokeBorder(selected == index ? TP.cyan.opacity(0.75) : Color.white.opacity(0.14),
                                                           lineWidth: 0.8))
                            .shadow(color: Color.black.opacity(open ? 0.38 : 0.18),
                                    radius: open ? 10 : 5, x: 0, y: 5)
                            .scaleEffect(selected == index ? 1.08 : 1)
                            .offset(y: open && index == 1 ? -14 : 0)
                            .zIndex(index == 1 ? 1 : 0)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("\(item.label) \(item.value)")
                    }
                }
            }
            .frame(height: 96)

            Button(action: {
                Haptics.tap()
                withAnimation(motion) {
                    open.toggle()
                }
            }) {
                HStack(spacing: 6) {
                    Text(open ? "收拢指数" : "展开指数")
                    Image(systemName: open ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right")
                        .font(.system(size: 10, weight: .semibold))
                }
                .font(Theme.font(12, .semibold))
                .foregroundColor(TP.accent)
                .padding(.horizontal, 14)
                .frame(height: 32)
                .background(Capsule().fill(TP.accent.opacity(0.10)))
                .overlay(Capsule().strokeBorder(TP.accent.opacity(0.22), lineWidth: 0.5))
            }
            .buttonStyle(PressableStyle())
            .accessibilityLabel(open ? "收拢指数" : "展开指数")
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard(radius: 26)
    }

    private var placeholder: some View {
        GroupCard(radius: 26) {
            HStack(spacing: 12) {
                GlassGlyph(icon: "cloud.sun.fill", tint: TP.accent, size: 40)
                VStack(alignment: .leading, spacing: 3) {
                    Text(weather.failed ? "天气暂时获取不到" : "正在获取天气…")
                        .font(Theme.font(15, .semibold))
                        .foregroundColor(Theme.label)
                    Text(weather.failed ? "点右侧重试，联网后自动获取" : "免费接口 · 无需配置")
                        .font(Theme.font(12))
                        .foregroundColor(Theme.label2)
                }
                Spacer(minLength: 8)
                if weather.loading {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: TP.accent))
                } else {
                    Button(action: {
                        Haptics.tap()
                        weather.refresh()
                    }) {
                        Text("重试")
                            .font(Theme.font(13, .semibold))
                            .foregroundColor(TP.accent)
                            .padding(.horizontal, 14)
                            .frame(height: 32)
                            .background(Capsule().fill(TP.accent.opacity(0.12)))
                    }
                    .buttonStyle(PressableStyle())
                }
            }
            .padding(16)
        }
    }
}

// MARK: - 天气数据（Open-Meteo 实时天气 + ipwho.is 定位，均免费、无需 Key）

private struct WeatherSnapshot: Codable, Equatable {
    var temperature: Double
    var feelsLike: Double
    var humidity: Int
    var windSpeed: Double
    var weatherCode: Int
    var isDay: Bool
    var high: Double
    var low: Double
    var precip: Int
    var city: String
    var updatedAt: Date

    static func condition(code: Int, isDay: Bool) -> (text: String, icon: String) {
        switch code {
        case 0: return ("晴", isDay ? "sun.max.fill" : "moon.stars.fill")
        case 1: return ("大致晴朗", isDay ? "sun.max.fill" : "moon.stars.fill")
        case 2: return ("多云", isDay ? "cloud.sun.fill" : "cloud.moon.fill")
        case 3: return ("阴", "cloud.fill")
        case 45, 48: return ("雾", "cloud.fog.fill")
        case 51, 53, 55, 56, 57: return ("毛毛雨", "cloud.drizzle.fill")
        case 61, 80: return ("小雨", "cloud.rain.fill")
        case 63, 81: return ("中雨", "cloud.rain.fill")
        case 65, 82: return ("大雨", "cloud.rain.fill")
        case 66, 67: return ("冻雨", "cloud.rain.fill")
        case 71, 73, 75, 77, 85, 86: return ("雪", "cloud.snow.fill")
        case 95, 96, 99: return ("雷阵雨", "cloud.bolt.rain.fill")
        default: return ("多云", "cloud.fill")
        }
    }
}

private final class WeatherStore: ObservableObject {
    @Published private(set) var snapshot: WeatherSnapshot?
    @Published private(set) var loading = false
    @Published private(set) var failed = false

    private let cacheKey = "life.weather.cache"
    private var lastFetch: Date?

    init() {
        if let data = UserDefaults.standard.data(forKey: cacheKey),
           let cached = try? JSONDecoder().decode(WeatherSnapshot.self, from: data) {
            snapshot = cached
            lastFetch = cached.updatedAt
        }
    }

    var isStale: Bool {
        guard let lastFetch = lastFetch else { return true }
        return Date().timeIntervalSince(lastFetch) > 15 * 60
    }

    func refreshIfNeeded() {
        if isStale { refresh() }
    }

    func refresh() {
        guard !loading else { return }
        loading = true
        failed = false
        Task {
            let result = await WeatherLoader.load()
            await MainActor.run {
                self.loading = false
                switch result {
                case .success(let value):
                    self.snapshot = value
                    self.lastFetch = value.updatedAt
                    if let data = try? JSONEncoder().encode(value) {
                        UserDefaults.standard.set(data, forKey: self.cacheKey)
                    }
                case .failure(_):
                    self.failed = true
                }
            }
        }
    }
}

private enum WeatherLoader {
    private struct Place {
        let city: String
        let latitude: Double
        let longitude: Double
    }

    private struct IPWhoResponse: Decodable {
        let success: Bool?
        let city: String?
        let latitude: Double?
        let longitude: Double?
    }

    private struct IPApiResponse: Decodable {
        let city: String?
        let latitude: Double?
        let longitude: Double?
    }

    private struct OpenMeteoResponse: Decodable {
        struct Current: Decodable {
            let temperature_2m: Double
            let relative_humidity_2m: Double
            let apparent_temperature: Double
            let is_day: Int
            let weather_code: Int
            let wind_speed_10m: Double
        }

        struct Daily: Decodable {
            let temperature_2m_max: [Double]
            let temperature_2m_min: [Double]
            let precipitation_probability_max: [Int?]?
        }

        let current: Current
        let daily: Daily
    }

    static func load() async -> Result<WeatherSnapshot, Error> {
        let place = await resolvePlace()
        do {
            let snapshot = try await fetchWeather(place: place)
            return .success(snapshot)
        } catch {
            return .failure(error)
        }
    }

    private static func resolvePlace() async -> Place {
        if let place = try? await fetchIPWho() { return place }
        if let place = try? await fetchIPApi() { return place }
        return Place(city: "北京", latitude: 39.9042, longitude: 116.4074)
    }

    private static func fetchIPWho() async throws -> Place {
        let response: IPWhoResponse = try await get("https://ipwho.is/")
        guard response.success != false,
              let latitude = response.latitude,
              let longitude = response.longitude else {
            throw WeatherError.badResponse
        }
        let raw = response.city ?? "本地"
        return Place(city: chineseCity(raw), latitude: latitude, longitude: longitude)
    }

    private static func fetchIPApi() async throws -> Place {
        let response: IPApiResponse = try await get("https://ipapi.co/json/")
        guard let latitude = response.latitude, let longitude = response.longitude else {
            throw WeatherError.badResponse
        }
        let raw = response.city ?? "本地"
        return Place(city: chineseCity(raw), latitude: latitude, longitude: longitude)
    }

    private static func fetchWeather(place: Place) async throws -> WeatherSnapshot {
        var components = URLComponents(string: "https://api.open-meteo.com/v1/forecast")
        components?.queryItems = [
            URLQueryItem(name: "latitude", value: String(format: "%.4f", place.latitude)),
            URLQueryItem(name: "longitude", value: String(format: "%.4f", place.longitude)),
            URLQueryItem(name: "current", value: "temperature_2m,relative_humidity_2m,apparent_temperature,is_day,weather_code,wind_speed_10m"),
            URLQueryItem(name: "daily", value: "weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max"),
            URLQueryItem(name: "timezone", value: "auto"),
            URLQueryItem(name: "forecast_days", value: "1")
        ]
        guard let url = components?.url else { throw WeatherError.badResponse }
        let response: OpenMeteoResponse = try await get(url.absoluteString)
        let current = response.current
        let precip = response.daily.precipitation_probability_max?.compactMap { $0 }.first ?? 0
        return WeatherSnapshot(temperature: current.temperature_2m,
                               feelsLike: current.apparent_temperature,
                               humidity: Int(current.relative_humidity_2m.rounded()),
                               windSpeed: current.wind_speed_10m,
                               weatherCode: current.weather_code,
                               isDay: current.is_day == 1,
                               high: response.daily.temperature_2m_max.first ?? current.temperature_2m,
                               low: response.daily.temperature_2m_min.first ?? current.temperature_2m,
                               precip: precip,
                               city: place.city,
                               updatedAt: Date())
    }

    private static func get<T: Decodable>(_ urlString: String) async throws -> T {
        guard let url = URL(string: urlString) else { throw WeatherError.badURL }
        var request = URLRequest(url: url)
        request.timeoutInterval = 8
        request.setValue("LifeReminder/1.0 (iOS)", forHTTPHeaderField: "User-Agent")
        let (data, response) = try await URLSession.shared.data(for: request)
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw WeatherError.badResponse
        }
        return try JSONDecoder().decode(T.self, from: data)
    }

    private static func chineseCity(_ raw: String) -> String {
        let map: [String: String] = [
            "Beijing": "北京",
            "Shanghai": "上海",
            "Tianjin": "天津",
            "Chongqing": "重庆",
            "Guangzhou": "广州",
            "Shenzhen": "深圳",
            "Hangzhou": "杭州",
            "Nanjing": "南京",
            "Suzhou": "苏州",
            "Chengdu": "成都",
            "Wuhan": "武汉",
            "Xi'an": "西安",
            "Xian": "西安",
            "Changsha": "长沙",
            "Zhengzhou": "郑州",
            "Qingdao": "青岛",
            "Xiamen": "厦门",
            "Fuzhou": "福州",
            "Jinan": "济南",
            "Hefei": "合肥",
            "Kunming": "昆明",
            "Dalian": "大连",
            "Shenyang": "沈阳",
            "Harbin": "哈尔滨",
            "Changchun": "长春",
            "Taiyuan": "太原",
            "Shijiazhuang": "石家庄",
            "Nanchang": "南昌",
            "Nanning": "南宁",
            "Guiyang": "贵阳",
            "Lanzhou": "兰州",
            "Urumqi": "乌鲁木齐",
            "Hohhot": "呼和浩特",
            "Haikou": "海口",
            "Hong Kong": "香港",
            "Macau": "澳门",
            "Taipei": "台北"
        ]
        return map[raw] ?? raw
    }

    private enum WeatherError: Error {
        case badURL
        case badResponse
    }
}
