import SwiftUI

struct AnniversaryView: View {
    @EnvironmentObject private var appState: AppState

    @State private var items: [AnniversaryItem] = []
    @State private var localItems: [AnniversaryItem] = MockData.anniversaries
    @State private var showingEditor = false
    @State private var editingItem: AnniversaryItem?
    @State private var errorText: String?

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                HStack {
                    Text("纪念日倒计时")
                        .font(.title3.bold())
                    Spacer()
                    Button {
                        editingItem = nil
                        showingEditor = true
                    } label: {
                        Label("新增", systemImage: "plus")
                    }
                    .buttonStyle(.borderedProminent)
                }

                if displayedItems.isEmpty {
                    emptyCard
                } else {
                    ForEach(displayedItems) { item in
                        NavigationLink {
                            AnniversaryDetailView(anniversary: item)
                        } label: {
                            anniversaryRow(item)
                        }
                        .buttonStyle(.plain)
                    }
                }

                if let errorText {
                    Text(errorText)
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(14)
        }
        .navigationTitle("纪念日")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showingEditor) {
            AnniversaryEditorView(item: editingItem) { form in
                save(form)
            }
        }
        .task { await loadAnniversaries() }
    }

    private var displayedItems: [AnniversaryItem] {
        let source = items.isEmpty ? localItems : items
        return source.sorted(by: { $0.targetDate < $1.targetDate })
    }

    private var emptyCard: some View {
        Text("暂无纪念日，点击右上角“新增”创建。")
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(cardBackground)
    }

    private func anniversaryRow(_ item: AnniversaryItem) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(item.name)
                    .font(.headline)
                    .foregroundStyle(.primary)
                Spacer()
                Menu {
                    Button("编辑") {
                        editingItem = item
                        showingEditor = true
                    }
                    Button("删除", role: .destructive) {
                        delete(item)
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .font(.title3)
                }
                .buttonStyle(.plain)
            }

            Text(item.countdownText)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Text("点击进入纪念盒")
                .font(.caption)
                .foregroundStyle(.blue)
        }
        .padding(14)
        .background(cardBackground)
    }

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: 16, style: .continuous)
            .fill(Color.white.opacity(0.92))
            .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)
    }

    private func loadAnniversaries() async {
        guard let token = appState.accessToken else { return }
        do {
            let client = BackendClient(baseURL: appState.backendBaseURL)
            items = try await client.anniversaries(token: token)
            errorText = nil
        } catch {
            items = []
            errorText = "后端不可用，已显示本地数据。"
        }
    }

    private func save(_ form: AnniversaryEditorView.FormData) {
        Task {
            if let editing = editingItem {
                await update(editing, with: form)
            } else {
                await create(form)
            }
            await loadAnniversaries()
        }
    }

    private func create(_ form: AnniversaryEditorView.FormData) async {
        let fallback = AnniversaryItem(
            id: UUID(),
            serverId: Int.random(in: 10000...99999),
            name: form.name,
            targetDate: form.targetDate,
            type: form.type,
            note: form.note,
            remindRule: form.remindRule,
            countdownText: "本地数据"
        )
        localItems.append(fallback)

        guard let token = appState.accessToken else { return }
        do {
            let client = BackendClient(baseURL: appState.backendBaseURL)
            _ = try await client.createAnniversary(
                token: token,
                name: form.name,
                targetDate: form.targetDate,
                type: form.type,
                note: form.note,
                remindRule: form.remindRule
            )
            errorText = nil
        } catch {
            errorText = "纪念日创建失败（后端），已保留本地记录。"
        }
    }

    private func update(_ item: AnniversaryItem, with form: AnniversaryEditorView.FormData) async {
        if let idx = localItems.firstIndex(where: { $0.id == item.id }) {
            localItems[idx].name = form.name
            localItems[idx].targetDate = form.targetDate
            localItems[idx].type = form.type
            localItems[idx].note = form.note
            localItems[idx].remindRule = form.remindRule
        }
        guard let token = appState.accessToken else { return }
        do {
            var updated = item
            updated.name = form.name
            updated.targetDate = form.targetDate
            updated.type = form.type
            updated.note = form.note
            updated.remindRule = form.remindRule
            let client = BackendClient(baseURL: appState.backendBaseURL)
            try await client.updateAnniversary(token: token, item: updated)
            errorText = nil
        } catch {
            errorText = "纪念日更新失败（后端），已更新本地。"
        }
    }

    private func delete(_ item: AnniversaryItem) {
        localItems.removeAll { $0.id == item.id }
        items.removeAll { $0.id == item.id }
        guard let token = appState.accessToken else { return }
        Task {
            do {
                let client = BackendClient(baseURL: appState.backendBaseURL)
                try await client.deleteAnniversary(token: token, serverId: item.serverId)
                errorText = nil
            } catch {
                errorText = "纪念日删除失败（后端）。"
            }
            await loadAnniversaries()
        }
    }
}

private struct AnniversaryEditorView: View {
    struct FormData {
        var name: String
        var targetDate: Date
        var type: String
        var note: String
        var remindRule: String
    }

    @Environment(\.dismiss) private var dismiss
    let item: AnniversaryItem?
    let onSave: (FormData) -> Void

    @State private var name: String
    @State private var targetDate: Date
    @State private var type: String
    @State private var note: String
    @State private var remindRule: String

    init(item: AnniversaryItem?, onSave: @escaping (FormData) -> Void) {
        self.item = item
        self.onSave = onSave
        _name = State(initialValue: item?.name ?? "")
        _targetDate = State(initialValue: item?.targetDate ?? Date())
        _type = State(initialValue: item?.type ?? "")
        _note = State(initialValue: item?.note ?? "")
        _remindRule = State(initialValue: item?.remindRule ?? "before_1d")
    }

    var body: some View {
        NavigationStack {
            Form {
                TextField("名称", text: $name)
                DatePicker("目标日期", selection: $targetDate, displayedComponents: .date)
                TextField("分类", text: $type)
                TextField("备注", text: $note, axis: .vertical)
                TextField("提醒规则", text: $remindRule)
            }
            .navigationTitle(item == nil ? "新增纪念日" : "编辑纪念日")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        onSave(FormData(name: name, targetDate: targetDate, type: type, note: note, remindRule: remindRule))
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}

private struct AnniversaryDetailView: View {
    @EnvironmentObject private var appState: AppState
    let anniversary: AnniversaryItem

    @State private var prepItems: [PrepItem] = []
    @State private var showingEditor = false
    @State private var editingItem: PrepItem?

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                HStack {
                    Text("纪念盒")
                        .font(.title3.bold())
                    Spacer()
                    Button {
                        editingItem = nil
                        showingEditor = true
                    } label: {
                        Label("新增", systemImage: "plus")
                    }
                    .buttonStyle(.borderedProminent)
                }

                if prepItems.isEmpty {
                    Text("纪念盒为空，点击“新增”添加准备事项。")
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(14)
                        .background(cardBackground)
                } else {
                    ForEach(prepItems) { prep in
                        prepRow(prep)
                    }
                }
            }
            .padding(14)
        }
        .navigationTitle(anniversary.name)
        .sheet(isPresented: $showingEditor) {
            PrepEditorView(item: editingItem) { title, content in
                save(title: title, content: content)
            }
        }
        .task { await loadPrep() }
    }

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: 16, style: .continuous)
            .fill(Color.white.opacity(0.92))
            .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)
    }

    private func prepRow(_ prep: PrepItem) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(prep.title).font(.headline)
                Spacer()
                if prep.isDone {
                    Text("已完成")
                        .font(.caption)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.green.opacity(0.14), in: Capsule())
                }
            }
            Text(prep.content)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            HStack(spacing: 10) {
                Button(prep.isDone ? "取消完成" : "标记完成") { toggle(prep) }
                    .buttonStyle(.bordered)
                    .tint(prep.isDone ? .orange : .green)
                Button("编辑") {
                    editingItem = prep
                    showingEditor = true
                }
                .buttonStyle(.bordered)
                Button("删除", role: .destructive) { delete(prep) }
                    .buttonStyle(.bordered)
            }
            .font(.caption)
        }
        .padding(14)
        .background(cardBackground)
    }

    private func loadPrep() async {
        guard let token = appState.accessToken else { return }
        do {
            let client = BackendClient(baseURL: appState.backendBaseURL)
            prepItems = try await client.prepItems(token: token, anniversaryId: anniversary.serverId)
        } catch {
            prepItems = []
        }
    }

    private func save(title: String, content: String) {
        Task {
            guard let token = appState.accessToken else { return }
            do {
                let client = BackendClient(baseURL: appState.backendBaseURL)
                if let editing = editingItem {
                    var updated = editing
                    updated.title = title
                    updated.content = content
                    try await client.updatePrepItem(token: token, item: updated)
                } else {
                    _ = try await client.createPrepItem(token: token, anniversaryId: anniversary.serverId, title: title, content: content)
                }
            } catch {
                if editingItem == nil {
                    prepItems.append(
                        PrepItem(
                            id: UUID(),
                            serverId: Int.random(in: 90000...99999),
                            anniversaryServerId: anniversary.serverId,
                            title: title,
                            content: content,
                            status: "todo",
                            updatedAt: Date()
                        )
                    )
                }
            }
            await loadPrep()
        }
    }

    private func toggle(_ item: PrepItem) {
        Task {
            if let index = prepItems.firstIndex(where: { $0.id == item.id }) {
                prepItems[index].status = item.isDone ? "todo" : "done"
            }
            guard let token = appState.accessToken else { return }
            do {
                let client = BackendClient(baseURL: appState.backendBaseURL)
                try await client.patchPrepStatus(token: token, prepId: item.serverId, status: item.isDone ? "todo" : "done")
            } catch {
                // Keep optimistic local state.
            }
            await loadPrep()
        }
    }

    private func delete(_ item: PrepItem) {
        prepItems.removeAll { $0.id == item.id }
        Task {
            guard let token = appState.accessToken else { return }
            do {
                let client = BackendClient(baseURL: appState.backendBaseURL)
                try await client.deletePrepItem(token: token, prepId: item.serverId)
            } catch {
                // Ignore for local fallback.
            }
            await loadPrep()
        }
    }
}

private struct PrepEditorView: View {
    @Environment(\.dismiss) private var dismiss
    let item: PrepItem?
    let onSave: (String, String) -> Void

    @State private var title: String
    @State private var content: String

    init(item: PrepItem?, onSave: @escaping (String, String) -> Void) {
        self.item = item
        self.onSave = onSave
        _title = State(initialValue: item?.title ?? "")
        _content = State(initialValue: item?.content ?? "")
    }

    var body: some View {
        NavigationStack {
            Form {
                TextField("标题", text: $title)
                TextField("内容", text: $content, axis: .vertical)
            }
            .navigationTitle(item == nil ? "新增纪念盒条目" : "编辑纪念盒条目")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        onSave(title, content)
                        dismiss()
                    }
                    .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}

#Preview {
    NavigationStack { AnniversaryView().environmentObject(AppState()) }
}
