import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject var appViewModel: AppViewModel
    @State private var currentPage = 0
    @State private var notificationGranted = false

    var body: some View {
        ZStack {
            // Background gradient
            LinearGradient(
                colors: pageColors[currentPage],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            .animation(.easeInOut(duration: 0.5), value: currentPage)

            VStack(spacing: 0) {
                // Page indicator
                HStack(spacing: 8) {
                    ForEach(0..<3) { index in
                        Capsule()
                            .fill(index == currentPage ? Color.white : Color.white.opacity(0.4))
                            .frame(width: index == currentPage ? 24 : 8, height: 8)
                            .animation(.spring(), value: currentPage)
                    }
                }
                .padding(.top, 60)

                Spacer()

                // Page content
                TabView(selection: $currentPage) {
                    WelcomePage().tag(0)
                    FeaturesPage().tag(1)
                    PrivacyPage(notificationGranted: $notificationGranted).tag(2)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .frame(height: 500)

                Spacer()

                // Navigation buttons
                HStack(spacing: 16) {
                    if currentPage > 0 {
                        Button(action: { withAnimation { currentPage -= 1 } }) {
                            Text("上一步")
                                .font(.system(size: 16, weight: .medium))
                                .foregroundColor(.white.opacity(0.8))
                                .frame(width: 100, height: 50)
                                .background(Color.white.opacity(0.2))
                                .cornerRadius(25)
                        }
                    }

                    Button(action: {
                        if currentPage < 2 {
                            withAnimation { currentPage += 1 }
                        } else {
                            appViewModel.completeOnboarding()
                        }
                    }) {
                        Text(currentPage < 2 ? "下一步" : "开始使用")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundColor(pageColors[currentPage].first ?? .blue)
                            .frame(maxWidth: .infinity)
                            .frame(height: 54)
                            .background(Color.white)
                            .cornerRadius(27)
                            .shadow(color: .black.opacity(0.15), radius: 8, x: 0, y: 4)
                    }
                }
                .padding(.horizontal, 32)
                .padding(.bottom, 50)
            }
        }
    }

    var pageColors: [[Color]] {
        [
            [Color(red: 0.18, green: 0.53, blue: 0.92), Color(red: 0.37, green: 0.73, blue: 0.98)],
            [Color(red: 0.24, green: 0.71, blue: 0.67), Color(red: 0.18, green: 0.87, blue: 0.78)],
            [Color(red: 0.56, green: 0.28, blue: 0.91), Color(red: 0.78, green: 0.53, blue: 0.99)],
        ]
    }
}

struct WelcomePage: View {
    @State private var animating = false

    var body: some View {
        VStack(spacing: 32) {
            // App icon
            ZStack {
                Circle()
                    .fill(Color.white.opacity(0.2))
                    .frame(width: 130, height: 130)
                Circle()
                    .fill(Color.white.opacity(0.15))
                    .frame(width: 100, height: 100)
                Image(systemName: "heart.text.square.fill")
                    .font(.system(size: 56))
                    .foregroundColor(.white)
                    .scaleEffect(animating ? 1.05 : 1.0)
                    .animation(
                        .easeInOut(duration: 1.5).repeatForever(autoreverses: true),
                        value: animating
                    )
            }
            .onAppear { animating = true }

            VStack(spacing: 12) {
                Text("健康档案管家")
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .foregroundColor(.white)

                Text("一个App，守护全家健康")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundColor(.white.opacity(0.85))
                    .multilineTextAlignment(.center)

                Text("安全存储家人的健康档案\n智能分析健康趋势，科学管理健康")
                    .font(.system(size: 15))
                    .foregroundColor(.white.opacity(0.7))
                    .multilineTextAlignment(.center)
                    .lineSpacing(6)
                    .padding(.top, 8)
            }
        }
        .padding(32)
    }
}

struct FeaturesPage: View {
    let features: [(icon: String, title: String, desc: String)] = [
        ("folder.fill.badge.plus", "集中管理", "统一管理全家健康档案\n化验单、影像报告一站收录"),
        ("chart.xyaxis.line", "智能分析", "AI识别关键健康指标\n直观图表展示健康趋势"),
        ("bell.badge.fill", "便捷提醒", "用药提醒、喂养提醒\n复诊提醒，不再遗忘"),
        ("brain.head.profile", "AI问答", "智能健康助手随时解答\n专业健康知识触手可及"),
    ]

    var body: some View {
        VStack(spacing: 24) {
            Text("核心功能")
                .font(.system(size: 26, weight: .bold))
                .foregroundColor(.white)

            VStack(spacing: 16) {
                ForEach(Array(features.enumerated()), id: \.offset) { _, feature in
                    HStack(spacing: 16) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 14)
                                .fill(Color.white.opacity(0.2))
                                .frame(width: 52, height: 52)
                            Image(systemName: feature.icon)
                                .font(.system(size: 24))
                                .foregroundColor(.white)
                        }

                        VStack(alignment: .leading, spacing: 3) {
                            Text(feature.title)
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(.white)
                            Text(feature.desc)
                                .font(.system(size: 13))
                                .foregroundColor(.white.opacity(0.75))
                                .lineSpacing(3)
                        }

                        Spacer()
                    }
                    .padding(.horizontal, 24)
                }
            }
        }
    }
}

struct PrivacyPage: View {
    @Binding var notificationGranted: Bool
    @State private var hasRequestedPermission = false

    var body: some View {
        VStack(spacing: 28) {
            ZStack {
                Circle()
                    .fill(Color.white.opacity(0.2))
                    .frame(width: 100, height: 100)
                Image(systemName: "lock.shield.fill")
                    .font(.system(size: 48))
                    .foregroundColor(.white)
            }

            VStack(spacing: 10) {
                Text("隐私与安全承诺")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundColor(.white)

                Text("您的健康数据完全属于您")
                    .font(.system(size: 16))
                    .foregroundColor(.white.opacity(0.85))
            }

            VStack(spacing: 14) {
                PrivacyItem(icon: "internaldrive.fill", text: "数据存储在您的设备本地，不上传至任何服务器")
                PrivacyItem(icon: "faceid", text: "支持 Face ID / Touch ID 生物认证保护")
                PrivacyItem(icon: "lock.doc.fill", text: "AES-256 加密保护敏感数据")
                PrivacyItem(icon: "eye.slash.fill", text: "不追踪、不分析您的个人数据")
            }
            .padding(.horizontal, 16)

            // Notification permission button
            Button(action: requestNotificationPermission) {
                HStack(spacing: 8) {
                    Image(systemName: notificationGranted ? "checkmark.circle.fill" : "bell.badge.fill")
                    Text(notificationGranted ? "已开启通知提醒" : "开启提醒通知（推荐）")
                        .font(.system(size: 15, weight: .medium))
                }
                .foregroundColor(notificationGranted ? .white : Color.purple.opacity(0.9))
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .background(notificationGranted ? Color.white.opacity(0.3) : Color.white)
                .cornerRadius(20)
            }
        }
        .padding(.horizontal, 24)
    }

    func requestNotificationPermission() {
        NotificationService.shared.requestPermission { granted in
            notificationGranted = granted
        }
    }
}

struct PrivacyItem: View {
    let icon: String
    let text: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 18))
                .foregroundColor(.white)
                .frame(width: 28)
            Text(text)
                .font(.system(size: 14))
                .foregroundColor(.white.opacity(0.85))
                .lineSpacing(3)
            Spacer()
        }
    }
}

#Preview {
    OnboardingView()
        .environmentObject(AppViewModel())
}
