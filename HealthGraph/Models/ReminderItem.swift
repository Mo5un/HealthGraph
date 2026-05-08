import Foundation

struct ReminderItem: Identifiable, Codable {
    var id = UUID()
    var memberId: UUID
    var title: String
    var type: ReminderType
    var time: Date
    var repeatFrequency: RepeatFrequency
    var isActive: Bool = true
    var notes: String
    var createdAt: Date = Date()
    var medication: MedicationInfo?
    var lastCompletedDate: Date? = nil

    var isCompletedToday: Bool {
        guard let d = lastCompletedDate else { return false }
        return Calendar.current.isDateInToday(d)
    }

    enum ReminderType: String, Codable, CaseIterable {
        case medication = "用药提醒"
        case feeding = "喂养提醒"
        case checkup = "复诊提醒"
        case exercise = "运动提醒"
        case measurement = "测量提醒"
        case other = "其他"

        var icon: String {
            switch self {
            case .medication: return "pills.fill"
            case .feeding: return "cup.and.saucer.fill"
            case .checkup: return "stethoscope"
            case .exercise: return "figure.walk"
            case .measurement: return "ruler.fill"
            case .other: return "bell.fill"
            }
        }
    }

    enum RepeatFrequency: String, Codable, CaseIterable {
        case once = "一次"
        case daily = "每天"
        case weekly = "每周"
        case monthly = "每月"
        case custom = "自定义"
    }

    struct MedicationInfo: Codable {
        var name: String
        var dosage: String
        var instructions: String
    }
}
