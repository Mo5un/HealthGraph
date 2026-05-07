import SwiftUI

struct MembersView: View {
    @EnvironmentObject var appViewModel: AppViewModel
    @State private var showAddMember = false
    @State private var memberToDelete: FamilyMember?
    @State private var showDeleteAlert = false

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            List {
                ForEach(appViewModel.members) { member in
                    NavigationLink(destination: MemberDetailView(member: member)) {
                        MemberRow(member: member)
                    }
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        Button(role: .destructive) {
                            memberToDelete = member
                            showDeleteAlert = true
                        } label: {
                            Label("删除", systemImage: "trash.fill")
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("家庭成员")
            .overlay {
                if appViewModel.members.isEmpty {
                    VStack(spacing: 14) {
                        Image(systemName: "person.badge.plus")
                            .font(.system(size: 56))
                            .foregroundColor(.blue.opacity(0.4))
                        Text("还没有家庭成员")
                            .font(.title3.bold())
                        Text("点击右下角的按钮添加第一位家庭成员")
                            .font(.body)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 32)
                    }
                }
            }

            // FAB
            Button(action: { showAddMember = true }) {
                Image(systemName: "plus")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(width: 56, height: 56)
                    .background(Color.blue)
                    .clipShape(Circle())
                    .shadow(color: .blue.opacity(0.4), radius: 8, x: 0, y: 4)
            }
            .padding(.trailing, 20)
            .padding(.bottom, 24)
        }
        .sheet(isPresented: $showAddMember) {
            AddMemberView { member in
                appViewModel.saveMember(member)
            }
        }
        .alert("删除成员", isPresented: $showDeleteAlert, presenting: memberToDelete) { member in
            Button("删除", role: .destructive) {
                appViewModel.deleteMember(member)
            }
            Button("取消", role: .cancel) {}
        } message: { member in
            Text("确定要删除\(member.name)的档案吗？此操作不可撤销。")
        }
    }
}

struct MemberRow: View {
    let member: FamilyMember

    var body: some View {
        HStack(spacing: 14) {
            // Avatar
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: avatarColors,
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 52, height: 52)

                if let avatarData = member.avatarData, let uiImage = UIImage(data: avatarData) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 52, height: 52)
                        .clipShape(Circle())
                } else {
                    Text(String(member.name.prefix(1)))
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(.white)
                }
            }
            .overlay(
                Circle()
                    .stroke(Color(.systemBackground), lineWidth: 2)
            )

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(member.name)
                        .font(.system(size: 16, weight: .semibold))
                    if member.isMainAccount {
                        Text("主账户")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundColor(.blue)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.blue.opacity(0.12))
                            .cornerRadius(4)
                    }
                }

                HStack(spacing: 8) {
                    Label("\(member.age)岁", systemImage: "person.fill")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                    Text("·")
                        .foregroundColor(.secondary)
                    Text(member.gender.rawValue)
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                    if let bloodType = member.bloodType {
                        Text("·")
                            .foregroundColor(.secondary)
                        Text("血型\(bloodType.rawValue)")
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                    }
                }
            }

            Spacer()
        }
        .padding(.vertical, 6)
    }

    var avatarColors: [Color] {
        let colors: [[Color]] = [
            [.blue, .cyan],
            [.purple, .pink],
            [.green, .teal],
            [.orange, .yellow],
            [.red, .orange],
        ]
        let index = abs(member.name.hashValue) % colors.count
        return colors[index]
    }
}

#Preview {
    NavigationView {
        MembersView()
    }
    .environmentObject(AppViewModel())
}
