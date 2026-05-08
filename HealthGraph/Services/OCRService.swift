import Vision
import UIKit

class OCRService {
    static let shared = OCRService()

    func extractText(from image: UIImage, completion: @escaping (String) -> Void) {
        guard let cgImage = image.cgImage else {
            completion("")
            return
        }

        let request = VNRecognizeTextRequest { request, error in
            guard let observations = request.results as? [VNRecognizedTextObservation] else {
                DispatchQueue.main.async { completion("") }
                return
            }
            let text = observations
                .compactMap { $0.topCandidates(1).first?.string }
                .joined(separator: "\n")
            DispatchQueue.main.async { completion(text) }
        }
        request.recognitionLanguages = ["zh-Hans", "en-US"]
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true

        DispatchQueue.global(qos: .userInitiated).async {
            let handler = VNImageRequestHandler(cgImage: cgImage)
            try? handler.perform([request])
        }
    }

    func extractHealthValues(from text: String) -> [HealthRecord.ExtractedItem] {
        var items: [HealthRecord.ExtractedItem] = []

        let patterns: [(name: String, pattern: String, unit: String, refRange: String)] = [
            ("血红蛋白", "血红蛋白[：:\\s]*([\\d.]+)", "g/L", "120-160"),
            ("血糖", "血糖[：:\\s]*([\\d.]+)", "mmol/L", "3.9-6.1"),
            ("总胆固醇", "总胆固醇[：:\\s]*([\\d.]+)", "mmol/L", "0-5.2"),
            ("甘油三酯", "甘油三酯[：:\\s]*([\\d.]+)", "mmol/L", "0-1.7"),
            ("谷丙转氨酶", "(?:谷丙转氨酶|ALT)[：:\\s]*([\\d.]+)", "U/L", "7-56"),
            ("尿酸", "尿酸[：:\\s]*([\\d.]+)", "μmol/L", "150-420"),
            ("收缩压", "收缩压[：:\\s]*([\\d.]+)", "mmHg", "90-140"),
            ("舒张压", "舒张压[：:\\s]*([\\d.]+)", "mmHg", "60-90"),
            ("白细胞", "白细胞[：:\\s]*([\\d.]+)", "×10⁹/L", "4.0-10.0"),
            ("红细胞", "红细胞[：:\\s]*([\\d.]+)", "×10¹²/L", "3.5-5.5"),
            ("血小板", "血小板[：:\\s]*([\\d.]+)", "×10⁹/L", "100-300"),
        ]

        for pattern in patterns {
            if let regex = try? NSRegularExpression(pattern: pattern.pattern),
               let match = regex.firstMatch(
                   in: text,
                   range: NSRange(text.startIndex..., in: text)
               ),
               match.numberOfRanges > 1,
               let range = Range(match.range(at: 1), in: text) {
                let value = String(text[range])
                let numValue = Double(value) ?? 0
                let refParts = pattern.refRange.split(separator: "-").compactMap { Double($0) }
                let isAbnormal =
                    refParts.count == 2 ? (numValue < refParts[0] || numValue > refParts[1]) : false

                items.append(
                    HealthRecord.ExtractedItem(
                        name: pattern.name,
                        value: value,
                        unit: pattern.unit,
                        referenceRange: pattern.refRange,
                        isAbnormal: isAbnormal
                    ))
            }
        }
        return items
    }
}
