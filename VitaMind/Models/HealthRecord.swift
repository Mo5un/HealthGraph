import Foundation

struct HealthRecord: Identifiable, Codable {
    var id = UUID()
    var memberId: UUID
    var title: String
    var recordType: RecordType
    var date: Date
    var hospital: String
    var doctor: String
    var notes: String
    var imageData: [Data]
    var ocrText: String
    var extractedItems: [ExtractedItem]
    var createdAt: Date = Date()

    enum RecordType: String, Codable, CaseIterable {
        case labReport = "化验单"
        case imagingReport = "影像报告"
        case diagnosis = "诊断证明"
        case prescription = "处方"
        case discharge = "出院记录"
        case checkup = "体检报告"
        case vaccination = "疫苗接种"
        case other = "其他"

        var icon: String {
            switch self {
            case .labReport: return "flask.fill"
            case .imagingReport: return "photo.fill"
            case .diagnosis: return "doc.text.fill"
            case .prescription: return "pills.fill"
            case .discharge: return "bed.double.fill"
            case .checkup: return "heart.text.square.fill"
            case .vaccination: return "syringe.fill"
            case .other: return "folder.fill"
            }
        }

        var color: String {
            switch self {
            case .labReport: return "blue"
            case .imagingReport: return "purple"
            case .diagnosis: return "green"
            case .prescription: return "orange"
            case .discharge: return "red"
            case .checkup: return "teal"
            case .vaccination: return "indigo"
            case .other: return "gray"
            }
        }
    }

    struct ExtractedItem: Identifiable, Codable {
        var id = UUID()
        var name: String
        var value: String
        var unit: String
        var referenceRange: String
        var isAbnormal: Bool
    }
}
