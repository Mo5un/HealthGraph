import SwiftUI

struct RemindersView: View {
    let memberId: UUID
    @StateObject private var viewModel: RemindersViewModel
    @State private var showAddReminder = false

    init(memberId: UUID) {
        self.memberId = memberId
        _viewModel = StateObject(wrappedValue: RemindersViewModel(memberId: memberId))
    }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            List {
                if !viewModel.todayReminders.isEmpty {
                    Section {
                        ForEach(viewModel.todayReminders) { reminder in
                            ReminderRow(
                                reminder: reminder,
                                onToggle: { viewModel.toggleReminder(reminder) }
                            )
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button(role: .destructive) {
                                    viewModel.deleteReminder(reminder)
                                } label: {
                                    Label("删除", systemImage: "trash.fill")
                                }
                            }
                        }
                    } header: {
                        Label("今日提醒", systemImage: "sun.max.fill")
                            .foregroundColor(.orange)
                    }
                }

                if !viewModel.reminders.filter({ reminder in !viewModel.todayReminders.contains { $0.id == reminder.id } }).isEmpty {
                    Section {
                        ForEach(viewModel.reminders) { reminder in
                            ReminderRow(
                                reminder: reminder,
                                onToggle: { viewModel.toggleReminder(reminder) }
                            )
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button(role: .destructive) {
                                    viewModel.deleteReminder(reminder)
                                } label: {
                                    Label("删除", systemImage: "trash.fill")
                                }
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
                        }
                    } header: {
                        Label("所有提醒", systemImage: "list.bullet")
                    }
                }

                if viewModel.reminders.isEmpty {
                    Section {
                        VStack(spacing: 12) {
                            Image(systemName: "bell.slash.fill")
                                .font(.system(size: 40))
                                .foregroundColor(.orange.opacity(0.4))
                            Text("还没有提醒")
                                .font(.system(size: 16))
                                .foregroundColor(.secondary)
                            Text("添加用药、喂养或复诊提醒\n避免遗漏重要的健康事项")
                                .font(.system(size: 13))
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 20)
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("提醒管理")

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
    }
}

struct ReminderRow: View {
    let reminder: ReminderItem
    let onToggle: () -> Void

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(reminder.isActive ? Color.orange.opacity(0.15) : Color.gray.opacity(0.1))
                    .frame(width: 46, height: 46)
                Image(systemName: reminder.type.icon)
                    .font(.system(size: 20))
                    .foregroundColor(reminder.isActive ? .orange : .secondary)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(reminder.title)
                    .font(.system(size: 15, weight: .medium))
                    .strikethrough(!reminder.isActive, color: .secondary)
                    .foregroundColor(reminder.isActive ? .primary : .secondary)

                HStack(spacing: 6) {
                    Image(systemName: "clock.fill")
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                    Text(reminder.time, style: .time)
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)

                    Text("·")
                        .foregroundColor(.secondary)

                    Text(reminder.repeatFrequency.rawValue)
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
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
            }

            Spacer()

            Toggle("", isOn: Binding(
                get: { reminder.isActive },
                set: { _ in onToggle() }
            ))
            .labelsHidden()
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    NavigationView {
        RemindersView(memberId: UUID())
    }
}
