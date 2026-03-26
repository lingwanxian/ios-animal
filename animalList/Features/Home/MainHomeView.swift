import SwiftUI

struct MainHomeView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Text("我的小动物")
                    .font(.headline)
                    .foregroundStyle(.secondary)
                    .padding(.top, 14)

                animalCenter

                Spacer(minLength: 8)

                VStack(spacing: 12) {
                    moduleButton(title: "日程时间轴", subtitle: "竖线时间轴 + 缩放 + 任务增删改", icon: "calendar.badge.clock") {
                        ScheduleTimelineView()
                    }
                    moduleButton(title: "纪念日", subtitle: "倒计时 + 点击进入纪念盒", icon: "gift.fill") {
                        AnniversaryView()
                    }
                    moduleButton(title: "出门游玩", subtitle: "Color Walk / 动物取名", icon: "sparkles") {
                        FunEntryView()
                    }
                }
                .padding(.bottom, 8)

                Button("退出登录", role: .destructive) {
                    appState.logout()
                }
                .font(.footnote)
                .padding(.bottom, 8)
            }
            .padding(.horizontal, 18)
            .navigationTitle("主页")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var animalCenter: some View {
        VStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(Color.orange.opacity(0.14))
                    .frame(width: 190, height: 190)
                Circle()
                    .stroke(Color.orange.opacity(0.28), lineWidth: 2)
                    .frame(width: 210, height: 210)

                Image(systemName: appState.selectedAnimal?.symbol ?? "pawprint")
                    .font(.system(size: 96, weight: .medium))
                    .foregroundStyle(.orange)
            }

            Text(appState.selectedAnimal?.name ?? "未选择")
                .font(.system(size: 30, weight: .heavy, design: .rounded))

            Text("今天也一起认真生活")
                .foregroundStyle(.secondary)
        }
    }

    private func moduleButton<Destination: View>(
        title: String,
        subtitle: String,
        icon: String,
        @ViewBuilder destination: () -> Destination
    ) -> some View {
        NavigationLink {
            destination()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 20, weight: .semibold))
                    .frame(width: 42, height: 42)
                    .background(Color.white.opacity(0.75), in: RoundedRectangle(cornerRadius: 12))

                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.headline)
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
                    .fill(
                        LinearGradient(
                            colors: [Color.white.opacity(0.96), Color(red: 0.97, green: 0.98, blue: 1.0)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(Color.white.opacity(0.92), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    let state = AppState()
    state.selectedAnimal = MockData.animals.first
    state.route = .main
    state.isLoggedIn = true
    return MainHomeView().environmentObject(state)
}
