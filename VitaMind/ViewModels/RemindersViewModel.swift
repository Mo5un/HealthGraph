import SwiftUI

class RemindersViewModel: ObservableObject {
    @Published var reminders: [ReminderItem] = []
    private let persistence = PersistenceController.shared
    private var memberId: UUID

    init(memberId: UUID) {
        self.memberId = memberId
        loadReminders()
    }

    func loadReminders() {
        let all = persistence.load([ReminderItem].self, from: "reminders.json") ?? []
        reminders = all.filter { $0.memberId == memberId }.sorted { $0.time < $1.time }
    }

    func saveReminder(_ reminder: ReminderItem) {
        var all = persistence.load([ReminderItem].self, from: "reminders.json") ?? []
        if let index = all.firstIndex(where: { $0.id == reminder.id }) {
            all[index] = reminder
        } else {
            all.append(reminder)
        }
        persistence.save(all, to: "reminders.json")
        if reminder.isActive {
            NotificationService.shared.scheduleReminder(reminder)
        } else {
            NotificationService.shared.cancelReminder(id: reminder.id)
        }
        loadReminders()
    }

    func deleteReminder(_ reminder: ReminderItem) {
        var all = persistence.load([ReminderItem].self, from: "reminders.json") ?? []
        all.removeAll { $0.id == reminder.id }
        persistence.save(all, to: "reminders.json")
        NotificationService.shared.cancelReminder(id: reminder.id)
        reminders.removeAll { $0.id == reminder.id }
    }

    func toggleReminder(_ reminder: ReminderItem) {
        var updated = reminder
        updated.isActive.toggle()
        saveReminder(updated)
    }

    func markCompleted(_ reminder: ReminderItem) {
        var updated = reminder
        updated.lastCompletedDate = Date()
        saveReminder(updated)
    }

    var todayReminders: [ReminderItem] {
        let calendar = Calendar.current
        return reminders.filter { reminder in
            switch reminder.repeatFrequency {
            case .daily: return true
            case .weekly:
                return calendar.component(.weekday, from: reminder.time)
                    == calendar.component(.weekday, from: Date())
            case .monthly:
                return calendar.component(.day, from: reminder.time)
                    == calendar.component(.day, from: Date())
            case .once:
                return calendar.isDateInToday(reminder.time)
            case .custom:
                return calendar.isDateInToday(reminder.time)
            }
        }
    }

    var todayPendingReminders: [ReminderItem] {
        todayReminders.filter { $0.isActive && !$0.isCompletedToday }
            .sorted { $0.time < $1.time }
    }

    var todayCompletedReminders: [ReminderItem] {
        todayReminders.filter { $0.isCompletedToday }
            .sorted { $0.time < $1.time }
    }

    var upcomingReminders: [ReminderItem] {
        let now = Date()
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: now)!
        return reminders.filter { $0.time > now && $0.time <= tomorrow }
    }
}
