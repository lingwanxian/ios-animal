import SwiftUI

struct LoginView: View {
    @EnvironmentObject private var appState: AppState
    @State private var code = "demo-code"
    @State private var errorMessage: String?
    @State private var isLoading = false

    var body: some View {
        VStack(spacing: 22) {
            Spacer(minLength: 30)

            Image(systemName: "pawprint.circle.fill")
                .font(.system(size: 68))
                .foregroundStyle(.orange)

            Text("Animal Life")
                .font(.system(size: 34, weight: .heavy, design: .rounded))

            Text("微信登录后开始日程、纪念日和出门游玩记录")
                .font(.subheadline)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 8)

            VStack(spacing: 12) {
                TextField("WeChat code", text: $code)
                    .textFieldStyle(.roundedBorder)

                if let errorMessage {
                    Text(errorMessage)
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }

            Spacer()

            Button(action: doLogin) {
                HStack(spacing: 10) {
                    Image(systemName: "message.fill")
                    Text(isLoading ? "登录中..." : "微信登录")
                        .fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .foregroundStyle(.white)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(Color(red: 0.16, green: 0.75, blue: 0.35))
                )
            }
            .disabled(isLoading)
        }
        .padding(24)
    }

    private func doLogin() {
        Task {
            isLoading = true
            defer { isLoading = false }
            do {
                let client = BackendClient(baseURL: appState.backendBaseURL)
                let response = try await client.login(code: code)
                appState.completeLogin(accessToken: response.accessToken)
                errorMessage = nil
            } catch {
                errorMessage = "后端暂不可用，已进入本地演示流程"
                appState.completeLogin()
            }
        }
    }
}

#Preview {
    LoginView()
        .environmentObject(AppState())
}
