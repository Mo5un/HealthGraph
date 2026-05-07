import SwiftUI

class MetricsViewModel: ObservableObject {
    @Published var metrics: [HealthMetric] = []
    private let persistence = PersistenceController.shared
    private var memberId: UUID

    init(memberId: UUID) {
        self.memberId = memberId
        loadMetrics()
    }

    func loadMetrics() {
        let all = persistence.load([HealthMetric].self, from: "metrics.json") ?? []
        metrics = all.filter { $0.memberId == memberId }.sorted { $0.date > $1.date }
    }

    func saveMetric(_ metric: HealthMetric) {
        var all = persistence.load([HealthMetric].self, from: "metrics.json") ?? []
        if let index = all.firstIndex(where: { $0.id == metric.id }) {
            all[index] = metric
        } else {
            all.append(metric)
        }
        persistence.save(all, to: "metrics.json")
        loadMetrics()
    }

    func deleteMetric(_ metric: HealthMetric) {
        var all = persistence.load([HealthMetric].self, from: "metrics.json") ?? []
        all.removeAll { $0.id == metric.id }
        persistence.save(all, to: "metrics.json")
        metrics.removeAll { $0.id == metric.id }
    }

    func metrics(for type: HealthMetric.MetricType) -> [HealthMetric] {
        metrics.filter { $0.type == type }.sorted { $0.date < $1.date }
    }

    func latestMetric(for type: HealthMetric.MetricType) -> HealthMetric? {
        metrics.filter { $0.type == type }.sorted { $0.date > $1.date }.first
    }

    func averageValue(for type: HealthMetric.MetricType, days: Int) -> Double? {
        let cutoff = Calendar.current.date(byAdding: .day, value: -days, to: Date())!
        let recent = metrics.filter { $0.type == type && $0.date >= cutoff }
        guard !recent.isEmpty else { return nil }
        return recent.map { $0.value }.reduce(0, +) / Double(recent.count)
    }

    var last7DaysSummary: [(type: HealthMetric.MetricType, latest: HealthMetric, count: Int)] {
        let cutoff = Calendar.current.date(byAdding: .day, value: -7, to: Date())!
        let recent = metrics.filter { $0.date >= cutoff }
        let grouped = Dictionary(grouping: recent, by: { $0.type })
        return grouped.compactMap { type, items in
            guard let latest = items.sorted(by: { $0.date > $1.date }).first else { return nil }
            return (type: type, latest: latest, count: items.count)
        }.sorted { $0.type.rawValue < $1.type.rawValue }
    }

    var availableTypes: [HealthMetric.MetricType] {
        Array(Set(metrics.map { $0.type })).sorted { $0.rawValue < $1.rawValue }
    }
}
