import SwiftUI

struct RemindersView: View {
    let memberId: UUID
    @StateObject private var viewModel: RemindersViewModel
    @EnvironmentObject var appViewModel: AppViewModel
    @State private var showAddReminder = false
    @State private var showCompletedSection = false
    @State private var notificationDenied = false

    init(memberId: UUID) {
        self.memberId = memberId
        _viewModel = StateObject(wrappedValue: RemindersViewModel(memberId: memberId))
    }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            List {
                if notificationDenied {
                    notificationBanner
                }

                // Today pending
                if !viewModel.todayPendingReminders.isEmpty {
                    Section {
                        ForEach(viewModel.todayPendingReminders) { reminder in
                            CheckableReminderRow(reminder: reminder, isCompleted: false) {
                                withAnimation(.spring(response: 0.35)) {
                                    viewModel.markCompleted(reminder)
                                }
                            }
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                deleteButton(for: reminder)
                                toggleButton(for: reminder)
                            }
                        }
                    } header: {
                        HStack {
                            Label("今日待办", systemImage: "sun.max.fill")
                                .foregroundColor(.orange)
                            Spacer()
                            Text("\(viewModel.todayPendingReminders.count)项")
                                .font(.system(size: 12))
                                .foregroundColor(.secondary)
                        }
                    }
                }

                // Today completed (collapsible)
                if !viewModel.todayCompletedReminders.isEmpty {
                    Section {
                        if showCompletedSection {
                            ForEach(viewModel.todayCompletedReminders) { reminder in
                                CheckableReminderRow(reminder: reminder, isCompleted: true) { }
                                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                        deleteButton(for: reminder)
                                    }
                            }
                        }
                    } header: {
                        Button(action: { withAnimation { showCompletedSection.toggle() } }) {
                            HStack {
                                Label("今日已完成", systemImage: "checkmark.circle.fill")
                                    .foregroundColor(.green)
                                Spacer()
                                HStack(spacing: 4) {
                                    Text("\(viewModel.todayCompletedReminders.count)项")
                                        .font(.system(size: 12))
                                        .foregroundColor(.secondary)
                                    Image(systemName: showCompletedSection ? "chevron.up" : "chevron.down")
                                        .font(.system(size: 10))
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }

                // All reminders (management)
                let otherReminders = viewModel.reminders.filter { r in
                    !viewModel.todayReminders.contains { $0.id == r.id }
                }
                if !otherReminders.isEmpty {
                    Section {
                        ForEach(otherReminders) { reminder in
                            ReminderManagementRow(reminder: reminder)
                                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                    deleteButton(for: reminder)
                                    toggleButton(for: reminder)
                                }
                        }
                    } header: {
                        Label("其他提醒", systemImage: "list.bullet")
                    }
                }

                // Empty state
                if viewModel.reminders.isEmpty {
                    Section {
                        VStack(spacing: 14) {
                            Image(systemName: "checklist")
                                .font(.system(size: 48))
                                .foregroundColor(.orange.opacity(0.35))
                            Text("还没有提醒")
                                .font(.system(size: 16, weight: .medium))
                                .foregroundColor(.secondary)
                            Text("点击右下角 + 添加用药、运动或任意自定义提醒")
                                .font(.system(size: 13))
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 24)
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle(appViewModel.selectedMember.map { "\($0.name)的待办" } ?? "待办事项")

            // FAB
            Button(action: { showAddReminder = true }) {
                Image(systemName: "plus")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(width: 56, height: 56)
                    .background(Color.orange)
                    .clipShape(Circle())
                    .shadow(color: .orange.opacity(0.4), radius: 8, x: 0, y: 4)
            }
            .padding(.trailing, 20)
            .padding(.bottom, 24)
        }
        .sheet(isPresented: $showAddReminder) {
            AddReminderView(memberId: memberId) { reminder in
                viewModel.saveReminder(reminder)
            }
        }
        .onAppear {
            NotificationService.shared.requestPermission { granted in
                notificationDenied = !granted
            }
        }
    }

    // MARK: - Swipe action helpers

    @ViewBuilder
    private func deleteButton(for reminder: ReminderItem) -> some View {
        Button(role: .destructive) {
            viewModel.deleteReminder(reminder)
        } label: {
            Label("删除", systemImage: "trash.fill")
        }
    }

    @ViewBuilder
    private func toggleButton(for reminder: ReminderItem) -> some View {
        Button {
            viewModel.toggleReminder(reminder)
        } label: {
            Label(
                reminder.isActive ? "停用" : "启用",
                systemImage: reminder.isActive ? "bell.slash.fill" : "bell.fill"
            )
        }
        .tint(.blue)
    }

    // MARK: - Notification denied banner

    private var notificationBanner: some View {
        Section {
            HStack(spacing: 12) {
                Image(systemName: "bell.slash.fill")
                    .foregroundColor(.orange)
                VStack(alignment: .leading, spacing: 2) {
                    Text("通知权限未开启")
                        .font(.system(size: 14, weight: .medium))
                    Text("开启后才能收到提醒通知")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                }
                Spacer()
                Button("去设置") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(.blue)
            }
            .padding(.vertical, 4)
        }
    }
}

// MARK: - Checkable row (today's tasks)

struct CheckableReminderRow: View {
    let reminder: ReminderItem
    let isCompleted: Bool
    let onComplete: () -> Void

    var body: some View {
        HStack(spacing: 14) {
            // Check circle
            Button(action: onComplete) {
                Image(systemName: isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 26))
                    .foregroundColor(isCompleted ? .green : .orange)
                    .animation(.spring(response: 0.3), value: isCompleted)
            }
            .buttonStyle(PlainButtonStyle())
            .disabled(isCompleted)

            // Icon
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill((isCompleted ? Color.green : Color.orange).opacity(0.12))
                    .frame(width: 40, height: 40)
                Image(systemName: reminder.type.icon)
                    .font(.system(size: 18))
                    .foregroundColor(isCompleted ? .green : .orange)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(reminder.title)
                    .font(.system(size: 15, weight: .medium))
                    .strikethrough(isCompleted, color: .secondary)
                    .foregroundColor(isCompleted ? .secondary : .primary)

                HStack(spacing: 6) {
                    Image(systemName: "clock.fill")
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                    Text(reminder.time, style: .time)
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                    if reminder.repeatFrequency != .once {
                        Text("·")
                            .foregroundColor(.secondary)
                        Text(reminder.repeatFrequency.rawValue)
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                    }
                }

                if let med = reminder.medication {
                    Text("\(med.name) \(med.dosage)")
                        .font(.system(size: 12))
                        .foregroundColor(.blue)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.blue.opacity(0.1))
                        .cornerRadius(4)
                }

                if !reminder.notes.isEmpty {
                    Text(reminder.notes)
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer()
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }
}

// MARK: - Management row (non-today reminders)

struct ReminderManagementRow: View {
    let reminder: ReminderItem

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(reminder.isActive ? Color.orange.opacity(0.12) : Color.gray.opacity(0.08))
                    .frame(width: 40, height: 40)
                Image(systemName: reminder.type.icon)
                    .font(.system(size: 18))
                    .foregroundColor(reminder.isActive ? .orange : .secondary)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(reminder.title)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(reminder.isActive ? .primary : .secondary)
                HStack(spacing: 4) {
                    Text(reminder.time, style: .time)
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                    Text("·")
                        .foregroundColor(.secondary)
                    Text(reminder.repeatFrequency.rawValue)
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                }
            }

            Spacer()

            if !reminder.isActive {
                Text("已停用")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .background(Color.gray.opacity(0.12))
                    .cornerRadius(6)
            }
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    NavigationView {
        RemindersView(memberId: UUID())
    }
}
