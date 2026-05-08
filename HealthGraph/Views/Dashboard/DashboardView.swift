import SwiftUI

struct DashboardView: View {
    @EnvironmentObject var appViewModel: AppViewModel
    @State private var metricsVM: MetricsViewModel?
    @State private var recordsVM: RecordsViewModel?
    @State private var remindersVM: RemindersViewModel?
    @State private var showAddRecord = false
    @State private var showAddMetric = false
    @State private var showAddReminder = false

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    // Header with greeting and member selector
                    headerSection

                    // Today's health summary
                    if let vm = metricsVM {
                        healthSummaryCard(vm: vm)
                    }

                    // Latest records
                    if let vm = recordsVM {
                        latestRecordsSection(vm: vm)
                    }

                    // Upcoming reminders
                    if let vm = remindersVM {
                        remindersSection(vm: vm)
                    }

                    // Quick actions
                    quickActionsSection

                    Spacer(minLength: 20)
                }
                .padding(.horizontal, 16)
            }
            .background(Color(.systemGroupedBackground))
            .navigationBarHidden(true)
            .onAppear { loadViewModels() }
            .onChange(of: appViewModel.selectedMemberId) { _ in loadViewModels() }
            .sheet(isPresented: $showAddRecord) {
                if let memberId = appViewModel.selectedMemberId {
                    AddRecordView(memberId: memberId) { record in
                        recordsVM?.saveRecord(record)
                    }
                }
            }
            .sheet(isPresented: $showAddMetric) {
                if let memberId = appViewModel.selectedMemberId {
                    AddMetricView(memberId: memberId) { metric in
                        metricsVM?.saveMetric(metric)
                    }
                }
            }
            .sheet(isPresented: $showAddReminder) {
                if let memberId = appViewModel.selectedMemberId {
                    AddReminderView(memberId: memberId) { reminder in
                        remindersVM?.saveReminder(reminder)
                    }
                }
            }
        }
    }

    var headerSection: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(greetingText)
                        .font(.system(size: 14))
                        .foregroundColor(.secondary)
                    Text("健康档案管家")
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)
                }
                Spacer()
                Image(systemName: "heart.text.square.fill")
                    .font(.system(size: 32))
                    .foregroundColor(.blue)
            }

            // Member selector
            if !appViewModel.members.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(appViewModel.members) { member in
                            MemberChip(
                                member: member,
                                isSelected: member.id == appViewModel.selectedMemberId
                            )
                            .onTapGesture { appViewModel.selectMember(member) }
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .padding(.top, 16)
    }

    func healthSummaryCard(vm: MetricsViewModel) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("今日健康摘要", systemImage: "heart.fill")
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(.primary)

            if vm.last7DaysSummary.isEmpty {
                HStack {
                    Spacer()
                    VStack(spacing: 8) {
                        Image(systemName: "chart.xyaxis.line")
                            .font(.system(size: 32))
                            .foregroundColor(.blue.opacity(0.5))
                        Text("还没有健康指标记录")
                            .font(.system(size: 14))
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 12)
                    Spacer()
                }
            } else {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    ForEach(vm.last7DaysSummary.prefix(4), id: \.type) { summary in
                        MetricSummaryCard(summary: summary)
                    }
                }
            }
        }
        .padding(16)
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.06), radius: 8, x: 0, y: 2)
    }

    func latestRecordsSection(vm: RecordsViewModel) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("最新档案", systemImage: "doc.text.fill")
                    .font(.system(size: 16, weight: .semibold))
                Spacer()
            }

            if vm.records.isEmpty {
                HStack {
                    Spacer()
                    VStack(spacing: 8) {
                        Image(systemName: "doc.badge.plus")
                            .font(.system(size: 32))
                            .foregroundColor(.blue.opacity(0.5))
                        Text("还没有健康档案")
                            .font(.system(size: 14))
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 12)
                    Spacer()
                }
            } else {
                VStack(spacing: 8) {
                    ForEach(vm.records.prefix(3)) { record in
                        RecordRowMini(record: record)
                    }
                }
            }
        }
        .padding(16)
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.06), radius: 8, x: 0, y: 2)
    }

    func remindersSection(vm: RemindersViewModel) -> some View {
        let todayItems = (vm.todayPendingReminders + vm.todayCompletedReminders)
            .sorted { $0.time < $1.time }

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("待办提醒", systemImage: "bell.fill")
                    .font(.system(size: 16, weight: .semibold))
                Spacer()
                if !todayItems.isEmpty {
                    let done = vm.todayCompletedReminders.count
                    let total = todayItems.count
                    Text("\(done)/\(total)")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(done == total ? .green : .secondary)
                }
            }

            if todayItems.isEmpty {
                HStack {
                    Spacer()
                    VStack(spacing: 8) {
                        Image(systemName: "checkmark.circle")
                            .font(.system(size: 32))
                            .foregroundColor(.orange.opacity(0.4))
                        Text("今日暂无待办")
                            .font(.system(size: 14))
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 12)
                    Spacer()
                }
            } else {
                VStack(spacing: 4) {
                    ForEach(todayItems) { reminder in
                        CheckableReminderRowMini(
                            reminder: reminder,
                            isCompleted: reminder.isCompletedToday
                        ) {
                            withAnimation(.spring(response: 0.35)) {
                                vm.markCompleted(reminder)
                            }
                        }
                        if reminder.id != todayItems.last?.id {
                            Divider().padding(.leading, 68)
                        }
                    }
                }
            }
        }
        .padding(16)
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.06), radius: 8, x: 0, y: 2)
    }

    var quickActionsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("快速操作")
                .font(.system(size: 16, weight: .semibold))

            HStack(spacing: 12) {
                QuickActionButton(icon: "doc.badge.plus", title: "添加档案", color: .blue) {
                    showAddRecord = true
                }
                QuickActionButton(icon: "chart.line.uptrend.xyaxis", title: "记录指标", color: .green) {
                    showAddMetric = true
                }
                QuickActionButton(icon: "bell.badge.fill", title: "设置提醒", color: .orange) {
                    showAddReminder = true
                }
            }
        }
    }

    var greetingText: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12: return "早上好"
        case 12..<14: return "中午好"
        case 14..<18: return "下午好"
        case 18..<22: return "晚上好"
        default: return "你好"
        }
    }

    func loadViewModels() {
        guard let memberId = appViewModel.selectedMemberId else { return }
        metricsVM = MetricsViewModel(memberId: memberId)
        recordsVM = RecordsViewModel(memberId: memberId)
        remindersVM = RemindersViewModel(memberId: memberId)
    }
}

struct MemberChip: View {
    let member: FamilyMember
    let isSelected: Bool

    var body: some View {
        HStack(spacing: 8) {
            if let avatarData = member.avatarData, let uiImage = UIImage(data: avatarData) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 28, height: 28)
                    .clipShape(Circle())
            } else {
                ZStack {
                    Circle()
                        .fill(isSelected ? Color.white.opacity(0.3) : Color.blue.opacity(0.15))
                        .frame(width: 28, height: 28)
                    Text(String(member.name.prefix(1)))
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(isSelected ? .white : .blue)
                }
            }

            Text(member.name)
                .font(.system(size: 14, weight: isSelected ? .semibold : .regular))
                .foregroundColor(isSelected ? .white : .primary)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(isSelected ? Color.blue : Color(.systemBackground))
        .cornerRadius(20)
        .shadow(color: isSelected ? .blue.opacity(0.3) : .black.opacity(0.05), radius: 4, x: 0, y: 2)
        .animation(.spring(response: 0.3), value: isSelected)
    }
}

struct MetricSummaryCard: View {
    let summary: (type: HealthMetric.MetricType, latest: HealthMetric, count: Int)

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Image(systemName: summary.type.icon)
                    .font(.system(size: 14))
                    .foregroundColor(summary.type.chartColor)
                Text(summary.type.rawValue)
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
                Spacer()
                if summary.latest.isAbnormal {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 11))
                        .foregroundColor(.orange)
                }
            }

            Text(summary.latest.displayValue)
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(summary.latest.isAbnormal ? .orange : .primary)

            Text(summary.latest.unit)
                .font(.system(size: 11))
                .foregroundColor(.secondary)
        }
        .padding(12)
        .background(Color(.systemGroupedBackground))
        .cornerRadius(12)
    }
}

struct RecordRowMini: View {
    let record: HealthRecord

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(Color.blue.opacity(0.12))
                    .frame(width: 40, height: 40)
                Image(systemName: record.recordType.icon)
                    .font(.system(size: 18))
                    .foregroundColor(.blue)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(record.title)
                    .font(.system(size: 14, weight: .medium))
                    .lineLimit(1)
                HStack(spacing: 4) {
                    Text(record.recordType.rawValue)
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                    if !record.hospital.isEmpty {
                        Text("·")
                            .foregroundColor(.secondary)
                        Text(record.hospital)
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                    }
                }
            }

            Spacer()

            Text(record.date, style: .date)
                .font(.system(size: 11))
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 4)
    }
}

struct ReminderRowMini: View {
    let reminder: ReminderItem

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(Color.orange.opacity(0.12))
                    .frame(width: 40, height: 40)
                Image(systemName: reminder.type.icon)
                    .font(.system(size: 18))
                    .foregroundColor(.orange)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(reminder.title)
                    .font(.system(size: 14, weight: .medium))
                    .lineLimit(1)
                Text(reminder.repeatFrequency.rawValue)
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
            }

            Spacer()

            Text(reminder.time, style: .time)
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(reminder.isActive ? .blue : .secondary)
        }
        .padding(.vertical, 4)
    }
}

struct CheckableReminderRowMini: View {
    let reminder: ReminderItem
    let isCompleted: Bool
    let onComplete: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Button(action: onComplete) {
                Image(systemName: isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 24))
                    .foregroundColor(isCompleted ? .green : .orange)
                    .animation(.spring(response: 0.3), value: isCompleted)
            }
            .buttonStyle(PlainButtonStyle())
            .disabled(isCompleted)

            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill((isCompleted ? Color.green : Color.orange).opacity(0.12))
                    .frame(width: 36, height: 36)
                Image(systemName: reminder.type.icon)
                    .font(.system(size: 16))
                    .foregroundColor(isCompleted ? .green : .orange)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(reminder.title)
                    .font(.system(size: 14, weight: .medium))
                    .strikethrough(isCompleted, color: .secondary)
                    .foregroundColor(isCompleted ? .secondary : .primary)
                    .lineLimit(1)
                Text(reminder.time, style: .time)
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
            }

            Spacer()
        }
        .padding(.vertical, 6)
        .contentShape(Rectangle())
    }
}

struct QuickActionButton: View {
    let icon: String
    let title: String
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14)
                        .fill(color.opacity(0.12))
                        .frame(width: 52, height: 52)
                    Image(systemName: icon)
                        .font(.system(size: 24))
                        .foregroundColor(color)
                }
                Text(title)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.primary)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

#Preview {
    DashboardView()
        .environmentObject(AppViewModel())
}
