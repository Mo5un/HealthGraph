import SwiftUI

class RecordsViewModel: ObservableObject {
    @Published var records: [HealthRecord] = []
    @Published var searchText = ""
    @Published var selectedType: HealthRecord.RecordType?

    private let persistence = PersistenceController.shared
    private var memberId: UUID

    init(memberId: UUID) {
        self.memberId = memberId
        loadRecords()
    }

    func loadRecords() {
        let all = persistence.load([HealthRecord].self, from: "records.json") ?? []
        records = all.filter { $0.memberId == memberId }.sorted { $0.date > $1.date }
    }

    var filteredRecords: [HealthRecord] {
        var result = records
        if let type = selectedType {
            result = result.filter { $0.recordType == type }
        }
        if !searchText.isEmpty {
            result = result.filter {
                $0.title.contains(searchText)
                    || $0.hospital.contains(searchText)
                    || $0.notes.contains(searchText)
            }
        }
        return result
    }

    var groupedRecords: [(type: HealthRecord.RecordType, records: [HealthRecord])] {
        let grouped = Dictionary(grouping: filteredRecords, by: { $0.recordType })
        return HealthRecord.RecordType.allCases.compactMap { type in
            guard let recs = grouped[type], !recs.isEmpty else { return nil }
            return (type: type, records: recs)
        }
    }

    func saveRecord(_ record: HealthRecord) {
        var all = persistence.load([HealthRecord].self, from: "records.json") ?? []
        if let index = all.firstIndex(where: { $0.id == record.id }) {
            all[index] = record
        } else {
            all.append(record)
        }
        persistence.save(all, to: "records.json")
        loadRecords()
    }

    func deleteRecord(_ record: HealthRecord) {
        var all = persistence.load([HealthRecord].self, from: "records.json") ?? []
        all.removeAll { $0.id == record.id }
        persistence.save(all, to: "records.json")
        records.removeAll { $0.id == record.id }
    }
}
