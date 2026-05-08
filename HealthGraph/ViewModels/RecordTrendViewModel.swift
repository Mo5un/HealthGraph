import Foundation
import SwiftUI

class RecordTrendViewModel: ObservableObject {

    struct TrendPoint: Identifiable {
        let id = UUID()
        let date: Date
        let value: Double
        let isAbnormal: Bool
        let recordTitle: String
        let recordId: UUID
    }

    struct TrendSeries: Identifiable {
        let id = UUID()
        let name: String
        let unit: String
        let points: [TrendPoint]          // sorted ascending by date
        let referenceRange: (min: Double, max: Double)?

        var latestPoint: TrendPoint? { points.last }

        var changeFromPrevious: Double? {
            guard points.count >= 2 else { return nil }
            let prev = points[points.count - 2].value
            let curr = points[points.count - 1].value
            guard prev != 0 else { return nil }
            return (curr - prev) / abs(prev)
        }

        var minValue: Double { points.map(\.value).min() ?? 0 }
        var maxValue: Double { points.map(\.value).max() ?? 0 }
        var avgValue: Double {
            points.map(\.value).reduce(0, +) / Double(points.count)
        }
        var abnormalCount: Int { points.filter(\.isAbnormal).count }

        var isCurrentlyAbnormal: Bool { latestPoint?.isAbnormal ?? false }
    }

    @Published var series: [TrendSeries] = []

    func load(from records: [HealthRecord]) {
        var grouped: [String: [(date: Date, item: HealthRecord.ExtractedItem, title: String, id: UUID)]] = [:]

        for record in records.sorted(by: { $0.date < $1.date }) {
            for item in record.extractedItems {
                guard Double(item.value.trimmingCharacters(in: .whitespaces)) != nil else { continue }
                let key = item.name.trimmingCharacters(in: .whitespaces)
                grouped[key, default: []].append((record.date, item, record.title, record.id))
            }
        }

        series = grouped.compactMap { name, entries in
            guard entries.count >= 2 else { return nil }
            let refRange = entries.first.flatMap { parseReferenceRange($0.item.referenceRange) }
            let points = entries.map {
                TrendPoint(
                    date: $0.date,
                    value: Double($0.item.value.trimmingCharacters(in: .whitespaces)) ?? 0,
                    isAbnormal: $0.item.isAbnormal,
                    recordTitle: $0.title,
                    recordId: $0.id
                )
            }
            return TrendSeries(
                name: name,
                unit: entries.first?.item.unit ?? "",
                points: points,
                referenceRange: refRange
            )
        }
        .sorted { a, b in
            // Abnormal items first, then by name
            if a.isCurrentlyAbnormal != b.isCurrentlyAbnormal { return a.isCurrentlyAbnormal }
            return a.name < b.name
        }
    }

    private func parseReferenceRange(_ range: String) -> (min: Double, max: Double)? {
        let s = range.trimmingCharacters(in: .whitespaces)
        // Handle "3.9-6.1" or "120 - 160"
        let parts = s.components(separatedBy: "-")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .compactMap(Double.init)
        if parts.count == 2 { return (parts[0], parts[1]) }
        return nil
    }
}
