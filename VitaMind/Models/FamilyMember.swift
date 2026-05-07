import Foundation

struct FamilyMember: Identifiable, Codable {
    var id = UUID()
    var name: String
    var dateOfBirth: Date
    var gender: Gender
    var height: Double?  // cm
    var weight: Double?  // kg
    var bloodType: BloodType?
    var emergencyContact: String
    var emergencyPhone: String
    var allergyHistory: String
    var medicalHistory: String
    var currentMedications: [String]
    var insuranceNumber: String
    var avatarData: Data?
    var createdAt: Date = Date()
    var isMainAccount: Bool = false

    enum Gender: String, Codable, CaseIterable {
        case male = "男"
        case female = "女"
        case other = "其他"
    }

    enum BloodType: String, Codable, CaseIterable {
        case aPositive = "A+"
        case aNegative = "A-"
        case bPositive = "B+"
        case bNegative = "B-"
        case abPositive = "AB+"
        case abNegative = "AB-"
        case oPositive = "O+"
        case oNegative = "O-"
        case unknown = "未知"
    }

    var age: Int {
        Calendar.current.dateComponents([.year], from: dateOfBirth, to: Date()).year ?? 0
    }
}
