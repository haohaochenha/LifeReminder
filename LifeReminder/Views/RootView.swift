import SwiftUI
import UIKit

private enum SheetRoute: Identifiable {
    case newTask
    case editTask(TaskItem)
    case newAnniversary
    case editAnniversary(Anniversary)

    var id: String {
        switch self {
        case .newTask: return "new-task"
        case .editTask(let task): return "edit-\(task.id.uuidString)"
        case .newAnniversary: return "new-anniversary"
        case .editAnniversary(let item): return "edit-anniversary-\(item.id.uuidString)"
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var settings: SettingsStore
    @Environment(\.scenePhase) private var scenePhase

    @State private var tab: AppTab = .today
    @State private var taskFilter: Int = 0
    @State private var sheet: SheetRoute?
    @State private var toastText: String?
    @State private var toastOK: Bool = true
    @State private var chrome = ScrollChrome()
    @StateObject private var keyboard = KeyboardObserver()

    var body: some View {
        ZStack {
            AuroraBackground()

            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            topBarLayer
            tabBarLayer
            keyboardDismissLayer
            sheetLayer
            toastLayer
        }
        .onPreferenceChange(ScrollOffsetKey.self) { value in
            chrome.update(value)
        }
        .preferredColorScheme(settings.colorScheme)
        .onAppear(perform: bootstrap)
        .onChange(of: store.tasks) { _ in
            store.syncNotifications(enabled: settings.notifyEnabled)
        }
        .onChange(of: store.anniversaries) { _ in
            store.syncNotifications(enabled: settings.notifyEnabled)
        }
        .onChange(of: settings.notifyEnabled) { enabled in
            store.syncNotifications(enabled: enabled)
            if enabled {
                NotificationManager.shared.requestAuthorization { granted in
                    if granted { store.syncNotifications(enabled: true) }
                }
            }
        }
        .onChange(of: settings.hapticEnabled) { enabled in
            Haptics.enabled = enabled
        }
        .onChange(of: scenePhase) { phase in
            if phase == .active {
                store.syncNotifications(enabled: settings.notifyEnabled)
            }
        }
    }

    // MARK: - Content

    @ViewBuilder
    private var content: some View {
        switch tab {
        case .today:
            TodayView(openCapture: { select(.capture) },
                      openTasks: { index in
                          taskFilter = index
                          select(.tasks)
                      },
                      addTask: { sheet = .newTask },
                      editTask: { sheet = .editTask($0) },
                      addAnniversary: { sheet = .newAnniversary },
                      editAnniversary: { sheet = .editAnniversary($0) },
                      toast: showToast)
        case .tasks:
            TasksView(filterIndex: $taskFilter,
                      addTask: { sheet = .newTask },
                      editTask: { sheet = .editTask($0) },
                      toast: showToast)
        case .capture:
            CaptureView(openSettings: { select(.settings) }, toast: showToast)
        case .settings:
            SettingsView(toast: showToast)
        }
    }

    private var navTitle: String {
        switch tab {
        case .today: return "今天"
        case .tasks: return "任务"
        case .capture: return "记录"
        case .settings: return "设置"
        }
    }

    private var showsPlus: Bool {
        tab == .today || tab == .tasks
    }

    // MARK: - Top bar

    private var topBarLayer: some View {
        VStack(spacing: 0) {
            TopBarView(chrome: chrome,
                       title: navTitle,
                       showsPlus: showsPlus,
                       onPlus: { sheet = .newTask })
            Spacer(minLength: 0)
        }
        .zIndex(6)
    }

    // MARK: - Tab bar

    private var tabBarLayer: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            TabBarView(miniState: chrome.miniState,
                       tab: tab,
                       onSelect: { select($0) })
        }
        .ignoresSafeArea(.keyboard, edges: .bottom)
        .opacity(keyboard.height > 0 ? 0 : 1)
        .allowsHitTesting(keyboard.height == 0)
        .zIndex(5)
    }

    // MARK: - Keyboard dismiss

    private var keyboardDismissLayer: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            if keyboard.height > 0 {
                HStack {
                    Spacer(minLength: 0)
                    GlassCircleButton(icon: "chevron.down", size: 40, tint: Theme.blue) {
                        hideKeyboard()
                    }
                }
                .padding(.trailing, 18)
                .padding(.bottom, 10)
                .transition(.scale.combined(with: .opacity))
            }
        }
        .zIndex(12)
    }

    private func hideKeyboard() {
        Haptics.tap()
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder),
                                        to: nil,
                                        from: nil,
                                        for: nil)
    }

    // MARK: - Sheet

    @ViewBuilder
    private var sheetLayer: some View {
        if let route = sheet {
            ZStack(alignment: .bottom) {
                Color.black.opacity(0.32)
                    .ignoresSafeArea()
                    .onTapGesture { closeSheet() }
                    .transition(.opacity)

                sheetContent(route)
                    .frame(maxWidth: .infinity)
                    .background(
                        ZStack {
                            Theme.bg
                            LinearGradient(colors: [Theme.sky.opacity(0.06), Color.clear],
                                           startPoint: .top,
                                           endPoint: .center)
                        }
                    )
                    .clipShape(TopRoundedShape(radius: 38))
                    .overlay(
                        TopRoundedShape(radius: 38)
                            .stroke(Theme.glassBorder, lineWidth: 0.6)
                    )
                    .shadow(color: Color.black.opacity(0.22), radius: 30, x: 0, y: -8)
                    .ignoresSafeArea(edges: .bottom)
                    .ignoresSafeArea(.keyboard, edges: .bottom)
                    .transition(.move(edge: .bottom))
            }
            .zIndex(10)
        }
    }

    @ViewBuilder
    private func sheetContent(_ route: SheetRoute) -> some View {
        switch route {
        case .newTask:
            TaskEditorView(task: nil,
                           onSave: { task in
                               store.add(task)
                               closeSheet()
                               showToast("已添加到提醒")
                           },
                           onDelete: nil,
                           onClose: closeSheet)
        case .editTask(let task):
            TaskEditorView(task: task,
                           onSave: { updated in
                               store.update(updated)
                               closeSheet()
                               showToast("已保存")
                           },
                           onDelete: { target in
                               store.delete(target)
                               closeSheet()
                               showToast("已删除")
                           },
                           onClose: closeSheet)
        case .newAnniversary:
            AnniversarySheet(item: nil) { item in
                store.addAnniversary(item)
                closeSheet()
                showToast("纪念日已添加")
            } onClose: {
                closeSheet()
            }
        case .editAnniversary(let item):
            AnniversarySheet(item: item) { updated in
                store.updateAnniversary(updated)
                closeSheet()
                showToast("纪念日已保存")
            } onClose: {
                closeSheet()
            }
        }
    }

    private func closeSheet() {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.9)) {
            sheet = nil
        }
    }

    // MARK: - Toast

    private var toastLayer: some View {
        VStack {
            if let text = toastText {
                ToastBanner(text: text, ok: toastOK)
                    .padding(.top, 6)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
            Spacer()
        }
        .zIndex(20)
    }

    private func showToast(_ text: String, ok: Bool = true) {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.82)) {
            toastText = text
            toastOK = ok
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.9) {
            withAnimation(.easeOut(duration: 0.25)) {
                toastText = nil
            }
        }
    }

    // MARK: - Lifecycle

    private func select(_ newTab: AppTab) {
        guard tab != newTab else { return }
        Haptics.tap()
        chrome.reset()
        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
            tab = newTab
        }
    }

    private func bootstrap() {
        Haptics.enabled = settings.hapticEnabled
        if settings.notifyEnabled {
            NotificationManager.shared.requestAuthorization { _ in
                store.syncNotifications(enabled: settings.notifyEnabled)
            }
        } else {
            store.syncNotifications(enabled: false)
        }
    }
}

// MARK: - 顶栏（对应 HTML .topbar）

private struct TopBarView: View {
    @ObservedObject var chrome: ScrollChrome
    let title: String
    let showsPlus: Bool
    let onPlus: () -> Void

    var body: some View {
        let p = chrome.topBarOpacity
        ZStack(alignment: .bottom) {
            ZStack {
                Rectangle().fill(Material.ultraThinMaterial)
                Rectangle().fill(Theme.navBg)
            }
            .opacity(p)
            .ignoresSafeArea(edges: .top)
            .allowsHitTesting(false)

            Rectangle()
                .fill(Theme.separator)
                .frame(height: 0.5)
                .opacity(p)
                .allowsHitTesting(false)

            Text(title)
                .font(Theme.font(17, .semibold))
                .foregroundColor(Theme.label)
                .opacity(p)
                .padding(.bottom, 12)
                .allowsHitTesting(false)

            HStack {
                Spacer(minLength: 0)
                if showsPlus {
                    GlassCircleButton(icon: "plus", size: 44, action: onPlus)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .padding(.trailing, 20)
            .padding(.bottom, 2)
            .animation(.spring(response: 0.32, dampingFraction: 0.82), value: showsPlus)
        }
        .frame(height: 48)
    }
}

// MARK: - 底部 tab bar（对应 HTML .tabbar / .mini）

private struct TabBarView: View {
    @ObservedObject var miniState: TabMiniState
    let tab: AppTab
    let onSelect: (AppTab) -> Void

    @Namespace private var ns

    var body: some View {
        let mini = miniState.mini
        // 伸缩式底部导航：选中项横向展开露出标题，其余只留图标
        HStack(spacing: 4) {
            ForEach(AppTab.allCases) { item in
                let active = tab == item
                Button(action: { onSelect(item) }) {
                    HStack(spacing: 6) {
                        Image(systemName: item.icon)
                            .font(.system(size: 21, weight: active ? .semibold : .regular))
                        if active && !mini {
                            Text(item.title)
                                .font(Theme.font(12.5, .semibold))
                                .lineLimit(1)
                                .fixedSize()
                                .transition(.opacity.combined(with: .scale(scale: 0.82, anchor: .leading)))
                        }
                    }
                    .foregroundColor(active ? .white : Theme.label2)
                    .padding(.horizontal, active ? 18 : 0)
                    .frame(maxWidth: active ? nil : .infinity)
                    .frame(height: mini ? 42 : 50)
                    .background {
                        if active {
                            ZStack {
                                Capsule()
                                    .fill(
                                        LinearGradient(colors: [Theme.sky, Theme.blue],
                                                       startPoint: .topLeading,
                                                       endPoint: .bottomTrailing)
                                    )
                                Capsule()
                                    .fill(
                                        LinearGradient(colors: [Color.white.opacity(0.38), Color.clear],
                                                       startPoint: .top,
                                                       endPoint: .center)
                                    )
                                Capsule()
                                    .strokeBorder(Color.white.opacity(0.46), lineWidth: 0.5)
                            }
                            .matchedGeometryEffect(id: "tabPill", in: ns)
                            .shadow(color: Theme.blue.opacity(0.28), radius: 8, x: 0, y: 4)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(item.title)
                .accessibilityAddTraits(active ? .isSelected : [])
            }
        }
        .padding(4)
        .background(
            ZStack {
                Capsule().fill(Material.ultraThinMaterial)
                Capsule().fill(Theme.tabGlass)
            }
        )
        .overlay(Capsule().strokeBorder(Theme.glassBorder, lineWidth: 0.5))
        .shadow(color: Theme.shadow, radius: 16, x: 0, y: 8)
        .padding(.horizontal, 21)
        .padding(.bottom, 14)
        .scaleEffect(mini ? 0.94 : 1, anchor: .bottom)
        .animation(.spring(response: 0.45, dampingFraction: 0.88), value: mini)
        .animation(.spring(response: 0.42, dampingFraction: 0.8), value: tab)
    }
}
