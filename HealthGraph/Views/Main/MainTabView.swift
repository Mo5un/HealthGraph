import SwiftUI

struct MainTabView: View {
    @EnvironmentObject var appViewModel: AppViewModel
    @State private var selectedTab = 0

    var body: some View {
        Group {
            if let memberId = appViewModel.selectedMemberId {
                TabView(selection: $selectedTab) {
                    DashboardView()
                        .tabItem {
                            Label("首页", systemImage: "house.fill")
                        }
                        .tag(0)

                    RecordsView(memberId: memberId)
                        .id(memberId)
                        .tabItem {
                            Label("档案", systemImage: "doc.text.fill")
                        }
                        .tag(1)

                    MetricsView(memberId: memberId)
                        .id(memberId)
                        .tabItem {
                            Label("指标", systemImage: "chart.xyaxis.line")
                        }
                        .tag(2)

                    AIChatView(memberId: memberId)
                        .id(memberId)
                        .tabItem {
                            Label("AI问答", systemImage: "bubble.left.and.bubble.right.fill")
                        }
                        .tag(3)

                    MoreView()
                        .tabItem {
                            Label("更多", systemImage: "ellipsis.circle.fill")
                        }
                        .tag(4)
                }
                .tint(.blue)
            } else {
                NoMemberView()
            }
        }
    }
}

struct NoMemberView: View {
    @EnvironmentObject var appViewModel: AppViewModel
    @State private var showAddMember = false

    var body: some View {
        NavigationView {
            VStack(spacing: 24) {
                Image(systemName: "person.badge.plus")
                    .font(.system(size: 72))
                    .foregroundColor(.blue.opacity(0.7))

                VStack(spacing: 8) {
                    Text("还没有家庭成员")
                        .font(.title2.bold())
                    Text("请先添加家庭成员来开始使用健康档案管家")
                        .font(.body)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }

                Button(action: { showAddMember = true }) {
                    Label("添加第一位成员", systemImage: "plus.circle.fill")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 32)
                        .padding(.vertical, 14)
                        .background(Color.blue)
                        .cornerRadius(25)
                }
            }
            .navigationTitle("健康档案管家")
            .sheet(isPresented: $showAddMember) {
                AddMemberView { member in
                    appViewModel.saveMember(member)
                }
            }
        }
    }
}

struct MoreView: View {
    @EnvironmentObject var appViewModel: AppViewModel

    var body: some View {
        NavigationView {
            List {
                Section("功能") {
                    NavigationLink(destination: MembersView()) {
                        Label("家庭成员管理", systemImage: "person.3.fill")
                    }
                    if let memberId = appViewModel.selectedMemberId {
                        NavigationLink(destination: RemindersView(memberId: memberId).id(memberId)) {
                            Label(
                                appViewModel.selectedMember.map { "\($0.name)的待办" } ?? "待办事项",
                                systemImage: "bell.fill"
                            )
                        }
                        NavigationLink(destination: ReportsView(memberId: memberId)) {
                            Label("健康报告", systemImage: "doc.richtext.fill")
                        }
                    }
                }

                Section("设置") {
                    NavigationLink(destination: SettingsView()) {
                        Label("应用设置", systemImage: "gearshape.fill")
                    }
                }
            }
            .navigationTitle("更多")
        }
    }
}

#Preview {
    MainTabView()
        .environmentObject(AppViewModel())
}
