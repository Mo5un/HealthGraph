import SwiftUI
import Charts

struct MetricChartView: View {
    let metricType: HealthMetric.MetricType
    let metrics: [HealthMetric]
    @Environment(\.dismiss) var dismiss
    @State private var selectedRange: TimeRange = .month
    @State private var selectedMetric: HealthMetric?

    enum TimeRange: String, CaseIterable {
        case week = "7天"
        case month = "30天"
        case quarter = "90天"
        case all = "全部"

        var days: Int? {
            switch self {
            case .week: return 7
            case .month: return 30
            case .quarter: return 90
            case .all: return nil
            }
        }
    }

    var filteredMetrics: [HealthMetric] {
        guard let days = selectedRange.days else { return metrics }
        let cutoff = Calendar.current.date(byAdding: .day, value: -days, to: Date())!
        return metrics.filter { $0.date >= cutoff }
    }

    var stats: (min: Double, max: Double, avg: Double)? {
        guard !filteredMetrics.isEmpty else { return nil }
        let values = filteredMetrics.map { $0.value }
        let avg = values.reduce(0, +) / Double(values.count)
        return (min: values.min()!, max: values.max()!, avg: avg)
    }

    var normalRange: (min: Double, max: Double) { metricType.normalRange }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    // Time range selector
                    Picker("时间范围", selection: $selectedRange) {
                        ForEach(TimeRange.allCases, id: \.self) { range in
                            Text(range.rawValue).tag(range)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal, 16)

                    // Chart
                    chartSection
                        .padding(.horizontal, 16)

                    // Stats
                    if let stats = stats {
                        statsSection(stats: stats)
                            .padding(.horizontal, 16)
                    }

                    // Recent readings
                    recentReadingsSection
                        .padding(.horizontal, 16)

                    Spacer(minLength: 20)
                }
                .padding(.top, 12)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle(metricType.rawValue)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("关闭") { dismiss() }
                }
            }
        }
    }

    var chartSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            if filteredMetrics.isEmpty {
                HStack {
                    Spacer()
                    VStack(spacing: 8) {
                        Image(systemName: "chart.xyaxis.line")
                            .font(.system(size: 40))
                            .foregroundColor(.secondary.opacity(0.5))
                        Text("该时间段无数据")
                            .font(.system(size: 14))
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 40)
                    Spacer()
                }
            } else {
                Chart {
                    // Reference range band
                    RectangleMark(
                        xStart: .value("Start", filteredMetrics.map { $0.date }.min() ?? Date()),
                        xEnd: .value("End", filteredMetrics.map { $0.date }.max() ?? Date()),
                        yStart: .value("Min", normalRange.min),
                        yEnd: .value("Max", normalRange.max)
                    )
                    .foregroundStyle(metricType.chartColor.opacity(0.08))

                    if metricType == .bloodPressure {
                        // Diastolic line
                        ForEach(filteredMetrics.filter { $0.secondaryValue != nil }) { metric in
                            LineMark(
                                x: .value("日期", metric.date),
                                y: .value("舒张压", metric.secondaryValue ?? 0)
                            )
                            .foregroundStyle(.blue.opacity(0.7))
                            .interpolationMethod(.catmullRom)
                            .lineStyle(StrokeStyle(lineWidth: 2, dash: [5, 3]))

                            PointMark(
                                x: .value("日期", metric.date),
                                y: .value("舒张压", metric.secondaryValue ?? 0)
                            )
                            .foregroundStyle(.blue)
                            .symbolSize(60)
                        }

                        // Systolic line
                        ForEach(filteredMetrics) { metric in
                            LineMark(
                                x: .value("日期", metric.date),
                                y: .value("收缩压", metric.value)
                            )
                            .foregroundStyle(metricType.chartColor)
                            .interpolationMethod(.catmullRom)
                            .lineStyle(StrokeStyle(lineWidth: 2.5))

                            PointMark(
                                x: .value("日期", metric.date),
                                y: .value("收缩压", metric.value)
                            )
                            .foregroundStyle(metric.isAbnormal ? .orange : metricType.chartColor)
                            .symbolSize(60)
                        }
                    } else {
                        ForEach(filteredMetrics) { metric in
                            LineMark(
                                x: .value("日期", metric.date),
                                y: .value("数值", metric.value)
                            )
                            .foregroundStyle(metricType.chartColor)
                            .interpolationMethod(.catmullRom)
                            .lineStyle(StrokeStyle(lineWidth: 2.5))

                            AreaMark(
                                x: .value("日期", metric.date),
                                y: .value("数值", metric.value)
                            )
                            .foregroundStyle(metricType.chartColor.opacity(0.08))
                            .interpolationMethod(.catmullRom)

                            PointMark(
                                x: .value("日期", metric.date),
                                y: .value("数值", metric.value)
                            )
                            .foregroundStyle(metric.isAbnormal ? .orange : metricType.chartColor)
                            .symbolSize(60)
                        }
                    }
                }
                .frame(height: 220)
                .chartXAxis {
                    AxisMarks(values: .automatic(desiredCount: 4)) { value in
                        AxisGridLine()
                        AxisValueLabel(format: selectedRange == .week ? .dateTime.month().day() : .dateTime.month().day())
                    }
                }
                .chartYAxis {
                    AxisMarks { value in
                        AxisGridLine()
                        AxisValueLabel()
                    }
                }

                if metricType == .bloodPressure {
                    HStack(spacing: 16) {
                        HStack(spacing: 4) {
                            Rectangle()
                                .fill(metricType.chartColor)
                                .frame(width: 16, height: 3)
                            Text("收缩压")
                                .font(.system(size: 11))
                                .foregroundColor(.secondary)
                        }
                        HStack(spacing: 4) {
                            Rectangle()
                                .fill(Color.blue.opacity(0.7))
                                .frame(width: 16, height: 3)
                            Text("舒张压")
                                .font(.system(size: 11))
                                .foregroundColor(.secondary)
                        }
                        HStack(spacing: 4) {
                            Rectangle()
                                .fill(metricType.chartColor.opacity(0.15))
                                .frame(width: 16, height: 12)
                                .cornerRadius(2)
                            Text("正常范围")
                                .font(.system(size: 11))
                                .foregroundColor(.secondary)
                        }
                    }
                }
            }
        }
        .padding(16)
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 6, x: 0, y: 2)
    }

    func statsSection(stats: (min: Double, max: Double, avg: Double)) -> some View {
        HStack(spacing: 0) {
            StatItem(title: "最低", value: String(format: "%.1f", stats.min), unit: metricType.defaultUnit, color: .blue)
            Divider()
                .frame(height: 40)
            StatItem(title: "最高", value: String(format: "%.1f", stats.max), unit: metricType.defaultUnit, color: .red)
            Divider()
                .frame(height: 40)
            StatItem(title: "平均", value: String(format: "%.1f", stats.avg), unit: metricType.defaultUnit, color: .green)
            Divider()
                .frame(height: 40)
            StatItem(title: "记录", value: "\(filteredMetrics.count)", unit: "条", color: .purple)
        }
        .padding(.vertical, 12)
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 6, x: 0, y: 2)
    }

    var recentReadingsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("历史记录")
                .font(.system(size: 15, weight: .semibold))

            VStack(spacing: 0) {
                ForEach(Array(filteredMetrics.reversed().prefix(10).enumerated()), id: \.offset) { index, metric in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(metric.date, style: .date)
                                .font(.system(size: 13))
                                .foregroundColor(.secondary)
                            if !metric.notes.isEmpty {
                                Text(metric.notes)
                                    .font(.system(size: 11))
                                    .foregroundColor(.secondary)
                                    .lineLimit(1)
                            }
                        }

                        Spacer()

                        HStack(spacing: 4) {
                            Text(metric.displayValue)
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(metric.isAbnormal ? .orange : .primary)
                            Text(metric.unit)
                                .font(.system(size: 12))
                                .foregroundColor(.secondary)

                            if metric.isAbnormal {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .font(.system(size: 12))
                                    .foregroundColor(.orange)
                            }
                        }
                    }
                    .padding(.vertical, 10)
                    .padding(.horizontal, 16)

                    if index < min(filteredMetrics.count, 10) - 1 {
                        Divider().padding(.horizontal, 16)
                    }
                }
            }
            .background(Color(.systemBackground))
            .cornerRadius(16)
            .shadow(color: .black.opacity(0.05), radius: 6, x: 0, y: 2)
        }
    }
}

struct StatItem: View {
    let title: String
    let value: String
    let unit: String
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            Text(title)
                .font(.system(size: 11))
                .foregroundColor(.secondary)
            Text(value)
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(color)
            Text(unit)
                .font(.system(size: 10))
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

#Preview {
    MetricChartView(
        metricType: .bloodPressure,
        metrics: []
    )
}
