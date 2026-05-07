import SwiftUI
import LocalAuthentication

struct SettingsView: View {
    @EnvironmentObject var appViewModel: AppViewModel
    @State private var useBiometric = true
    @State private var notificationsEnabled = false
    @State private var showExportSuccess = false
    @State private var exportedData: Data?
    @State private var showShareSheet = false
    @State private var showLogoutAlert = false
    @State private var showDeleteAccountAlert = false
    @State private var showAbout = false
    @State private var showPrivacy = false

    var body: some View {
        List {
            // Account section
            Section {
                if let member = appViewModel.selectedMember {
                    HStack(spacing: 14) {
                        ZStack {
                            Circle()
                                .fill(
                                    LinearGradient(
                                        colors: [.blue, .cyan],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .frame(width: 56, height: 56)

                            if let avatarData = member.avatarData,
                               let uiImage = UIImage(data: avatarData) {
                                Image(uiImage: uiImage)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 56, height: 56)
                                    .clipShape(Circle())
                            } else {
                                Text(String(member.name.prefix(1)))
                                    .font(.system(size: 22, weight: .bold))
                                    .foregroundColor(.white)
                            }
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            Text(member.name)
                                .font(.system(size: 17, weight: .semibold))
                            Text("主账户 · \(member.age)岁")
                                .font(.system(size: 13))
                                .foregroundColor(.secondary)
                        }

                        Spacer()
                    }
                    .padding(.vertical, 6)
                }
            } header: {
                Text("账户信息")
            }

            // Security section
            Section {
                HStack {
                    Label(
                        "生物识别解锁",
                        systemImage: AuthService.shared.biometricIcon
                    )
                    Spacer()
                    Toggle("", isOn: $useBiometric)
                        .labelsHidden()
                }

                HStack {
                    Label("通知权限", systemImage: "bell.fill")
                    Spacer()
                    Button("检查权限") {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    }
                    .font(.system(size: 14))
                    .foregroundColor(.blue)
                }
            } header: {
                Text("账户安全")
            }

            // Data section
            Section {
                Button(action: exportData) {
                    HStack {
                        Label("导出健康数据", systemImage: "square.and.arrow.up.fill")
                            .foregroundColor(.primary)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                    }
                }

                Button(action: {}) {
                    HStack {
                        Label("iCloud 备份", systemImage: "icloud.fill")
                            .foregroundColor(.primary)
                        Spacer()
                        Text("即将上线")
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                    }
                }
                .disabled(true)
            } header: {
                Text("数据管理")
            }

            // About section
            Section {
                Button(action: { showAbout = true }) {
                    HStack {
                        Label("关于应用", systemImage: "info.circle.fill")
                            .foregroundColor(.primary)
                        Spacer()
                        Text("1.0.0")
                            .font(.system(size: 14))
                            .foregroundColor(.secondary)
                        Image(systemName: "chevron.right")
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                    }
                }

                Button(action: { showPrivacy = true }) {
                    HStack {
                        Label("隐私政策", systemImage: "hand.raised.fill")
                            .foregroundColor(.primary)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                    }
                }

                Link(destination: URL(string: "https://www.apple.com/cn/legal/privacy/")!) {
                    HStack {
                        Label("用户协议", systemImage: "doc.text.fill")
                        Spacer()
                        Image(systemName: "arrow.up.right.square")
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                    }
                }
            } header: {
                Text("关于")
            }

            // Logout
            Section {
                Button(action: { showLogoutAlert = true }) {
                    HStack {
                        Spacer()
                        Text("退出登录")
                            .foregroundColor(.red)
                        Spacer()
                    }
                }
            }

            // Delete account
            Section {
                Button(action: { showDeleteAccountAlert = true }) {
                    HStack {
                        Spacer()
                        Label("删除账号及所有数据", systemImage: "person.crop.circle.badge.minus")
                            .foregroundColor(.red)
                        Spacer()
                    }
                }
            } footer: {
                Text("将永久删除该账号的所有健康档案、指标和提醒，且无法恢复。")
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("设置")
        .sheet(isPresented: $showShareSheet) {
            if let data = exportedData {
                DataShareSheetView(data: data)
            }
        }
        .sheet(isPresented: $showAbout) {
            AboutView()
        }
        .sheet(isPresented: $showPrivacy) {
            PrivacyPolicyView()
        }
        .alert("导出成功", isPresented: $showExportSuccess) {
            Button("分享") { showShareSheet = true }
            Button("取消", role: .cancel) {}
        } message: {
            Text("健康数据已准备好，可以分享保存。")
        }
        .alert("退出登录", isPresented: $showLogoutAlert) {
            Button("退出", role: .destructive) {
                appViewModel.logout()
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("退出后需要重新进行生物认证才能访问健康数据。")
        }
        .alert("删除账号", isPresented: $showDeleteAccountAlert) {
            Button("确认删除", role: .destructive) {
                if let member = appViewModel.selectedMember {
                    appViewModel.deleteMember(member)
                }
            }
            Button("取消", role: .cancel) {}
        } message: {
            let name = appViewModel.selectedMember?.name ?? "该账号"
            Text("将永久删除\(name)的所有健康数据，包括档案、指标记录和提醒。此操作不可撤销。")
        }
    }

    func exportData() {
        if let data = PersistenceController.shared.exportAllData() {
            exportedData = data
            showExportSuccess = true
        }
    }
}

struct DataShareSheetView: UIViewControllerRepresentable {
    let data: Data

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent("健康数据备份.json")
        try? data.write(to: tempURL)
        return UIActivityViewController(activityItems: [tempURL], applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

struct AboutView: View {
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    VStack(spacing: 12) {
                        ZStack {
                            Circle()
                                .fill(
                                    LinearGradient(
                                        colors: [.blue, .cyan],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .frame(width: 90, height: 90)
                            Image(systemName: "heart.text.square.fill")
                                .font(.system(size: 44))
                                .foregroundColor(.white)
                        }
                        Text("健康档案管家")
                            .font(.system(size: 22, weight: .bold))
                        Text("版本 1.0.0")
                            .foregroundColor(.secondary)
                    }
                    .padding(.top, 20)

                    VStack(alignment: .leading, spacing: 12) {
                        Text("功能特色")
                            .font(.headline)
                            .padding(.horizontal)

                        VStack(spacing: 8) {
                            AboutFeatureRow(icon: "person.3.fill", title: "家庭成员管理", desc: "支持多成员档案，轻松管理全家健康数据")
                            AboutFeatureRow(icon: "doc.text.viewfinder", title: "智能OCR识别", desc: "拍照上传化验单，自动提取关键健康指标")
                            AboutFeatureRow(icon: "chart.xyaxis.line", title: "健康趋势图表", desc: "可视化展示健康指标变化趋势")
                            AboutFeatureRow(icon: "brain.head.profile", title: "AI健康助手", desc: "智能回答健康问题，提供专业建议")
                            AboutFeatureRow(icon: "lock.shield.fill", title: "隐私安全保护", desc: "数据本地存储，Face ID生物认证")
                        }
                    }
                    .padding(.bottom, 20)
                }
            }
            .navigationTitle("关于")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("关闭") { dismiss() }
                }
            }
        }
    }
}

struct AboutFeatureRow: View {
    let icon: String
    let title: String
    let desc: String

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundColor(.blue)
                .frame(width: 30)
                .padding(.top, 2)

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 15, weight: .medium))
                Text(desc)
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
            }
        }
        .padding(.horizontal)
    }
}

struct PrivacyPolicyView: View {
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("隐私政策")
                        .font(.title.bold())
                        .padding(.horizontal)
                        .padding(.top)

                    PrivacySection(
                        title: "数据存储",
                        content:
                            "您的所有健康数据仅存储在您的设备本地，不会上传至任何服务器或第三方平台。我们不收集、不存储、不分析您的个人健康信息。"
                    )

                    PrivacySection(
                        title: "生物认证",
                        content:
                            "应用使用Face ID/Touch ID进行身份验证，生物识别信息由iOS系统安全管理，我们的应用无法访问或存储您的生物识别数据。"
                    )

                    PrivacySection(
                        title: "相机和相册权限",
                        content: "仅在您主动操作时使用相机或访问相册，所选图片仅用于OCR识别和档案存储，不会在其他地方使用。"
                    )

                    PrivacySection(
                        title: "通知权限",
                        content: "通知权限仅用于发送您设置的健康提醒（如用药提醒、复诊提醒），我们不会发送任何营销或推广通知。"
                    )

                    PrivacySection(
                        title: "数据安全",
                        content: "应用采用iOS系统级文件加密保护您的健康数据，您可以随时在设置中导出或删除所有数据。"
                    )

                    Text("如有任何隐私问题，请联系我们的支持团队。")
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                        .padding(.horizontal)
                        .padding(.bottom)
                }
            }
            .navigationTitle("隐私政策")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("关闭") { dismiss() }
                }
            }
        }
    }
}

struct PrivacySection: View {
    let title: String
    let content: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 15, weight: .semibold))
                .padding(.horizontal)
            Text(content)
                .font(.system(size: 14))
                .foregroundColor(.secondary)
                .lineSpacing(4)
                .padding(.horizontal)
                .padding(.bottom, 4)
        }
    }
}

#Preview {
    NavigationView {
        SettingsView()
    }
    .environmentObject(AppViewModel())
}
