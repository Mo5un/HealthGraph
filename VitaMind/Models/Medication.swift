import Foundation

struct Medication: Identifiable, Codable {
    var id = UUID()
    var memberId: UUID
    var name: String
    var dosage: String
    var frequency: String
    var startDate: Date
    var endDate: Date?
    var notes: String
    var isActive: Bool = true
    var createdAt: Date = Date()

    var isExpired: Bool {
        guard let end = endDate else { return false }
        return end < Date()
    }

    var statusText: String {
        if !isActive { return "已停用" }
        if isExpired { return "已过期" }
        return "服用中"
    }
}
