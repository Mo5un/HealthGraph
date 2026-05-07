import UserNotifications
import Foundation

class NotificationService {
    static let shared = NotificationService()

    func requestPermission(completion: @escaping (Bool) -> Void) {
        UNUserNotificationCenter.current().requestAuthorization(
            options: [.alert, .sound, .badge]
        ) { granted, _ in
            DispatchQueue.main.async { completion(granted) }
        }
    }

    func scheduleReminder(_ reminder: ReminderItem) {
        let content = UNMutableNotificationContent()
        content.title = reminder.title
        content.body = reminder.notes.isEmpty ? "时间到了！" : reminder.notes
        content.sound = .default

        if let med = reminder.medication {
            content.body = "\(med.name) \(med.dosage) - \(med.instructions)"
        }

        let calendar = Calendar.current
        var components = calendar.dateComponents([.hour, .minute], from: reminder.time)

        let trigger: UNNotificationTrigger
        switch reminder.repeatFrequency {
        case .daily:
            trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        case .weekly:
            components.weekday = calendar.component(.weekday, from: reminder.time)
            trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        case .monthly:
            components.day = calendar.component(.day, from: reminder.time)
            trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        default:
            let fullComponents = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: reminder.time)
            trigger = UNCalendarNotificationTrigger(dateMatching: fullComponents, repeats: false)
        }

        let request = UNNotificationRequest(
            identifier: reminder.id.uuidString,
            content: content,
            trigger: trigger
        )
        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("Notification scheduling error: \(error)")
            }
        }
    }

    func cancelReminder(id: UUID) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(
            withIdentifiers: [id.uuidString]
        )
    }

    func cancelAllReminders() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }

    func checkPermissionStatus(completion: @escaping (UNAuthorizationStatus) -> Void) {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            DispatchQueue.main.async {
                completion(settings.authorizationStatus)
            }
        }
    }
}
