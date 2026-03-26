import SwiftUI

struct AnimalSelectionView: View {
    @EnvironmentObject private var appState: AppState

    @State private var selectedIndex = 0
    @State private var animals = MockData.animals
    @State private var isLoading = false

    var body: some View {
        VStack(spacing: 20) {
            Text("选择一只要养育的动物")
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .padding(.top, 22)

            Text("左右滑动卡片，点击下方按钮确认")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            GeometryReader { proxy in
                let cardWidth = min(proxy.size.width * 0.72, 290)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 16) {
                        ForEach(Array(animals.enumerated()), id: \.element.id) { index, animal in
                            animalCard(animal, isSelected: selectedIndex == index)
                                .frame(width: cardWidth)
                                .onTapGesture {
                                    withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                                        selectedIndex = index
                                    }
                                }
                        }
                    }
                    .padding(.horizontal, max((proxy.size.width - cardWidth) / 2, 12))
                    .padding(.vertical, 6)
                }
            }
            .frame(height: 360)

            Button(isLoading ? "保存中..." : "开始养育这只动物") {
                doSelectAnimal()
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(isLoading || animals.isEmpty)

            Spacer()
        }
        .padding(.horizontal, 20)
        .task { await loadAnimals() }
    }

    private func animalCard(_ animal: Animal, isSelected: Bool) -> some View {
        VStack(spacing: 12) {
            Spacer(minLength: 20)
            Image(systemName: animal.symbol)
                .font(.system(size: 84))
                .foregroundStyle(isSelected ? .orange : .blue)
            Text(animal.name)
                .font(.system(size: 24, weight: .bold, design: .rounded))
            Text(isSelected ? "已选择" : "点击卡片可选择")
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer()
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(Color.white.opacity(isSelected ? 0.95 : 0.82))
                .overlay(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .stroke(isSelected ? Color.orange : Color.clear, lineWidth: 2)
                )
                .shadow(color: .black.opacity(0.08), radius: 12, x: 0, y: 8)
        )
        .scaleEffect(isSelected ? 1 : 0.95)
        .animation(.spring(response: 0.25, dampingFraction: 0.8), value: isSelected)
    }

    private func loadAnimals() async {
        guard let token = appState.accessToken else { return }
        do {
            let client = BackendClient(baseURL: appState.backendBaseURL)
            let fetched = try await client.animals(token: token)
            if !fetched.isEmpty {
                animals = fetched
            }
        } catch {
            // Fallback to local mock list for MVP offline demo.
        }
    }

    private func doSelectAnimal() {
        guard !animals.isEmpty else { return }
        let current = animals[selectedIndex]

        guard let token = appState.accessToken else {
            appState.selectAnimal(current)
            return
        }

        Task {
            isLoading = true
            defer { isLoading = false }
            do {
                let client = BackendClient(baseURL: appState.backendBaseURL)
                try await client.selectAnimal(token: token, animalId: current.serverId ?? (selectedIndex + 1))
            } catch {
                // Keep local flow usable if backend is unavailable.
            }
            appState.selectAnimal(current)
        }
    }
}

#Preview {
    AnimalSelectionView()
        .environmentObject(AppState())
}
