import SwiftUI
#if os(iOS)
import PhotosUI
#endif

#if os(iOS)
import UIKit
typealias NativeImage = UIImage
#elseif os(macOS)
import AppKit
typealias NativeImage = NSImage
#endif

struct FunEntryView: View {
    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                modeCard(
                    title: "Color Walk",
                    subtitle: "先转动颜色转盘并暂停选中，再记录多组图文",
                    icon: "paintpalette.fill",
                    color: Color.orange
                ) {
                    ColorWalkView()
                }

                modeCard(
                    title: "动物取名",
                    subtitle: "无需前置动作，直接记录多组名称与图文描述",
                    icon: "pawprint.fill",
                    color: Color.green
                ) {
                    AnimalNamingView()
                }
            }
            .padding(14)
        }
        .navigationTitle("出门游玩")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func modeCard<Destination: View>(
        title: String,
        subtitle: String,
        icon: String,
        color: Color,
        @ViewBuilder destination: () -> Destination
    ) -> some View {
        NavigationLink {
            destination()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 20, weight: .semibold))
                    .frame(width: 42, height: 42)
                    .background(color.opacity(0.16), in: RoundedRectangle(cornerRadius: 10))
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.headline).foregroundStyle(.primary)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .foregroundStyle(.secondary)
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color.white.opacity(0.92))
                    .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)
            )
        }
        .buttonStyle(.plain)
    }
}

struct ColorWalkView: View {
    @EnvironmentObject private var appState: AppState

    @State private var selectedColor: String?
    @State private var sessionId: Int?
    @State private var records: [FunRecordItem] = []
    @State private var showRecordEditor = false
    @State private var editingRecord: FunRecordItem?

    @State private var wheelRotation = 0.0
    @State private var isSpinning = false

    private let colors = ["Red", "Blue", "Green", "Orange", "Yellow", "Brown"]
    private let wheelColors: [Color] = [.red, .blue, .green, .orange, .yellow, .brown]

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                wheelCard
                recordsCard
            }
            .padding(14)
        }
        .navigationTitle("Color Walk")
        .sheet(isPresented: $showRecordEditor) {
            FunRecordEditor(item: editingRecord) { title, note, imageData in
                saveRecord(title: title, note: note, imageData: imageData)
            }
        }
    }

    private var wheelCard: some View {
        VStack(spacing: 14) {
            Text("颜色转盘")
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)

            ZStack {
                ForEach(Array(wheelColors.enumerated()), id: \.offset) { index, color in
                    WheelSlice(startAngle: .degrees(Double(index) * 60), endAngle: .degrees(Double(index + 1) * 60))
                        .fill(color.opacity(0.88))
                }
                .frame(width: 210, height: 210)
                .rotationEffect(.degrees(wheelRotation))

                Circle()
                    .fill(Color.white.opacity(0.92))
                    .frame(width: 82, height: 82)
                    .overlay(
                        Text(selectedColor ?? "Spin")
                            .font(.caption.bold())
                            .multilineTextAlignment(.center)
                    )
            }

            TrianglePointer()
                .fill(Color.black.opacity(0.8))
                .frame(width: 22, height: 16)
                .offset(y: -122)

            HStack(spacing: 12) {
                Button(isSpinning ? "暂停" : "开始转动") {
                    if isSpinning {
                        stopSpinAndSelect()
                    } else {
                        startSpin()
                    }
                }
                .buttonStyle(.borderedProminent)

                Button("新增图文记录") {
                    editingRecord = nil
                    showRecordEditor = true
                }
                .buttonStyle(.bordered)
                .disabled(selectedColor == nil)
            }

            Text(selectedColor == nil ? "先转盘并暂停后，再记录今天活动。" : "当前选中颜色：\(selectedColor ?? "")")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(14)
        .background(cardBackground)
    }

    private var recordsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("今日活动记录")
                .font(.headline)

            if records.isEmpty {
                Text("还没有记录，点击“新增图文记录”添加。")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(records) { item in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text(item.nameOrTitle).font(.headline)
                            Spacer()
                            Menu {
                                Button("编辑") {
                                    editingRecord = item
                                    showRecordEditor = true
                                }
                                Button("删除", role: .destructive) {
                                    records.removeAll { $0.id == item.id }
                                }
                            } label: {
                                Image(systemName: "ellipsis.circle")
                            }
                            .buttonStyle(.plain)
                        }
                        Text(item.note)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        if let imageData = item.imageData {
                            NativeImageView(data: imageData)
                                .frame(height: 130)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                        }
                    }
                    .padding(12)
                    .background(Color.white.opacity(0.9), in: RoundedRectangle(cornerRadius: 12))
                }
            }
        }
        .padding(14)
        .background(cardBackground)
    }

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: 16, style: .continuous)
            .fill(Color.white.opacity(0.92))
            .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)
    }

    private func startSpin() {
        withAnimation(.linear(duration: 1.8).repeatForever(autoreverses: false)) {
            wheelRotation += 720
        }
        isSpinning = true
        selectedColor = nil
    }

    private func stopSpinAndSelect() {
        isSpinning = false
        let extra = Double.random(in: 60...360)
        withAnimation(.easeOut(duration: 0.7)) {
            wheelRotation += extra
        }

        let normalized = wheelRotation.truncatingRemainder(dividingBy: 360)
        let pointerAngle = (360 - normalized).truncatingRemainder(dividingBy: 360)
        let index = Int(pointerAngle / 60) % colors.count
        selectedColor = colors[index]
    }

    private func saveRecord(title: String, note: String, imageData: Data?) {
        if let editing = editingRecord, let idx = records.firstIndex(where: { $0.id == editing.id }) {
            records[idx].nameOrTitle = title
            records[idx].note = note
            records[idx].imageData = imageData
        } else {
            let newRecord = FunRecordItem(
                id: UUID(),
                nameOrTitle: title,
                note: note,
                color: selectedColor,
                createdAt: Date(),
                imageData: imageData
            )
            records.append(newRecord)
        }

        guard let token = appState.accessToken else { return }
        guard let selectedColor else { return }
        Task {
            do {
                let client = BackendClient(baseURL: appState.backendBaseURL)
                let sid: Int
                if let sessionId {
                    sid = sessionId
                } else {
                    let session = try await client.createFunSession(token: token, mode: "color_walk", color: selectedColor)
                    sid = session.id
                    self.sessionId = sid
                }
                try await client.createFunRecord(token: token, sessionId: sid, title: title, text: note)
            } catch {
                // Keep local records for offline fallback.
            }
        }
    }
}

struct AnimalNamingView: View {
    @EnvironmentObject private var appState: AppState

    @State private var sessionId: Int?
    @State private var records: [FunRecordItem] = []
    @State private var showEditor = false
    @State private var editingRecord: FunRecordItem?

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                HStack {
                    Text("动物取名记录")
                        .font(.title3.bold())
                    Spacer()
                    Button("新增") {
                        editingRecord = nil
                        showEditor = true
                    }
                    .buttonStyle(.borderedProminent)
                }

                if records.isEmpty {
                    Text("还没有记录，点击“新增”添加多组图文。")
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(14)
                        .background(cardBackground)
                } else {
                    ForEach(records) { item in
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text(item.nameOrTitle).font(.headline)
                                Spacer()
                                Menu {
                                    Button("编辑") {
                                        editingRecord = item
                                        showEditor = true
                                    }
                                    Button("删除", role: .destructive) {
                                        records.removeAll { $0.id == item.id }
                                    }
                                } label: {
                                    Image(systemName: "ellipsis.circle")
                                }
                                .buttonStyle(.plain)
                            }
                            Text(item.note)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            if let imageData = item.imageData {
                                NativeImageView(data: imageData)
                                    .frame(height: 130)
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                            }
                        }
                        .padding(12)
                        .background(cardBackground)
                    }
                }
            }
            .padding(14)
        }
        .navigationTitle("动物取名")
        .sheet(isPresented: $showEditor) {
            FunRecordEditor(item: editingRecord) { title, note, imageData in
                saveRecord(title: title, note: note, imageData: imageData)
            }
        }
    }

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: 16, style: .continuous)
            .fill(Color.white.opacity(0.92))
            .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)
    }

    private func saveRecord(title: String, note: String, imageData: Data?) {
        if let editing = editingRecord, let idx = records.firstIndex(where: { $0.id == editing.id }) {
            records[idx].nameOrTitle = title
            records[idx].note = note
            records[idx].imageData = imageData
        } else {
            let item = FunRecordItem(
                id: UUID(),
                nameOrTitle: title,
                note: note,
                color: nil,
                createdAt: Date(),
                imageData: imageData
            )
            records.append(item)
        }

        guard let token = appState.accessToken else { return }
        Task {
            do {
                let client = BackendClient(baseURL: appState.backendBaseURL)
                let sid: Int
                if let sessionId {
                    sid = sessionId
                } else {
                    let session = try await client.createFunSession(token: token, mode: "animal_naming", color: nil)
                    sid = session.id
                    self.sessionId = sid
                }
                try await client.createFunRecord(token: token, sessionId: sid, title: title, text: note)
            } catch {
                // Keep local records for offline fallback.
            }
        }
    }
}

private struct FunRecordEditor: View {
    @Environment(\.dismiss) private var dismiss

    let item: FunRecordItem?
    let onSave: (_ title: String, _ note: String, _ imageData: Data?) -> Void

    @State private var title: String
    @State private var note: String
    #if os(iOS)
    @State private var selectedItem: PhotosPickerItem?
    #endif
    @State private var imageData: Data?

    init(item: FunRecordItem?, onSave: @escaping (_ title: String, _ note: String, _ imageData: Data?) -> Void) {
        self.item = item
        self.onSave = onSave
        _title = State(initialValue: item?.nameOrTitle ?? "")
        _note = State(initialValue: item?.note ?? "")
        _imageData = State(initialValue: item?.imageData)
    }

    var body: some View {
        NavigationStack {
            Form {
                TextField("名称 / 标题", text: $title)
                TextField("描述", text: $note, axis: .vertical)

                #if os(iOS)
                PhotosPicker(selection: $selectedItem, matching: .images) {
                    Label("选择图片", systemImage: "photo")
                }
                #else
                Text("当前为 My Mac 运行环境，不启用选图。请在 iPhone 模拟器/真机使用图片功能。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                #endif

                if let imageData {
                    NativeImageView(data: imageData)
                        .frame(height: 170)
                }
            }
            .navigationTitle(item == nil ? "新增记录" : "编辑记录")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        onSave(title, note, imageData)
                        dismiss()
                    }
                    .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            #if os(iOS)
            .task(id: selectedItem) {
                if let data = try? await selectedItem?.loadTransferable(type: Data.self) {
                    imageData = data
                }
            }
            #endif
        }
    }
}

private struct NativeImageView: View {
    let data: Data

    var body: some View {
        #if os(iOS)
        if let image = UIImage(data: data) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
        } else {
            Color.gray.opacity(0.2)
        }
        #elseif os(macOS)
        if let image = NSImage(data: data) {
            Image(nsImage: image)
                .resizable()
                .scaledToFill()
        } else {
            Color.gray.opacity(0.2)
        }
        #endif
    }
}

private struct WheelSlice: Shape {
    let startAngle: Angle
    let endAngle: Angle

    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let radius = min(rect.width, rect.height) / 2
        var path = Path()
        path.move(to: center)
        path.addArc(
            center: center,
            radius: radius,
            startAngle: startAngle - .degrees(90),
            endAngle: endAngle - .degrees(90),
            clockwise: false
        )
        path.closeSubpath()
        return path
    }
}

private struct TrianglePointer: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

#Preview {
    NavigationStack { FunEntryView().environmentObject(AppState()) }
}
