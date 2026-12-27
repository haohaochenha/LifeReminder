import SwiftUI

struct CaptureView: View {
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var settings: SettingsStore
    @StateObject private var recorder = AudioRecorder()

    @State private var text = ""
    @State private var drafts: [AIDraft] = []
    @State private var isTranscribing = false
    @State private var isParsing = false
    @State private var lastSource: IdeaSource = .text
    @State private var sessionIdeaId: UUID?
    @State private var alertMessage = ""
    @State private var showAlert = false
    @State private var showTools = false
    @State private var fanReady = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let openSettings: () -> Void
    let toast: (String, Bool) -> Void

    init(openSettings: @escaping () -> Void,
         toast: @escaping (String, Bool) -> Void) {
        self.openSettings = openSettings
        self.toast = toast
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                header
                composer
                actionRow

                if isParsing {
                    aiThinkingCard
                }

                if !settings.hasDeepSeek {
                    keyHint
                }

                if !drafts.isEmpty {
                    draftSection
                }

                recentIdeas
            }
            .background(ScrollTracker())
            .padding(.horizontal, 20)
            .padding(.top, 54)
            .padding(.bottom, 120)
        }
        .coordinateSpace(name: ScrollChrome.spaceName)
        .onAppear {
            recorder.requestPermission { _ in }
        }
        .onDisappear {
            recorder.cancel()
        }
        .alert(isPresented: $showAlert) {
            Alert(title: Text("出了点小问题"),
                  message: Text(alertMessage),
                  dismissButton: .default(Text("好")))
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("记录想法")
                .font(Theme.font(34, .bold))
                .foregroundColor(Theme.label)
                .tracking(-0.5)
            Text("说一句或写一句，AI 帮你变成带时间的提醒")
                .font(Theme.font(15))
                .foregroundColor(Theme.label2)
        }
    }

    // MARK: - Composer

    private var composer: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "quote.bubble.fill")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(Theme.orange)
                    Text("现在想到的是")
                        .font(Theme.font(13, .semibold))
                        .foregroundColor(Theme.label2)
                }
                Spacer()
                Text("\(trimmedText.count) 字")
                    .font(Theme.font(12))
                    .foregroundColor(Theme.label3)
            }

            ZStack(alignment: .topLeading) {
                if text.isEmpty {
                    Text("比如：明天下午三点提醒我去交体检报告，顺便买点水果")
                        .font(Theme.font(16))
                        .foregroundColor(Theme.label3)
                        .lineSpacing(4)
                        .padding(.top, 8)
                        .padding(.leading, 4)
                        .allowsHitTesting(false)
                }
                TextEditor(text: $text)
                    .font(Theme.font(16))
                    .foregroundColor(Theme.label)
                    .accentColor(Theme.blue)
                    .frame(minHeight: 108, maxHeight: 156)
                    .padding(.horizontal, -4)
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Theme.fill.opacity(0.75))
            )
            .overlay(
                BorderBeam(radius: 20, fast: beamFast, animating: !beamDimmed)
                    .opacity(beamDimmed ? 0.45 : 1)
            )

            VoiceAuroraPanel(phase: voicePhase,
                             level: recorder.level,
                             durationText: recorder.isRecording ? Fmt.clock(recorder.duration) : "",
                             title: recordTitle,
                             subtitle: recordSubtitle)

            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(showTools ? "选一个快捷功能" : recordHintTitle)
                        .font(Theme.font(13, .semibold))
                        .foregroundColor(showTools ? Theme.blue : Theme.label2)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Text(showTools ? "再点小加号可以收起来" : "点加号展开，点右侧按钮开始说话")
                        .font(Theme.font(12))
                        .foregroundColor(Theme.label3)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }

                Spacer(minLength: 0)

                Button(action: {
                    Haptics.tap()
                    withAnimation(.spring(response: 0.44, dampingFraction: 0.74)) {
                        showTools.toggle()
                    }
                }) {
                    plusButton
                }
                .buttonStyle(.plain)
                .accessibilityLabel(showTools ? "收起快捷功能" : "展开快捷功能")

                recordButton
            }

            if showTools {
                toolPanel
                    .transition(.opacity)
            }
        }
        .padding(18)
        .glassCard(radius: 26)
    }

    private var beamFast: Bool {
        isParsing || isTranscribing || recorder.isRecording
    }

    private var beamDimmed: Bool {
        trimmedText.isEmpty && !recorder.isRecording && !isTranscribing && !isParsing
    }

    private var voicePhase: VoicePanelPhase {
        if recorder.isRecording { return .listening }
        if isTranscribing { return .transcribing }
        return .idle
    }

    private var recordTitle: String {
        if recorder.isRecording { return "正在聆听" }
        if isTranscribing { return "正在转写" }
        return "语音输入"
    }

    private var recordSubtitle: String {
        if recorder.isRecording { return "正在录音，再点一下按钮结束并转成文字" }
        if isTranscribing { return "音频会上传到阿里云百炼，马上就好" }
        if !settings.hasDashScope { return "先在设置里填写百炼 API Key" }
        return "点一下右下角按钮开始说话，再点一下结束"
    }

    private var recordHintTitle: String {
        if recorder.isRecording { return "正在录音 · 点一下结束" }
        if isTranscribing { return "正在转成文字…" }
        return "点一下说话"
    }

    // MARK: - 小加号 & 快捷功能

    private var plusButton: some View {
        ZStack {
            Circle().fill(Theme.fill)
            Circle().strokeBorder(Theme.separator.opacity(0.7), lineWidth: 0.6)
            Image(systemName: "plus")
                .font(.system(size: 17, weight: .semibold))
                .foregroundColor(Theme.blue)
                .rotationEffect(.degrees(showTools ? 45 : 0))
        }
        .frame(width: 44, height: 44)
        .scaleEffect(showTools ? 1.04 : 1)
        .animation(.spring(response: 0.38, dampingFraction: 0.68), value: showTools)
    }

    /// 液滴融合快捷菜单：四颗玻璃液滴从加号位置依次弹出（设计库「液滴融合附件菜单」交互）
    private var toolPanel: some View {
        HStack(spacing: 12) {
            droplet(index: 0, icon: "sparkles", title: "AI 拆解", tint: Theme.blue) {
                guard !trimmedText.isEmpty else {
                    toast("先写一句或说一句", false)
                    return
                }
                withAnimation(.easeOut(duration: 0.2)) { showTools = false }
                parseText()
            }
            droplet(index: 1, icon: "bookmark.fill", title: "存为想法", tint: Theme.orange) {
                guard !trimmedText.isEmpty else {
                    toast("先写一句或说一句", false)
                    return
                }
                withAnimation(.easeOut(duration: 0.2)) { showTools = false }
                saveAsIdea()
            }
            droplet(index: 2, icon: "clock.arrow.circlepath", title: "最近想法", tint: Theme.indigo) {
                withAnimation(.easeOut(duration: 0.2)) { showTools = false }
                fillLatestIdea()
            }
            droplet(index: 3, icon: "xmark", title: "清空", tint: Theme.gray) {
                Haptics.soft()
                withAnimation(.easeOut(duration: 0.2)) {
                    showTools = false
                    text = ""
                    lastSource = .text
                }
                toast("已清空输入", true)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 2)
        .onAppear {
            fanReady = false
            DispatchQueue.main.async {
                withAnimation(.easeOut(duration: 0.05)) { fanReady = true }
            }
        }
        .onDisappear { fanReady = false }
    }

    private func droplet(index: Int,
                         icon: String,
                         title: String,
                         tint: Color,
                         action: @escaping () -> Void) -> some View {
        let shown = showTools && fanReady
        return Button(action: {
            Haptics.soft()
            action()
        }) {
            VStack(spacing: 5) {
                ZStack {
                    Circle().fill(
                        LinearGradient(colors: [tint.opacity(0.26), tint.opacity(0.09)],
                                       startPoint: .topLeading,
                                       endPoint: .bottomTrailing)
                    )
                    Circle().fill(
                        RadialGradient(colors: [Color.white.opacity(0.42), Color.clear],
                                       center: .topLeading, startRadius: 0, endRadius: 34)
                    )
                    Circle().strokeBorder(Color.white.opacity(0.72), lineWidth: 0.9)
                    Circle().strokeBorder(tint.opacity(0.32), lineWidth: 0.8)
                    Image(systemName: icon)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(tint)
                }
                .frame(width: 52, height: 52)
                .shadow(color: tint.opacity(0.20), radius: 8, x: 0, y: 4)

                Text(title)
                    .font(Theme.font(10.5, .semibold))
                    .foregroundColor(Theme.label2)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
            }
            .frame(maxWidth: .infinity)
            .scaleEffect(shown ? 1 : 0.25, anchor: .bottomTrailing)
            .opacity(shown ? 1 : 0)
            .offset(x: shown ? 0 : 30, y: shown ? 0 : -30)
            .animation(reduceMotion ? nil : .spring(response: 0.42, dampingFraction: 0.66).delay(Double(index) * 0.045),
                       value: shown)
        }
        .buttonStyle(PressableStyle())
        .allowsHitTesting(shown)
        .accessibilityLabel(title)
    }

    /// 点击说话：点一下开始录音，再点一下结束并转写（不再按住）
    private var recordButton: some View {
        Button(action: toggleRecording) {
            ZStack {
                if recorder.isRecording {
                    Circle()
                        .stroke(Theme.red.opacity(0.22), lineWidth: 5)
                        .frame(width: 84, height: 84)
                    Circle()
                        .fill(Theme.red.opacity(0.12))
                        .frame(width: 74, height: 74)
                }
                Circle()
                    .fill(
                        LinearGradient(
                            colors: recorder.isRecording
                                ? [Color(hex: 0xFF6B6E), Color(hex: 0xFF383C)]
                                : [Color(hex: 0x38BDF8), Color(hex: 0x2563EB)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 68, height: 68)
                    .overlay(
                        Circle()
                            .fill(LinearGradient(colors: [Color.white.opacity(0.45), Color.clear],
                                                 startPoint: .top,
                                                 endPoint: .center))
                    )
                    .overlay(Circle().strokeBorder(Color.white.opacity(0.55), lineWidth: 0.7))
                    .shadow(color: (recorder.isRecording ? Theme.red : Color(hex: 0x2563EB)).opacity(0.32),
                            radius: 10, x: 0, y: 5)

                if isTranscribing {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                } else if recorder.isRecording {
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(Color.white)
                        .frame(width: 22, height: 22)
                } else {
                    Image(systemName: "mic.fill")
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundColor(.white)
                }
            }
            .frame(width: 86, height: 86)
            .contentShape(Circle())
        }
        .buttonStyle(PressableStyle())
        .disabled(isTranscribing)
        .animation(.easeInOut(duration: 0.2), value: recorder.isRecording)
        .accessibilityLabel(isTranscribing ? "正在转写" : recorder.isRecording ? "点一下结束录音" : "点一下开始说话")
    }

    // MARK: - AI 思考粒子球

    private var aiThinkingCard: some View {
        TimelineView(.periodic(from: Date(), by: 0.9)) { context in
            let tick = Int(context.date.timeIntervalSinceReferenceDate / 0.9)
            let captions = ["正在理解你的意思…", "拆出时间和事项…", "整理优先级，马上就好…"]
            HStack(spacing: 16) {
                ThinkingOrbView(mode: tick % 2 == 0 ? .thinking : .aggregating, size: 104)
                VStack(alignment: .leading, spacing: 6) {
                    Text("AI 正在思考")
                        .font(Theme.font(16, .semibold))
                        .foregroundColor(.white)
                    Text(captions[tick % captions.count])
                        .font(Theme.font(12))
                        .foregroundColor(Color.white.opacity(0.68))
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("已收到 \(trimmedText.count) 个字")
                        .font(Theme.font(11))
                        .foregroundColor(Color.white.opacity(0.42))
                }
                Spacer(minLength: 0)
            }
            .padding(16)
        }
        .frame(maxWidth: .infinity)
        .background(
            ZStack {
                LinearGradient(colors: [Color(hex: 0x0B0E15), Color(hex: 0x121A2A)],
                               startPoint: .topLeading,
                               endPoint: .bottomTrailing)
                RadialGradient(colors: [Theme.sky.opacity(0.22), Color.clear],
                               center: .center, startRadius: 0, endRadius: 140)
                    .frame(width: 280, height: 280)
                    .offset(x: -110, y: -50)
                RadialGradient(colors: [Theme.indigo.opacity(0.22), Color.clear],
                               center: .center, startRadius: 0, endRadius: 130)
                    .frame(width: 260, height: 260)
                    .offset(x: 120, y: 60)
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay(BorderBeam(radius: 26, fast: true))
        .shadow(color: Color.black.opacity(0.28), radius: 14, x: 0, y: 8)
        .transition(.opacity.combined(with: .move(edge: .top)))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("AI 正在思考，正在拆解你的想法")
    }

    private func fillLatestIdea() {
        guard let idea = store.latestIdeas.first else {
            toast("还没有想法可以填入", false)
            return
        }
        withAnimation(.easeOut(duration: 0.2)) {
            text = idea.text
            lastSource = idea.source
        }
        Haptics.soft()
        toast("已填入最近想法", true)
    }

    // MARK: - Actions

    private var actionRow: some View {
        HStack(spacing: 10) {
            SecondaryButton(title: "存为想法", icon: "bookmark") {
                saveAsIdea()
            }
            PrimaryButton(title: "AI 生成任务",
                          icon: "sparkles",
                          isLoading: isParsing,
                          enabled: !trimmedText.isEmpty) {
                parseText()
            }
        }
    }

    private var keyHint: some View {
        Button(action: {
            Haptics.tap()
            openSettings()
        }) {
            HStack(spacing: 10) {
                IconTile(color: Theme.orange, icon: "key.fill")
                Text("还没填 DeepSeek Key，AI 解析暂时不可用")
                    .font(Theme.font(13))
                    .foregroundColor(Theme.label2)
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 4)
                Text("去填写")
                    .font(Theme.font(13, .semibold))
                    .foregroundColor(Theme.blue)
            }
            .padding(14)
            .glassCard(radius: 18)
        }
        .buttonStyle(PressableStyle())
    }

    // MARK: - Drafts

    private var draftSection: some View {
        VStack(alignment: .leading, spacing: 9) {
            SectionTitle(title: "AI 解析结果", trailing: "\(drafts.count) 个")

            GroupCard {
                ForEach(Array(drafts.enumerated()), id: \.element.id) { index, draft in
                    VStack(spacing: 0) {
                        HStack(spacing: 12) {
                            IconTile(color: draft.priority.color, icon: "sparkles")
                            VStack(alignment: .leading, spacing: 2) {
                                Text(draft.title)
                                    .font(Theme.font(16, .medium))
                                    .foregroundColor(Theme.label)
                                    .lineLimit(2)
                                Text(draftMeta(draft))
                                    .font(Theme.font(13))
                                    .foregroundColor(Theme.label2)
                                    .lineLimit(1)
                            }
                            Spacer(minLength: 6)
                            MiniPillButton(title: "加入") {
                                addDraft(draft)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)

                        if index < drafts.count - 1 {
                            CellDivider(inset: 58)
                        }
                    }
                }
            }
        }
    }

    private func draftMeta(_ draft: AIDraft) -> String {
        let time = draft.dueDate.map { Fmt.due($0) } ?? "不定时"
        return "\(time) · \(draft.priority.label)"
    }

    // MARK: - Recent ideas

    private var recentIdeas: some View {
        VStack(alignment: .leading, spacing: 9) {
            SectionTitle(title: "最近的想法",
                         trailing: store.ideas.isEmpty ? nil : "\(store.ideas.count) 条")

            if store.ideas.isEmpty {
                GroupCard {
                    EmptyStateView(icon: "text.alignleft", message: "记录过的话会出现在这里")
                }
            } else {
                GroupCard {
                    ForEach(Array(store.latestIdeas.prefix(6).enumerated()), id: \.element.id) { index, idea in
                        VStack(spacing: 0) {
                            HStack(alignment: .top, spacing: 12) {
                                IconTile(color: idea.source == .voice ? Theme.indigo : Theme.blue,
                                         icon: idea.source == .voice ? "waveform" : "text.alignleft",
                                         size: 30, circle: true)

                                VStack(alignment: .leading, spacing: 3) {
                                    Text(idea.text)
                                        .font(Theme.font(15))
                                        .foregroundColor(Theme.label)
                                        .lineLimit(2)
                                    HStack(spacing: 8) {
                                        Text(Fmt.full(idea.createdAt))
                                            .font(Theme.font(12))
                                            .foregroundColor(Theme.label3)
                                        if idea.converted > 0 {
                                            Text("已生成 \(idea.converted) 个提醒")
                                                .font(Theme.font(12, .medium))
                                                .foregroundColor(Theme.blue)
                                        }
                                    }
                                }
                                Spacer(minLength: 0)
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                Haptics.soft()
                                text = idea.text
                                lastSource = idea.source
                                toast("已填入输入框", true)
                            }

                            if index < min(5, store.ideas.count - 1) {
                                CellDivider(inset: 58)
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: - Recording

    private var trimmedText: String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func toggleRecording() {
        if recorder.isRecording {
            endRecording()
        } else {
            beginRecording()
        }
    }

    private func beginRecording() {
        guard !recorder.isRecording, !isTranscribing else { return }
        withAnimation(.easeOut(duration: 0.18)) { showTools = false }
        guard settings.hasDashScope else {
            presentError(ASRError.missingKey)
            return
        }
        if recorder.start() {
            Haptics.soft()
        } else if let message = recorder.errorMessage {
            showMessage(message)
        }
    }

    private func endRecording() {
        guard recorder.isRecording else { return }
        let duration = recorder.duration
        let url = recorder.stop()
        guard let file = url else { return }
        guard duration >= 0.6 else {
            recorder.consumeFile(file)
            showMessage("说话时间太短了，再点一下多说一会儿")
            return
        }
        transcribe(file)
    }

    private func transcribe(_ url: URL) {
        isTranscribing = true
        let apiKey = settings.trimmedDashScopeKey
        let model = settings.resolvedASRModel
        let workspace = settings.resolvedWorkspace

        Task {
            do {
                let result = try await DashScopeASRService.transcribe(fileURL: url,
                                                                      apiKey: apiKey,
                                                                      model: model,
                                                                      workspaceId: workspace)
                await MainActor.run {
                    if self.text.isEmpty {
                        self.text = result
                    } else {
                        self.text += " " + result
                    }
                    self.lastSource = .voice
                    self.isTranscribing = false
                    Haptics.success()
                }
            } catch {
                await MainActor.run {
                    self.isTranscribing = false
                    self.presentError(error)
                }
            }
            recorder.consumeFile(url)
        }
    }

    // MARK: - AI

    private func parseText() {
        let content = trimmedText
        guard !content.isEmpty else { return }
        guard settings.hasDeepSeek else {
            presentError(AIServiceError.missingKey)
            return
        }
        isParsing = true
        let key = settings.trimmedDeepSeekKey
        let model = settings.resolvedModel

        Task {
            do {
                let result = try await DeepSeekService.parse(text: content, apiKey: key, model: model)
                await MainActor.run {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                        self.drafts = result
                    }
                    self.sessionIdeaId = nil
                    self.isParsing = false
                    Haptics.success()
                }
            } catch {
                await MainActor.run {
                    self.isParsing = false
                    self.presentError(error)
                }
            }
        }
    }

    private func addDraft(_ draft: AIDraft) {
        let task = draft.makeTask(defaultLead: settings.defaultLeadMinutes)
        store.add(task)

        if sessionIdeaId == nil {
            let idea = IdeaNote(text: trimmedText.isEmpty ? "AI 生成的提醒" : trimmedText,
                                source: lastSource,
                                converted: 1)
            store.addIdea(idea)
            sessionIdeaId = idea.id
        } else if let id = sessionIdeaId {
            store.markIdeaConverted(id, count: 1)
        }

        withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
            drafts.removeAll { $0.id == draft.id }
        }
        Haptics.success()
        toast("已加入提醒", true)
    }

    private func saveAsIdea() {
        guard !trimmedText.isEmpty else { return }
        store.addIdea(IdeaNote(text: trimmedText, source: lastSource, converted: 0))
        withAnimation {
            text = ""
            lastSource = .text
            sessionIdeaId = nil
        }
        Haptics.success()
        toast("已存为想法", true)
    }

    // MARK: - Feedback

    private func presentError(_ error: Error) {
        let message = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        showMessage(message)
        Haptics.warning()
    }

    private func showMessage(_ message: String) {
        alertMessage = message
        showAlert = true
    }
}
