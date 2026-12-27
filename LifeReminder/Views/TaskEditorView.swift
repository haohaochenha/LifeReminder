import SwiftUI
import UIKit
import PhotosUI

struct TaskEditorView: View {
    @State private var draft: TaskItem
    @State private var showDeleteConfirm = false

    private let isNew: Bool
    private let onSave: (TaskItem) -> Void
    private let onDelete: ((TaskItem) -> Void)?
    private let onClose: () -> Void

    private let leadOptions = [0, 5, 10, 15, 30, 60]
    private let leadColumns = [
        GridItem(.flexible(), spacing: 8),
        GridItem(.flexible(), spacing: 8),
        GridItem(.flexible(), spacing: 8)
    ]

    init(task: TaskItem?,
         onSave: @escaping (TaskItem) -> Void,
         onDelete: ((TaskItem) -> Void)?,
         onClose: @escaping () -> Void) {
        _draft = State(initialValue: task ?? TaskItem(title: "",
                                                      dueDate: Date().addingTimeInterval(3600),
                                                      leadMinutes: 10))
        isNew = (task == nil)
        self.onSave = onSave
        self.onDelete = onDelete
        self.onClose = onClose
    }

    var body: some View {
        VStack(spacing: 0) {
            SheetGrip()

            HStack {
                Button(action: onClose) {
                    Text("取消")
                        .font(Theme.font(17))
                        .foregroundColor(Theme.label2)
                }
                .frame(width: 64, alignment: .leading)

                Spacer()

                Text(isNew ? "新建提醒" : "编辑提醒")
                    .font(Theme.font(17, .semibold))
                    .foregroundColor(Theme.label)

                Spacer()

                EditorSaveButton(title: isNew ? "添加" : "保存",
                                 enabled: canSave,
                                 action: save)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 14)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    GroupCard(radius: 24, solid: true) {
                        HStack(spacing: 12) {
                            GlassGlyph(icon: "pencil", tint: Theme.blue, size: 34)
                            TextField("想做什么？", text: $draft.title)
                                .font(Theme.font(19, .medium))
                                .foregroundColor(Theme.label)
                                .accentColor(Theme.blue)
                        }
                        .padding(.horizontal, 16)
                        .frame(minHeight: 62)

                        CellDivider(inset: 16)

                        VStack(alignment: .leading, spacing: 12) {
                            HStack(spacing: 12) {
                                GlassGlyph(icon: "clock.fill", tint: Theme.orange, size: 34)
                                Text("时间")
                                    .font(Theme.font(17))
                                    .foregroundColor(Theme.label)
                                Spacer()
                                DatePicker("",
                                           selection: $draft.dueDate,
                                           displayedComponents: [.date, .hourAndMinute])
                                    .labelsHidden()
                                    .datePickerStyle(.compact)
                                    .accentColor(Theme.blue)
                            }

                            HStack(spacing: 8) {
                                quickTimeChip("1 小时后") { setQuickTime(0) }
                                quickTimeChip("今晚 20:00") { setQuickTime(1) }
                                quickTimeChip("明早 09:00") { setQuickTime(2) }
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)

                        CellDivider(inset: 16)

                        VStack(alignment: .leading, spacing: 12) {
                            HStack(spacing: 12) {
                                GlassGlyph(icon: "bell.badge.fill", tint: Theme.red, size: 34)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("提前提醒")
                                        .font(Theme.font(17))
                                        .foregroundColor(Theme.label)
                                    Text("到点前多久通知你")
                                        .font(Theme.font(12))
                                        .foregroundColor(Theme.label2)
                                }
                                Spacer(minLength: 8)
                                Text(leadLabel(draft.leadMinutes))
                                    .font(Theme.font(13, .semibold))
                                    .foregroundColor(Theme.blue)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(Capsule().fill(Theme.blue.opacity(0.11)))
                            }

                            LazyVGrid(columns: leadColumns, spacing: 8) {
                                ForEach(leadOptions, id: \.self) { minutes in
                                    leadChip(minutes)
                                }
                            }
                        }
                        .padding(16)
                    }

                    Text("重要程度")
                        .font(Theme.font(13, .semibold))
                        .foregroundColor(Theme.label2)
                        .padding(.leading, 6)

                    SegmentedControl(items: ["不急", "普通", "重要"], selection: priorityIndex)

                    if !isNew && onDelete != nil {
                        deleteBlock
                            .padding(.top, 4)
                    }

                    PrimaryButton(title: isNew ? "添加提醒" : "保存修改",
                                  icon: "checkmark.circle.fill",
                                  isLoading: false,
                                  enabled: canSave) {
                        save()
                    }
                    .padding(.top, 2)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 34)
            }
        }
    }

    // MARK: - 快捷时间

    private func quickTimeChip(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(Theme.font(12, .semibold))
                .foregroundColor(Theme.blue)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .frame(maxWidth: .infinity)
                .frame(height: 34)
                .background(
                    Capsule().fill(Theme.blue.opacity(0.09))
                )
                .overlay(
                    Capsule().strokeBorder(Theme.blue.opacity(0.18), lineWidth: 0.6)
                )
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel(title)
    }

    private func setQuickTime(_ kind: Int) {
        let cal = Calendar.current
        let now = Date()
        let target: Date
        switch kind {
        case 0:
            target = now.addingTimeInterval(3600)
        case 1:
            var comps = cal.dateComponents([.year, .month, .day], from: now)
            comps.hour = 20
            comps.minute = 0
            let today = cal.date(from: comps) ?? now.addingTimeInterval(3600)
            target = today > now ? today : (cal.date(byAdding: .day, value: 1, to: today) ?? today)
        default:
            var comps = cal.dateComponents([.year, .month, .day], from: now)
            comps.hour = 9
            comps.minute = 0
            let today = cal.date(from: comps) ?? now.addingTimeInterval(3600)
            target = today > now ? today : (cal.date(byAdding: .day, value: 1, to: today) ?? today)
        }
        Haptics.soft()
        withAnimation(.spring(response: 0.36, dampingFraction: 0.82)) {
            draft.dueDate = target
        }
    }

    // MARK: - 提前量

    private func leadChip(_ minutes: Int) -> some View {
        let selected = draft.leadMinutes == minutes
        return Button(action: {
            Haptics.tap()
            withAnimation(.spring(response: 0.34, dampingFraction: 0.8)) {
                draft.leadMinutes = minutes
            }
        }) {
            Text(minutes <= 0 ? "准时" : "\(minutes) 分")
                .font(Theme.font(13, selected ? .semibold : .medium))
                .foregroundColor(selected ? .white : Theme.label2)
                .frame(maxWidth: .infinity)
                .frame(height: 36)
                .background(
                    Group {
                        if selected {
                            Capsule().fill(
                                LinearGradient(colors: [Color(hex: 0x38BDF8), Color(hex: 0x2563EB)],
                                               startPoint: .topLeading,
                                               endPoint: .bottomTrailing)
                            )
                        } else {
                            Capsule().fill(Theme.fill)
                        }
                    }
                )
                .overlay(
                    Capsule().strokeBorder(Color.white.opacity(selected ? 0.45 : 0), lineWidth: 0.5)
                )
                .shadow(color: Color(hex: 0x2563EB).opacity(selected ? 0.25 : 0), radius: 6, x: 0, y: 3)
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel(minutes <= 0 ? "准时提醒" : "提前 \(minutes) 分钟")
    }

    // MARK: - 删除

    private var deleteBlock: some View {
        VStack(spacing: 10) {
            if showDeleteConfirm {
                HStack(spacing: 10) {
                    Button(action: {
                        Haptics.tap()
                        withAnimation(.spring(response: 0.34, dampingFraction: 0.84)) {
                            showDeleteConfirm = false
                        }
                    }) {
                        Text("先留着")
                            .font(Theme.font(16, .semibold))
                            .foregroundColor(Theme.label)
                            .frame(maxWidth: .infinity)
                            .frame(height: 48)
                            .background(Capsule().fill(Theme.fill))
                    }
                    .buttonStyle(PressableStyle())

                    Button(action: {
                        Haptics.warning()
                        onDelete?(draft)
                    }) {
                        HStack(spacing: 5) {
                            Image(systemName: "trash.fill")
                                .font(.system(size: 13, weight: .semibold))
                            Text("确认删除")
                                .font(Theme.font(16, .semibold))
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 48)
                        .background(Capsule().fill(Theme.red))
                    }
                    .buttonStyle(PressableStyle())
                }
                .transition(.opacity.combined(with: .scale(scale: 0.96, anchor: .top)))
            } else {
                Button(action: {
                    Haptics.warning()
                    withAnimation(.spring(response: 0.34, dampingFraction: 0.84)) {
                        showDeleteConfirm = true
                    }
                }) {
                    HStack(spacing: 6) {
                        Image(systemName: "trash")
                            .font(.system(size: 13, weight: .semibold))
                        Text("删除这个提醒")
                            .font(Theme.font(16))
                    }
                    .foregroundColor(Theme.red)
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .background(Capsule().fill(Theme.red.opacity(0.08)))
                    .overlay(Capsule().strokeBorder(Theme.red.opacity(0.18), lineWidth: 0.6))
                }
                .buttonStyle(PressableStyle())
                .transition(.opacity)
            }
        }
    }

    private var canSave: Bool {
        !draft.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var priorityIndex: Binding<Int> {
        Binding(get: {
            TaskPriority.allCases.firstIndex(of: draft.priority) ?? 1
        }, set: { index in
            let cases = TaskPriority.allCases
            if cases.indices.contains(index) {
                draft.priority = cases[index]
            }
        })
    }

    private func leadLabel(_ minutes: Int) -> String {
        minutes <= 0 ? "准时" : "提前 \(minutes) 分钟"
    }

    private func save() {
        guard canSave else { return }
        var task = draft
        task.title = task.title.trimmingCharacters(in: .whitespacesAndNewlines)
        task.leadMinutes = max(0, min(180, task.leadMinutes))
        Haptics.success()
        onSave(task)
    }
}

struct AnniversarySheet: View {
    private let existing: Anniversary?

    @State private var title: String
    @State private var date: Date
    @State private var repeatMode: AnniversaryRepeat
    @State private var remind: Bool
    @State private var pickedImage: UIImage?
    @State private var existingImage: UIImage?
    @State private var removeImage = false
    @State private var showPicker = false
    @State private var manualRepeat: Bool

    let onSave: (Anniversary) -> Void
    let onClose: () -> Void

    init(item: Anniversary? = nil,
         onSave: @escaping (Anniversary) -> Void,
         onClose: @escaping () -> Void) {
        self.existing = item
        _title = State(initialValue: item?.title ?? "")
        _date = State(initialValue: item?.date ?? Date())
        _repeatMode = State(initialValue: item?.repeatMode ?? .none)
        _remind = State(initialValue: item?.remind ?? true)
        _existingImage = State(initialValue: AnniversaryImageStore.load(item?.imageFile))
        _manualRepeat = State(initialValue: (item?.repeatMode ?? .none) != .none)
        self.onSave = onSave
        self.onClose = onClose
    }

    var body: some View {
        VStack(spacing: 0) {
            SheetGrip()

            HStack {
                Button(action: onClose) {
                    Text("取消")
                        .font(Theme.font(17))
                        .foregroundColor(Theme.label2)
                }
                .frame(width: 64, alignment: .leading)

                Spacer()

                Text(existing == nil ? "新建纪念日" : "编辑纪念日")
                    .font(Theme.font(17, .semibold))
                    .foregroundColor(Theme.label)

                Spacer()

                EditorSaveButton(title: existing == nil ? "添加" : "保存",
                                 enabled: canSave,
                                 action: save)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 14)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    GroupCard(radius: 24, solid: true) {
                        HStack(spacing: 12) {
                            GlassGlyph(icon: "heart.fill", tint: Theme.pink, size: 34)
                            TextField("纪念日名称，比如「在一起」", text: $title)
                                .font(Theme.font(19, .medium))
                                .foregroundColor(Theme.label)
                                .accentColor(Theme.blue)
                        }
                        .padding(.horizontal, 16)
                        .frame(minHeight: 62)

                        CellDivider(inset: 16)

                        photoRow

                        CellDivider(inset: 16)

                        HStack(spacing: 12) {
                            GlassGlyph(icon: "calendar", tint: Theme.orange, size: 34)
                            Text("日期")
                                .font(Theme.font(17))
                                .foregroundColor(Theme.label)
                            Spacer()
                            DatePicker("", selection: $date, displayedComponents: [.date])
                                .labelsHidden()
                                .datePickerStyle(.compact)
                                .accentColor(Theme.blue)
                        }
                        .padding(.horizontal, 16)
                        .frame(minHeight: 58)

                        CellDivider(inset: 16)

                        VStack(alignment: .leading, spacing: 12) {
                            HStack(spacing: 12) {
                                GlassGlyph(icon: "repeat", tint: Theme.indigo, size: 34)
                                Text("重复")
                                    .font(Theme.font(17))
                                    .foregroundColor(Theme.label)
                                Spacer()
                                if repeatMode != .none {
                                    Text("自动识别")
                                        .font(Theme.font(11, .medium))
                                        .foregroundColor(Theme.label3)
                                }
                            }
                            SegmentedControl(items: AnniversaryRepeat.allCases.map { $0.label },
                                             selection: repeatSelection)
                        }
                        .padding(16)

                        if repeatMode != .none {
                            CellDivider(inset: 16)

                            HStack(spacing: 12) {
                                GlassGlyph(icon: "bell.badge.fill", tint: Theme.red, size: 34)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("到时提醒")
                                        .font(Theme.font(17))
                                        .foregroundColor(Theme.label)
                                    Text("当天早上 9:00 通知")
                                        .font(Theme.font(12))
                                        .foregroundColor(Theme.label2)
                                }
                                Spacer(minLength: 8)
                                LiquidSwitch(isOn: $remind, label: "到时提醒")
                            }
                            .padding(.horizontal, 16)
                            .frame(minHeight: 66)
                        }
                    }

                    GFCaption(text: "会根据名称自动识别周年 / 每月 / 每周（比如「结婚纪念日」「房租」「周会」），识别后也可以手动修改。选过去的日期显示已经多久，选未来的日期显示倒计时。")
                        .padding(.leading, 6)

                    PrimaryButton(title: existing == nil ? "添加纪念日" : "保存纪念",
                                  icon: "checkmark.circle.fill",
                                  isLoading: false,
                                  enabled: canSave) {
                        save()
                    }
                    .padding(.top, 2)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 34)
            }
        }
        .sheet(isPresented: $showPicker) {
            PhotoPicker { image in
                pickedImage = image
                removeImage = false
                showPicker = false
            }
        }
        .onChange(of: title) { value in
            guard !manualRepeat else { return }
            let detected = Anniversary.detectRepeat(for: value)
            if detected != .none {
                withAnimation(.easeOut(duration: 0.2)) {
                    repeatMode = detected
                }
            }
        }
    }

    // MARK: - 封面图

    private var currentImage: UIImage? {
        if let pickedImage = pickedImage { return pickedImage }
        return removeImage ? nil : existingImage
    }

    private var photoRow: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Theme.fill)
                    .frame(width: 54, height: 54)

                if let image = currentImage {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 54, height: 54)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                } else {
                    Image(systemName: "photo")
                        .font(.system(size: 20, weight: .medium))
                        .foregroundColor(Theme.blue)
                }
            }
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.55), lineWidth: 0.6)
            )

            VStack(alignment: .leading, spacing: 2) {
                Text("封面图片")
                    .font(Theme.font(17))
                    .foregroundColor(Theme.label)
                Text(currentImage == nil ? "选一张照片显示在卡片上" : "轻点更换封面")
                    .font(Theme.font(12))
                    .foregroundColor(Theme.label2)
            }

            Spacer(minLength: 0)

            if currentImage != nil {
                Button(action: {
                    Haptics.tap()
                    pickedImage = nil
                    removeImage = true
                }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 20))
                        .foregroundColor(Theme.label3)
                }
                .buttonStyle(.plain)
            } else {
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(Theme.label3)
            }
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 72)
        .contentShape(Rectangle())
        .onTapGesture {
            Haptics.tap()
            showPicker = true
        }
    }

    private var repeatSelection: Binding<Int> {
        Binding(
            get: {
                AnniversaryRepeat.allCases.firstIndex(of: repeatMode) ?? 0
            },
            set: { index in
                manualRepeat = true
                repeatMode = AnniversaryRepeat.allCases[index]
            }
        )
    }

    private var canSave: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func save() {
        guard canSave else { return }
        var item = existing ?? Anniversary(title: "", date: date)
        item.title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        item.date = date
        item.repeatMode = repeatMode
        item.remind = remind

        if let image = pickedImage, let name = AnniversaryImageStore.save(image) {
            item.imageFile = name
        } else if removeImage {
            item.imageFile = nil
        }

        Haptics.success()
        onSave(item)
    }
}

// MARK: - 系统相册选图（PHPicker，不申请相册权限）

struct PhotoPicker: UIViewControllerRepresentable {
    var onPick: (UIImage) -> Void

    func makeUIViewController(context: Context) -> PHPickerViewController {
        var config = PHPickerConfiguration()
        config.filter = .images
        config.selectionLimit = 1
        let controller = PHPickerViewController(configuration: config)
        controller.delegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ uiViewController: PHPickerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(onPick: onPick)
    }

    final class Coordinator: NSObject, PHPickerViewControllerDelegate {
        let onPick: (UIImage) -> Void

        init(onPick: @escaping (UIImage) -> Void) {
            self.onPick = onPick
        }

        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            picker.dismiss(animated: true)
            guard let provider = results.first?.itemProvider,
                  provider.canLoadObject(ofClass: UIImage.self) else { return }

            provider.loadObject(ofClass: UIImage.self) { object, _ in
                guard let image = object as? UIImage else { return }
                DispatchQueue.main.async {
                    self.onPick(image)
                }
            }
        }
    }
}

private struct SheetGrip: View {
    var body: some View {
        Capsule()
            .fill(Theme.label3)
            .frame(width: 38, height: 5)
            .padding(.top, 8)
            .padding(.bottom, 12)
    }
}

/// 编辑弹层右上角的胶囊提交按钮：可提交时是流体渐变，不可提交时收起为浅灰底。
private struct EditorSaveButton: View {
    let title: String
    let enabled: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(Theme.font(15, .semibold))
                .foregroundColor(enabled ? .white : Theme.label3)
                .padding(.horizontal, 15)
                .frame(height: 34)
                .background(
                    Group {
                        if enabled {
                            Capsule().fill(
                                LinearGradient(colors: [Color(hex: 0x38BDF8), Color(hex: 0x2563EB)],
                                               startPoint: .topLeading,
                                               endPoint: .bottomTrailing)
                            )
                        } else {
                            Capsule().fill(Theme.fill)
                        }
                    }
                )
                .overlay(Capsule().strokeBorder(Color.white.opacity(enabled ? 0.42 : 0), lineWidth: 0.5))
                .shadow(color: Color(hex: 0x2563EB).opacity(enabled ? 0.28 : 0), radius: 8, x: 0, y: 4)
        }
        .buttonStyle(PressableStyle())
        .disabled(!enabled)
        .accessibilityLabel(title)
    }
}
