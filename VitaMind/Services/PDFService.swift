import PDFKit
import UIKit

class PDFService {
    static let shared = PDFService()

    private let pageWidth: CGFloat = 595.2
    private let pageHeight: CGFloat = 841.8
    private let margin: CGFloat = 50

    private let formatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "yyyy年MM月dd日"
        return f
    }()

    private let sectionAttr: [NSAttributedString.Key: Any] = [
        .font: UIFont.boldSystemFont(ofSize: 15),
        .foregroundColor: UIColor.systemBlue
    ]
    private let bodyAttr: [NSAttributedString.Key: Any] = [
        .font: UIFont.systemFont(ofSize: 13),
        .foregroundColor: UIColor.black
    ]
    private let smallAttr: [NSAttributedString.Key: Any] = [
        .font: UIFont.systemFont(ofSize: 11),
        .foregroundColor: UIColor.darkGray
    ]

    func generateHealthReport(member: FamilyMember, metrics: [HealthMetric], records: [HealthRecord]) -> Data? {
        let bounds = CGRect(x: 0, y: 0, width: pageWidth, height: pageHeight)
        let renderer = UIGraphicsPDFRenderer(bounds: bounds)
        return renderer.pdfData { ctx in
            ctx.beginPage()
            var y = drawHeader(date: Date())
            y = drawMemberSection(member: member, y: y)
            y = drawSeparator(y: y, context: ctx)
            y = drawMetricsSection(metrics: metrics, y: y, context: ctx)
            y = drawSeparator(y: y, context: ctx)
            drawRecordsSection(records: records, y: y, context: ctx)
            drawFooter()
        }
    }

    @discardableResult
    private func drawHeader(date: Date) -> CGFloat {
        let titleBgRect = CGRect(x: 0, y: 0, width: pageWidth, height: 80)
        UIColor.systemBlue.setFill()
        UIRectFill(titleBgRect)

        let titleAttr: [NSAttributedString.Key: Any] = [
            .font: UIFont.boldSystemFont(ofSize: 22),
            .foregroundColor: UIColor.white
        ]
        let subAttr: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 12),
            .foregroundColor: UIColor.white.withAlphaComponent(0.85)
        ]
        "健康档案报告".draw(at: CGPoint(x: margin, y: 25), withAttributes: titleAttr)
        "生成时间：\(formatter.string(from: date))".draw(at: CGPoint(x: margin, y: 52), withAttributes: subAttr)
        return 100
    }

    private func drawMemberSection(member: FamilyMember, y: CGFloat) -> CGFloat {
        var yOffset = y
        "个人信息".draw(at: CGPoint(x: margin, y: yOffset), withAttributes: sectionAttr)
        yOffset += 25

        let heightStr = member.height.map { "身高：\(Int($0)) cm" } ?? "身高：未记录"
        let weightStr = member.weight.map { "体重：\(String(format: "%.1f", $0)) kg" } ?? "体重：未记录"
        let bloodStr = member.bloodType.map { "血型：\($0.rawValue)" } ?? "血型：未知"

        let lines = [
            "姓名：\(member.name)",
            "出生日期：\(formatter.string(from: member.dateOfBirth))",
            "性别：\(member.gender.rawValue)",
            "年龄：\(member.age)岁",
            heightStr,
            weightStr,
            bloodStr
        ]
        for line in lines {
            line.draw(at: CGPoint(x: margin + 10, y: yOffset), withAttributes: bodyAttr)
            yOffset += 20
        }
        return yOffset + 15
    }

    private func drawSeparator(y: CGFloat, context: UIGraphicsPDFRendererContext) -> CGFloat {
        UIColor.lightGray.setStroke()
        let path = UIBezierPath()
        path.move(to: CGPoint(x: margin, y: y))
        path.addLine(to: CGPoint(x: pageWidth - margin, y: y))
        path.stroke()
        return y + 15
    }

    private func drawMetricsSection(metrics: [HealthMetric], y: CGFloat, context: UIGraphicsPDFRendererContext) -> CGFloat {
        var yOffset = y
        "健康指标摘要".draw(at: CGPoint(x: margin, y: yOffset), withAttributes: sectionAttr)
        yOffset += 25

        if metrics.isEmpty {
            "暂无健康指标记录".draw(at: CGPoint(x: margin + 10, y: yOffset), withAttributes: smallAttr)
            return yOffset + 20
        }

        let grouped = Dictionary(grouping: metrics, by: { $0.type })
        for (type, typeMetrics) in grouped.prefix(8) {
            guard let latest = typeMetrics.sorted(by: { $0.date > $1.date }).first else { continue }
            let line = "\(type.rawValue)：\(latest.displayValue) \(latest.unit)  (\(formatter.string(from: latest.date)))"
            line.draw(at: CGPoint(x: margin + 10, y: yOffset), withAttributes: bodyAttr)
            yOffset += 22
            if yOffset > pageHeight - margin * 2 {
                context.beginPage()
                yOffset = margin
            }
        }
        return yOffset + 15
    }

    private func drawRecordsSection(records: [HealthRecord], y: CGFloat, context: UIGraphicsPDFRendererContext) {
        var yOffset = y
        "最近健康档案".draw(at: CGPoint(x: margin, y: yOffset), withAttributes: sectionAttr)
        yOffset += 25

        if records.isEmpty {
            "暂无健康档案记录".draw(at: CGPoint(x: margin + 10, y: yOffset), withAttributes: smallAttr)
            return
        }

        for record in records.prefix(5) {
            if yOffset > pageHeight - margin * 2 {
                context.beginPage()
                yOffset = margin
            }
            let line = "[\(record.recordType.rawValue)] \(record.title)  \(formatter.string(from: record.date))"
            line.draw(at: CGPoint(x: margin + 10, y: yOffset), withAttributes: bodyAttr)
            yOffset += 22
            if !record.hospital.isEmpty {
                "医院：\(record.hospital)".draw(at: CGPoint(x: margin + 20, y: yOffset), withAttributes: smallAttr)
                yOffset += 18
            }
        }
    }

    private func drawFooter() {
        let footerY = pageHeight - 40
        "本报告由健康档案管家生成，仅供参考，不能替代医学诊断。".draw(
            at: CGPoint(x: margin, y: footerY),
            withAttributes: smallAttr
        )
    }
}
