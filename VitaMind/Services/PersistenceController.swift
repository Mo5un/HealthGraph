import Foundation

class PersistenceController: ObservableObject {
    static let shared = PersistenceController()

    private let fileManager = FileManager.default
    private var documentsURL: URL {
        fileManager.urls(for: .documentDirectory, in: .userDomainMask).first!
    }

    func save<T: Codable>(_ object: T, to filename: String) {
        let url = documentsURL.appendingPathComponent(filename)
        do {
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            let data = try encoder.encode(object)
            try data.write(to: url, options: .atomicWrite)
        } catch {
            print("Save error for \(filename): \(error)")
        }
    }

    func load<T: Codable>(_ type: T.Type, from filename: String) -> T? {
        let url = documentsURL.appendingPathComponent(filename)
        guard let data = try? Data(contentsOf: url) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try? decoder.decode(type, from: data)
    }

    func delete(filename: String) {
        let url = documentsURL.appendingPathComponent(filename)
        try? fileManager.removeItem(at: url)
    }

    func exportAllData() -> Data? {
        struct ExportBundle: Codable {
            var members: [FamilyMember]
            var records: [HealthRecord]
            var metrics: [HealthMetric]
            var reminders: [ReminderItem]
            var exportDate: Date
        }

        let bundle = ExportBundle(
            members: load([FamilyMember].self, from: "members.json") ?? [],
            records: load([HealthRecord].self, from: "records.json") ?? [],
            metrics: load([HealthMetric].self, from: "metrics.json") ?? [],
            reminders: load([ReminderItem].self, from: "reminders.json") ?? [],
            exportDate: Date()
        )

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = .prettyPrinted
        return try? encoder.encode(bundle)
    }
}
