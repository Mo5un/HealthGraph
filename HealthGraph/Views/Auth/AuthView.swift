import SwiftUI

struct AuthView: View {
    @EnvironmentObject var appViewModel: AppViewModel
    @State private var authFailed = false
    @State private var isAnimating = false

    var body: some View {
        ZStack {
            // Background
            LinearGradient(
                colors: [
                    Color(red: 0.06, green: 0.11, blue: 0.24),
                    Color(red: 0.10, green: 0.18, blue: 0.38),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer()

                // App Icon
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.18, green: 0.53, blue: 0.92),
                                    Color(red: 0.37, green: 0.73, blue: 0.98),
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 110, height: 110)
                        .shadow(color: .blue.opacity(0.4), radius: 20, x: 0, y: 10)

                    Image(systemName: "heart.text.square.fill")
                        .font(.system(size: 52))
                        .foregroundColor(.white)
                        .scaleEffect(isAnimating ? 1.06 : 1.0)
                        .animation(
                            .easeInOut(duration: 2.0).repeatForever(autoreverses: true),
                            value: isAnimating
                        )
                }
                .onAppear { isAnimating = true }

                VStack(spacing: 8) {
                    Text("健康档案管家")
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                        .padding(.top, 24)

                    Text("请验证身份以访问健康数据")
                        .font(.system(size: 15))
                        .foregroundColor(.white.opacity(0.6))
                }

                // Member avatar (if available)
                if let member = appViewModel.members.first {
                    VStack(spacing: 12) {
                        ZStack {
                            Circle()
                                .fill(Color.white.opacity(0.15))
                                .frame(width: 80, height: 80)

                            if let avatarData = member.avatarData,
                               let uiImage = UIImage(data: avatarData) {
                                Image(uiImage: uiImage)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 80, height: 80)
                                    .clipShape(Circle())
                            } else {
                                Text(String(member.name.prefix(1)))
                                    .font(.system(size: 32, weight: .bold))
                                    .foregroundColor(.white)
                            }
                        }
                        .overlay(
                            Circle()
                                .stroke(Color.white.opacity(0.3), lineWidth: 2)
                        )

                        Text("欢迎回来，\(member.name)")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(.white.opacity(0.8))
                    }
                    .padding(.top, 36)
                }

                Spacer()

                // Auth button
                VStack(spacing: 20) {
                    if authFailed {
                        Text("验证失败，请重试")
                            .font(.system(size: 14))
                            .foregroundColor(.red.opacity(0.9))
                            .padding(.horizontal, 20)
                            .padding(.vertical, 8)
                            .background(Color.red.opacity(0.15))
                            .cornerRadius(10)
                    }

                    Button(action: authenticate) {
                        HStack(spacing: 12) {
                            Image(systemName: AuthService.shared.biometricIcon)
                                .font(.system(size: 22))
                            Text("使用\(AuthService.shared.biometricType)解锁")
                                .font(.system(size: 17, weight: .semibold))
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 56)
                        .background(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.18, green: 0.53, blue: 0.92),
                                    Color(red: 0.37, green: 0.73, blue: 0.98),
                                ],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .cornerRadius(28)
                        .shadow(color: .blue.opacity(0.4), radius: 12, x: 0, y: 6)
                    }
                    .padding(.horizontal, 40)

                    // Skip for simulator testing
                    Button(action: { appViewModel.isAuthenticated = true }) {
                        Text("跳过验证（仅测试）")
                            .font(.system(size: 13))
                            .foregroundColor(.white.opacity(0.35))
                    }
                }
                .padding(.bottom, 60)
            }
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                authenticate()
            }
        }
    }

    func authenticate() {
        authFailed = false
        appViewModel.authenticate()
        // If auth fails, show error
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            if !appViewModel.isAuthenticated {
                authFailed = true
            }
        }
    }
}

#Preview {
    AuthView()
        .environmentObject(AppViewModel())
}
