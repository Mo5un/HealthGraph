import SwiftUI
import Charts

struct RecordTrendView: View {
    let records: [HealthRecord]
    @StateObject private var viewModel = RecordTrendViewModel()
    @Environment(\.dismiss) var dismiss
    @State private var selectedSeries: RecordTrendViewModel.TrendSeries?

    var body: some View {
        NavigationView {
            Group {
                if viewModel.series.isEmpty {
                    emptyState
                } else {
                    seriesList
                }
            }
            .navigationTitle("趋势分析")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("关闭") { dismiss() }
                }
            }
            .onAppear { viewModel.load(from: records) }
            .sheet(item: $selectedSeries) { series in
                TrendDetailView(series: series)
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "chart.xyaxis.line")
                .font(.system(size: 56))
                .foregroundColor(.blue.opacity(0.35))
            Text("暂无趋势数据")
                .font(.title3.bold())
            Text("上传至少两份包含相同检验项目的报告后，即可自动生成趋势图。")
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
        }
    }

    private var seriesList: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                summaryBanner
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
                    .padding(.bottom, 8)

                LazyVStack(spacing: 12) {
                    ForEach(viewModel.series) { series in
                        TrendCard(series: series)
                            .onTapGesture { selectedSeries = series }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }
        }
        .background(Color(.systemGroupedBackground))
    }

    private var summaryBanner: some View {
        HStack(spacing: 16) {
            summaryCell(
                value: "\(viewModel.series.count)",
                label: "可分析指标",
                color: .blue
            )
            Divider().frame(height: 32)
            summaryCell(
                value: "\(viewModel.series.filter { $0.isCurrentlyAbnormal }.count)",
                label: "当前异常",
                color: .orange
            )
            Divider().frame(height: 32)
            summaryCell(
                value: "\(records.filter { !$0.extractedItems.isEmpty }.count)",
                label: "有效报告",
                color: .green
            )
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 16)
        .background(Color(.systemBackground))
        .cornerRadius(14)
        .shadow(color: .black.opacity(0.05), radius: 6, x: 0, y: 2)
    }

    private func summaryCell(value: String, label: String, color: Color) -> some View {
        VStack(spacing: 3) {
            Text(value)
                .font(.system(size: 22, weight: .bold))
                .foregroundColor(color)
            Text(label)
                .font(.system(size: 11))
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Trend Card

struct TrendCard: View {
    let series: RecordTrendViewModel.TrendSeries

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header row
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(series.name)
                        .font(.system(size: 16, weight: .semibold))
                    Text("\(series.points.count)份报告 · \(series.unit)")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 3) {
                    if let latest = series.latestPoint {
                        HStack(spacing: 4) {
                            Text(String(format: "%.1f", latest.value))
                                .font(.system(size: 20, weight: .bold))
                                .foregroundColor(latest.isAbnormal ? .orange : .primary)
                            Text(series.unit)
                                .font(.system(size: 12))
                                .foregroundColor(.secondary)
                                .padding(.top, 5)
                        }
                    }
                    if let change = series.changeFromPrevious {
                        changeBadge(change)
                    }
                }
            }

            // Sparkline
            sparkline
                .frame(height: 60)

            // Date range footer
            HStack {
                if let first = series.points.first, let last = series.points.last {
                    Text(first.date, style: .date)
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                    Spacer()
                    Image(systemName: "arrow.right")
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                    Spacer()
                    Text(last.date, style: .date)
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
            }
        }
        .padding(16)
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 6, x: 0, y: 2)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(series.isCurrentlyAbnormal ? Color.orange.opacity(0.4) : Color.clear, lineWidth: 1.5)
        )
    }

    private func changeBadge(_ change: Double) -> some View {
        let isUp = change > 0
        let pct = abs(change * 100)
        return HStack(spacing: 2) {
            Image(systemName: isUp ? "arrow.up" : "arrow.down")
                .font(.system(size: 10, weight: .semibold))
            Text(String(format: "%.1f%%", pct))
                .font(.system(size: 11, weight: .medium))
        }
        .foregroundColor(isUp ? .red : .green)
        .padding(.horizontal, 6)
        .padding(.vertical, 2)
        .background((isUp ? Color.red : Color.green).opacity(0.1))
        .cornerRadius(6)
    }

    private var sparkline: some View {
        let color: Color = series.isCurrentlyAbnormal ? .orange : .blue
        return Chart {
            if let ref = series.referenceRange {
                let minDate = series.points.first?.date ?? Date()
                let maxDate = series.points.last?.date ?? Date()
                RectangleMark(
                    xStart: .value("s", minDate),
                    xEnd: .value("e", maxDate),
                    yStart: .value("min", ref.min),
                    yEnd: .value("max", ref.max)
                )
                .foregroundStyle(color.opacity(0.07))
            }

            ForEach(series.points) { point in
                LineMark(
                    x: .value("日期", point.date),
                    y: .value("数值", point.value)
                )
                .foregroundStyle(color)
                .interpolationMethod(.catmullRom)
                .lineStyle(StrokeStyle(lineWidth: 2))

                PointMark(
                    x: .value("日期", point.date),
                    y: .value("数值", point.value)
                )
                .foregroundStyle(point.isAbnormal ? .orange : color)
                .symbolSize(40)
            }
        }
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
    }
}

// MARK: - Trend Detail View

struct TrendDetailView: View {
    let series: RecordTrendViewModel.TrendSeries
    @Environment(\.dismiss) var dismiss
    @State private var selectedRange: RangeOption = .all
    @State private var selectedPoint: RecordTrendViewModel.TrendPoint?

    enum RangeOption: String, CaseIterable {
        case month = "30天"
        case quarter = "90天"
        case all = "全部"

        func filter(_ points: [RecordTrendViewModel.TrendPoint]) -> [RecordTrendViewModel.TrendPoint] {
            guard self != .all else { return points }
            let days = self == .month ? 30 : 90
            let cutoff = Calendar.current.date(byAdding: .day, value: -days, to: Date())!
            return points.filter { $0.date >= cutoff }
        }
    }

    var displayed: [RecordTrendViewModel.TrendPoint] { selectedRange.filter(series.points) }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 16) {
                    Picker("范围", selection: $selectedRange) {
                        ForEach(RangeOption.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal, 16)

                    chartCard
                        .padding(.horizontal, 16)

                    statsCard
                        .padding(.horizontal, 16)

                    historyCard
                        .padding(.horizontal, 16)

                    Spacer(minLength: 20)
                }
                .padding(.top, 12)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle(series.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("关闭") { dismiss() }
                }
            }
        }
    }

    private var chartCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            if displayed.isEmpty {
                HStack {
                    Spacer()
                    Text("该时间段无数据")
                        .font(.system(size: 14))
                        .foregroundColor(.secondary)
                        .padding(.vertical, 40)
                    Spacer()
                }
            } else {
                Chart {
                    if let ref = series.referenceRange {
                        let minDate = displayed.first?.date ?? Date()
                        let maxDate = displayed.last?.date ?? Date()
                        RectangleMark(
                            xStart: .value("s", minDate),
                            xEnd: .value("e", maxDate),
                            yStart: .value("min", ref.min),
                            yEnd: .value("max", ref.max)
                        )
                        .foregroundStyle(Color.blue.opacity(0.08))
                    }

                    ForEach(displayed) { point in
                        LineMark(
                            x: .value("日期", point.date),
                            y: .value("数值", point.value)
                        )
                        .foregroundStyle(Color.blue)
                        .interpolationMethod(.catmullRom)
                        .lineStyle(StrokeStyle(lineWidth: 2.5))

                        AreaMark(
                            x: .value("日期", point.date),
                            y: .value("数值", point.value)
                        )
                        .foregroundStyle(Color.blue.opacity(0.07))
                        .interpolationMethod(.catmullRom)

                        PointMark(
                            x: .value("日期", point.date),
                            y: .value("数值", point.value)
                        )
                        .foregroundStyle(point.isAbnormal ? Color.orange : Color.blue)
                        .symbolSize(selectedPoint?.id == point.id ? 120 : 60)
                    }

                    if let sel = selectedPoint {
                        RuleMark(x: .value("日期", sel.date))
                            .foregroundStyle(Color.secondary.opacity(0.4))
                            .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 3]))
                    }
                }
                .frame(height: 220)
                .chartXAxis {
                    AxisMarks(values: .automatic(desiredCount: 4)) { _ in
                        AxisGridLine()
                        AxisValueLabel(format: .dateTime.month().day())
                    }
                }
                .chartYAxis {
                    AxisMarks { _ in
                        AxisGridLine()
                        AxisValueLabel()
                    }
                }
                .chartOverlay { proxy in
                    GeometryReader { geo in
                        Rectangle().fill(.clear).contentShape(Rectangle())
                            .gesture(DragGesture(minimumDistance: 0)
                                .onChanged { value in
                                    let origin = geo[proxy.plotFrame!].origin
                                    let x = value.location.x - origin.x
                                    if let date: Date = proxy.value(atX: x) {
                                        selectedPoint = displayed.min(by: {
                                            abs($0.date.timeIntervalSince(date)) < abs($1.date.timeIntervalSince(date))
                                        })
                                    }
                                }
                                .onEnded { _ in
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                                        withAnimation { selectedPoint = nil }
                                    }
                                }
                            )
                    }
                }

                // Selected point callout
                if let sel = selectedPoint {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(sel.date, style: .date)
                                .font(.system(size: 12))
                                .foregroundColor(.secondary)
                            Text(sel.recordTitle)
                                .font(.system(size: 12))
                                .foregroundColor(.secondary)
                                .lineLimit(1)
                        }
                        Spacer()
                        Text(String(format: "%.1f %@", sel.value, series.unit))
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(sel.isAbnormal ? .orange : .primary)
                        if sel.isAbnormal {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(.orange)
                        }
                    }
                    .padding(.horizontal, 4)
                    .transition(.opacity)
                }

                if let ref = series.referenceRange {
                    HStack(spacing: 16) {
                        HStack(spacing: 4) {
                            Circle().fill(Color.blue).frame(width: 8, height: 8)
                            Text("实测值")
                                .font(.system(size: 11))
                                .foregroundColor(.secondary)
                        }
                        HStack(spacing: 4) {
                            Rectangle()
                                .fill(Color.blue.opacity(0.15))
                                .frame(width: 14, height: 10)
                                .cornerRadius(2)
                            Text("参考范围 \(String(format: "%.1f", ref.min))–\(String(format: "%.1f", ref.max))")
                                .font(.system(size: 11))
                                .foregroundColor(.secondary)
                        }
                        HStack(spacing: 4) {
                            Circle().fill(Color.orange).frame(width: 8, height: 8)
                            Text("异常")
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
        .animation(.easeInOut(duration: 0.2), value: selectedPoint?.id)
    }

    private var statsCard: some View {
        let pts = displayed
        guard !pts.isEmpty else { return AnyView(EmptyView()) }
        let values = pts.map(\.value)
        let mn = values.min()!
        let mx = values.max()!
        let avg = values.reduce(0, +) / Double(values.count)
        let abnormal = pts.filter(\.isAbnormal).count

        return AnyView(
            HStack(spacing: 0) {
                StatItem(title: "最低", value: String(format: "%.1f", mn), unit: series.unit, color: .blue)
                Divider().frame(height: 40)
                StatItem(title: "最高", value: String(format: "%.1f", mx), unit: series.unit, color: .red)
                Divider().frame(height: 40)
                StatItem(title: "均值", value: String(format: "%.1f", avg), unit: series.unit, color: .green)
                Divider().frame(height: 40)
                StatItem(title: "异常", value: "\(abnormal)", unit: "次", color: abnormal > 0 ? .orange : .secondary)
            }
            .padding(.vertical, 12)
            .background(Color(.systemBackground))
            .cornerRadius(16)
            .shadow(color: .black.opacity(0.05), radius: 6, x: 0, y: 2)
        )
    }

    private var historyCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("历史数据")
                .font(.system(size: 15, weight: .semibold))

            VStack(spacing: 0) {
                ForEach(Array(displayed.reversed().enumerated()), id: \.offset) { index, point in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(point.date, style: .date)
                                .font(.system(size: 13))
                                .foregroundColor(.secondary)
                            Text(point.recordTitle)
                                .font(.system(size: 11))
                                .foregroundColor(.secondary)
                                .lineLimit(1)
                        }
                        Spacer()
                        HStack(spacing: 4) {
                            Text(String(format: "%.1f", point.value))
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundColor(point.isAbnormal ? .orange : .primary)
                            Text(series.unit)
                                .font(.system(size: 12))
                                .foregroundColor(.secondary)
                            if point.isAbnormal {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .font(.system(size: 12))
                                    .foregroundColor(.orange)
                            }
                        }
                    }
                    .padding(.vertical, 10)
                    .padding(.horizontal, 16)

                    if index < displayed.count - 1 {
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
