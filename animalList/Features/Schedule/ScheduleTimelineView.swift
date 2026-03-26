import SwiftUI

struct ScheduleTimelineView: View {
    @EnvironmentObject private var appState: AppState

    @State private var zoomLevel: Double = 2.0
    @State private var pinchBaseZoom: Double = 2.0
    @State private var date = Date()

    @State private var items: [ScheduleItem] = []
    @State private var localItems: [ScheduleItem] = MockData.schedule

    @State private var showingEditor = false
    @State private var editingItem: ScheduleItem?
    @State private var errorText: String?

    private var scale: TimelineScale { TimelineScale.fromZoom(zoomLevel) }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                headCard
                timelineCard

                if let errorText {
                    Text(errorText)
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 12)
                }
            }
            .padding(14)
        }
        .navigationTitle("日程时间轴")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showingEditor) {
            TaskEditorView(item: editingItem) { draft in
                save(draft)
            }
        }
        .task(id: "\(scale.rawValue)-\(date.timeIntervalSince1970)") {
            await loadTimeline()
        }
    }

    private var headCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                DatePicker("日期", selection: $date, displayedComponents: .date)
                    .labelsHidden()
                Spacer()
                Button {
                    editingItem = nil
                    showingEditor = true
                } label: {
                    Label("添加任务", systemImage: "plus")
                }
                .buttonStyle(.borderedProminent)
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("缩放级别")
                    Spacer()
                    Text(scaleText)
                        .foregroundStyle(.secondary)
                }
                .font(.subheadline)

                Slider(value: $zoomLevel, in: 0...2, step: 0.01)
            }
        }
        .padding(14)
        .background(cardBackground)
    }

    private var timelineCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("竖线流水式时间轴")
                .font(.headline)

            if filteredItems.isEmpty {
                Text("当前范围还没有任务，点击“添加任务”开始记录。")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 16)
            } else {
                ForEach(filteredItems) { item in
                    timelineRow(item)
                }
            }
        }
        .padding(14)
        .background(cardBackground)
        .gesture(
            MagnificationGesture()
                .onChanged { value in
                    let next = pinchBaseZoom + (value - 1.0)
                    zoomLevel = min(2.0, max(0.0, next))
                }
                .onEnded { _ in
                    pinchBaseZoom = zoomLevel
                }
        )
    }

    private var filteredItems: [ScheduleItem] {
        let source = (items.isEmpty ? localItems : items).sorted(by: { $0.startAt < $1.startAt })
        let calendar = Calendar.current
        return source.filter { item in
            switch scale {
            case .day:
                return calendar.isDate(item.startAt, inSameDayAs: date)
            case .month:
                let a = calendar.dateComponents([.year, .month], from: item.startAt)
                let b = calendar.dateComponents([.year, .month], from: date)
                return a.year == b.year && a.month == b.month
            case .year:
                let a = calendar.component(.year, from: item.startAt)
                let b = calendar.component(.year, from: date)
                return a == b
            }
        }
    }

    private var scaleText: String {
        switch scale {
        case .day: return "日视图（精细）"
        case .month: return "月视图（聚合）"
        case .year: return "年视图（总览）"
        }
    }

    private func timelineRow(_ item: ScheduleItem) -> some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(spacing: 0) {
                Circle()
                    .fill(item.isCompleted ? Color.gray : Color.blue)
                    .frame(width: 12, height: 12)
                Rectangle()
                    .fill(Color.gray.opacity(0.28))
                    .frame(width: 2, height: 58)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(item.timeLabel)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Text(item.title)
                    .font(.headline)
                    .strikethrough(item.isCompleted)

                if !item.note.isEmpty {
                    Text(item.note)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                HStack(spacing: 12) {
                    Button(item.isCompleted ? "取消完成" : "完成") {
                        toggleComplete(item)
                    }
                    .buttonStyle(.bordered)
                    .tint(item.isCompleted ? .orange : .green)

                    Button("编辑") {
                        editingItem = item
                        showingEditor = true
                    }
                    .buttonStyle(.bordered)

                    Button("删除", role: .destructive) {
                        delete(item)
                    }
                    .buttonStyle(.bordered)
                }
                .font(.caption)
                .padding(.top, 4)
            }

            Spacer(minLength: 0)
        }
        .padding(.vertical, 4)
    }

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: 18, style: .continuous)
            .fill(Color.white.opacity(0.92))
            .shadow(color: .black.opacity(0.06), radius: 10, x: 0, y: 3)
    }

    private func loadTimeline() async {
        guard let token = appState.accessToken else {
            items = []
            return
        }
        do {
            let client = BackendClient(baseURL: appState.backendBaseURL)
            items = try await client.scheduleTimeline(token: token, scale: scale, date: date)
            errorText = nil
        } catch {
            items = []
            errorText = "后端不可用，已显示本地数据。"
        }
    }

    private func save(_ draft: ScheduleItem) {
        Task {
            if var editing = editingItem {
                editing.title = draft.title
                editing.note = draft.note
                editing.startAt = draft.startAt
                editing.endAt = draft.endAt
                editing.isAllDay = draft.isAllDay
                await saveEdit(editing)
            } else {
                await saveCreate(draft)
            }
            await loadTimeline()
        }
    }

    private func saveCreate(_ draft: ScheduleItem) async {
        localItems.append(draft)
        guard let token = appState.accessToken else { return }
        do {
            let client = BackendClient(baseURL: appState.backendBaseURL)
            _ = try await client.createScheduleTask(token: token, item: draft)
            errorText = nil
        } catch {
            errorText = "任务创建失败（后端），已保留本地记录。"
        }
    }

    private func saveEdit(_ draft: ScheduleItem) async {
        if let index = localItems.firstIndex(where: { $0.id == draft.id }) {
            localItems[index] = draft
        }
        guard let token = appState.accessToken else { return }
        guard draft.serverId != nil else { return }
        do {
            let client = BackendClient(baseURL: appState.backendBaseURL)
            try await client.updateScheduleTask(token: token, item: draft)
            errorText = nil
        } catch {
            errorText = "任务更新失败（后端），已更新本地。"
        }
    }

    private func delete(_ item: ScheduleItem) {
        localItems.removeAll { $0.id == item.id }
        items.removeAll { $0.id == item.id }
        guard let token = appState.accessToken, let serverId = item.serverId else { return }
        Task {
            do {
                let client = BackendClient(baseURL: appState.backendBaseURL)
                try await client.deleteScheduleTask(token: token, serverId: serverId)
                errorText = nil
            } catch {
                errorText = "任务删除失败（后端）。"
            }
            await loadTimeline()
        }
    }

    private func toggleComplete(_ item: ScheduleItem) {
        if let index = localItems.firstIndex(where: { $0.id == item.id }) {
            localItems[index].isCompleted.toggle()
        }
        if let index = items.firstIndex(where: { $0.id == item.id }) {
            items[index].isCompleted.toggle()
        }
        guard let token = appState.accessToken, let serverId = item.serverId else { return }
        Task {
            do {
                let client = BackendClient(baseURL: appState.backendBaseURL)
                try await client.completeScheduleTask(token: token, serverId: serverId, completed: !item.isCompleted)
                errorText = nil
            } catch {
                errorText = "状态切换失败（后端）。"
            }
            await loadTimeline()
        }
    }
}

private struct TaskEditorView: View {
    @Environment(\.dismiss) private var dismiss

    let item: ScheduleItem?
    let onSave: (ScheduleItem) -> Void

    @State private var title: String
    @State private var note: String
    @State private var startAt: Date
    @State private var endAt: Date
    @State private var isAllDay: Bool
    @State private var hasEndAt: Bool

    init(item: ScheduleItem?, onSave: @escaping (ScheduleItem) -> Void) {
        self.item = item
        self.onSave = onSave

        let defaultStart = item?.startAt ?? Date()
        let defaultEnd = item?.endAt ?? Calendar.current.date(byAdding: .hour, value: 1, to: defaultStart) ?? defaultStart

        _title = State(initialValue: item?.title ?? "")
        _note = State(initialValue: item?.note ?? "")
        _startAt = State(initialValue: defaultStart)
        _endAt = State(initialValue: defaultEnd)
        _isAllDay = State(initialValue: item?.isAllDay ?? false)
        _hasEndAt = State(initialValue: item?.endAt != nil)
    }

    var body: some View {
        NavigationStack {
            Form {
                TextField("任务标题", text: $title)
                TextField("备注", text: $note, axis: .vertical)
                Toggle("全天", isOn: $isAllDay)
                DatePicker("开始时间", selection: $startAt)
                Toggle("设置结束时间", isOn: $hasEndAt)
                if hasEndAt {
                    DatePicker("结束时间", selection: $endAt)
                }
            }
            .navigationTitle(item == nil ? "添加任务" : "编辑任务")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        onSave(
                            ScheduleItem(
                                id: item?.id ?? UUID(),
                                serverId: item?.serverId,
                                title: title,
                                note: note,
                                startAt: startAt,
                                endAt: hasEndAt ? endAt : nil,
                                isAllDay: isAllDay,
                                isCompleted: item?.isCompleted ?? false
                            )
                        )
                        dismiss()
                    }
                    .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}

#Preview {
    NavigationStack { ScheduleTimelineView().environmentObject(AppState()) }
}
