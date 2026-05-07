import Foundation
import SwiftUI

struct HealthMetric: Identifiable, Codable {
    var id = UUID()
    var memberId: UUID
    var type: MetricType
    var date: Date
    var value: Double
    var secondaryValue: Double?  // for BP: diastolic
    var unit: String
    var notes: String
    var createdAt: Date = Date()

    enum MetricType: String, Codable, CaseIterable {
        case bloodPressure = "血压"
        case bloodSugar = "血糖"
        case weight = "体重"
        case height = "身高"
        case heartRate = "心率"
        case temperature = "体温"
        case oxygen = "血氧"
        case cholesterol = "胆固醇"
        case triglycerides = "甘油三酯"
        case uricAcid = "尿酸"

        var icon: String {
            switch self {
            case .bloodPressure: return "heart.fill"
            case .bloodSugar: return "drop.fill"
            case .weight: return "scalemass.fill"
            case .height: return "ruler.fill"
            case .heartRate: return "waveform.path.ecg"
            case .temperature: return "thermometer"
            case .oxygen: return "lungs.fill"
            case .cholesterol: return "chart.xyaxis.line"
            case .triglycerides: return "chart.bar.fill"
            case .uricAcid: return "drop.halffull"
            }
        }

        var defaultUnit: String {
            switch self {
            case .bloodPressure: return "mmHg"
            case .bloodSugar: return "mmol/L"
            case .weight: return "kg"
            case .height: return "cm"
            case .heartRate: return "次/分"
            case .temperature: return "°C"
            case .oxygen: return "%"
            case .cholesterol: return "mmol/L"
            case .triglycerides: return "mmol/L"
            case .uricAcid: return "μmol/L"
            }
        }

        var normalRange: (min: Double, max: Double) {
            switch self {
            case .bloodPressure: return (90, 140)
            case .bloodSugar: return (3.9, 6.1)
            case .weight: return (40, 100)
            case .height: return (150, 200)
            case .heartRate: return (60, 100)
            case .temperature: return (36.0, 37.3)
            case .oxygen: return (95, 100)
            case .cholesterol: return (0, 5.2)
            case .triglycerides: return (0, 1.7)
            case .uricAcid: return (150, 420)
            }
        }

        var chartColor: Color {
            switch self {
            case .bloodPressure: return .red
            case .bloodSugar: return .orange
            case .weight: return .blue
            case .height: return .green
            case .heartRate: return .pink
            case .temperature: return .yellow
            case .oxygen: return .cyan
            case .cholesterol: return .purple
            case .triglycerides: return .indigo
            case .uricAcid: return .teal
            }
        }
    }

    var displayValue: String {
        if type == .bloodPressure, let diastolic = secondaryValue {
            return "\(Int(value))/\(Int(diastolic))"
        }
        return String(format: "%.1f", value)
    }

    var isAbnormal: Bool {
        let range = type.normalRange
        return value < range.min || value > range.max
    }
}
