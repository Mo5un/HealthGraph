import SwiftUI

struct MemberDetailView: View {
    @EnvironmentObject var appViewModel: AppViewModel
    let member: FamilyMember
    @State private var showEditMember = false
    @State private var currentMember: FamilyMember

    init(member: FamilyMember) {
        self.member = member
        _currentMember = State(initialValue: member)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Profile header
                profileHeader

                // Stats cards
                statsRow

                // Info sections
                if !currentMember.allergyHistory.isEmpty {
                    infoSection(
                        title: "过敏史",
                        icon: "exclamationmark.triangle.fill",
                        color: .red,
                        content: currentMember.allergyHistory
                    )
                }

                if !currentMember.medicalHistory.isEmpty {
                    infoSection(
                        title: "既往病史",
                        icon: "heart.text.square.fill",
                        color: .orange,
                        content: currentMember.medicalHistory
                    )
                }

                if !currentMember.currentMedications.filter({ !$0.isEmpty }).isEmpty {
                    medicationsSection
                }

                if !currentMember.emergencyContact.isEmpty {
                    emergencyContactSection
                }

                if !currentMember.insuranceNumber.isEmpty {
                    infoSection(
                        title: "医保信息",
                        icon: "creditcard.fill",
                        color: .purple,
                        content: "医保编号：\(currentMember.insuranceNumber)"
                    )
                }

                Spacer(minLength: 20)
            }
            .padding(.horizontal, 16)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(currentMember.name)
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: { showEditMember = true }) {
                    Text("编辑")
                }
            }
        }
        .sheet(isPresented: $showEditMember) {
            AddMemberView(existingMember: currentMember) { updated in
                currentMember = updated
                appViewModel.saveMember(updated)
            }
        }
        .onAppear {
            if let updated = appViewModel.members.first(where: { $0.id == member.id }) {
                currentMember = updated
            }
        }
    }

    var profileHeader: some View {
        VStack(spacing: 16) {
            // Avatar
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

                if let avatarData = currentMember.avatarData,
                   let uiImage = UIImage(data: avatarData) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 90, height: 90)
                        .clipShape(Circle())
                } else {
                    Text(String(currentMember.name.prefix(1)))
                        .font(.system(size: 36, weight: .bold))
                        .foregroundColor(.white)
                }
            }
            .shadow(color: .blue.opacity(0.3), radius: 10, x: 0, y: 5)

            VStack(spacing: 6) {
                HStack(spacing: 8) {
                    Text(currentMember.name)
                        .font(.system(size: 22, weight: .bold))
                    if currentMember.isMainAccount {
                        Text("主账户")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(.blue)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(Color.blue.opacity(0.12))
                            .cornerRadius(5)
                    }
                }

                let formatter = DateFormatter()
                let _ = { formatter.dateFormat = "yyyy年MM月dd日" }()
                Text("\(formatter.string(from: currentMember.dateOfBirth)) · \(currentMember.gender.rawValue)")
                    .font(.system(size: 14))
                    .foregroundColor(.secondary)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.06), radius: 8, x: 0, y: 2)
    }

    var statsRow: some View {
        HStack(spacing: 12) {
            StatCard(
                title: "年龄",
                value: "\(currentMember.age)",
                unit: "岁",
                icon: "person.fill",
                color: .blue
            )
            if let height = currentMember.height {
                StatCard(
                    title: "身高",
                    value: "\(Int(height))",
                    unit: "cm",
                    icon: "ruler.fill",
                    color: .green
                )
            }
            if let weight = currentMember.weight {
                StatCard(
                    title: "体重",
                    value: String(format: "%.1f", weight),
                    unit: "kg",
                    icon: "scalemass.fill",
                    color: .orange
                )
            }
            if let bloodType = currentMember.bloodType {
                StatCard(
                    title: "血型",
                    value: bloodType.rawValue,
                    unit: "",
                    icon: "drop.fill",
                    color: .red
                )
            }
        }
    }

    func infoSection(title: String, icon: String, color: Color, content: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(title, systemImage: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(color)

            Text(content)
                .font(.system(size: 14))
                .foregroundColor(.primary)
                .lineSpacing(4)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.04), radius: 6, x: 0, y: 2)
    }

    var medicationsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("当前用药", systemImage: "pills.fill")
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(.purple)

            VStack(spacing: 6) {
                ForEach(
                    currentMember.currentMedications.filter { !$0.isEmpty },
                    id: \.self
                ) { med in
                    HStack(spacing: 8) {
                        Image(systemName: "circle.fill")
                            .font(.system(size: 6))
                            .foregroundColor(.purple)
                        Text(med)
                            .font(.system(size: 14))
                        Spacer()
                    }
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.04), radius: 6, x: 0, y: 2)
    }

    var emergencyContactSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("紧急联系人", systemImage: "phone.fill.badge.plus")
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(.red)

            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(currentMember.emergencyContact)
                        .font(.system(size: 14, weight: .medium))
                    if !currentMember.emergencyPhone.isEmpty {
                        Text(currentMember.emergencyPhone)
                            .font(.system(size: 13))
                            .foregroundColor(.secondary)
                    }
                }
                Spacer()
                if !currentMember.emergencyPhone.isEmpty {
                    Button(action: {
                        if let url = URL(string: "tel://\(currentMember.emergencyPhone)") {
                            UIApplication.shared.open(url)
                        }
                    }) {
                        Image(systemName: "phone.fill")
                            .foregroundColor(.green)
                            .padding(10)
                            .background(Color.green.opacity(0.12))
                            .clipShape(Circle())
                    }
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.04), radius: 6, x: 0, y: 2)
    }
}

struct StatCard: View {
    let title: String
    let value: String
    let unit: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 18))
                .foregroundColor(color)

            VStack(spacing: 1) {
                Text(value)
                    .font(.system(size: 18, weight: .bold))
                if !unit.isEmpty {
                    Text(unit)
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                }
            }

            Text(title)
                .font(.system(size: 11))
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(Color(.systemBackground))
        .cornerRadius(14)
        .shadow(color: .black.opacity(0.04), radius: 4, x: 0, y: 2)
    }
}

#Preview {
    NavigationView {
        MemberDetailView(member: FamilyMember(
            name: "张三",
            dateOfBirth: Calendar.current.date(byAdding: .year, value: -35, to: Date())!,
            gender: .male,
            height: 175,
            weight: 70,
            bloodType: .aPositive,
            emergencyContact: "李四",
            emergencyPhone: "13800138000",
            allergyHistory: "青霉素过敏",
            medicalHistory: "高血压（2019年确诊）",
            currentMedications: ["氨氯地平片 5mg"],
            insuranceNumber: "110101199001011234"
        ))
    }
    .environmentObject(AppViewModel())
}
