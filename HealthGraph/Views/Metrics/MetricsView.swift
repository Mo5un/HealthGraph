import SwiftUI
import Charts

struct MetricsView: View {
    let memberId: UUID
    @StateObject private var viewModel: MetricsViewModel
    @EnvironmentObject var appViewModel: AppViewModel
    @State private var showAddMetric = false
    @State private var selectedMetricType: HealthMetric.MetricType?

    init(memberId: UUID) {
        self.memberId = memberId
        _viewModel = StateObject(wrappedValue: MetricsViewModel(memberId: memberId))
    }

    let columns = [GridItem(.flexible()), GridItem(.flexible())]

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 16) {
                    if viewModel.metrics.isEmpty {
                        emptyState
                    } else {
                        // Summary cards grid
                        summarySection

                        // All metric types
                        allMetricsSection
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle(appViewModel.selectedMember.map { "\($0.name)的指标" } ?? "健康指标")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showAddMetric = true }) {
                        Image(systemName: "plus")
                            .font(.system(size: 17, weight: .semibold))
                    }
                }
            }
            .sheet(isPresented: $showAddMetric) {
                AddMetricView(memberId: memberId) { metric in
                    viewModel.saveMetric(metric)
                }
            }
            .sheet(item: $selectedMetricType) { type in
                MetricChartView(
                    metricType: type,
                    metrics: viewModel.metrics(for: type)
                )
            }
        }
    }

    var emptyState: some View {
        VStack(spacing: 20) {
            Spacer(minLength: 60)
            Image(systemName: "chart.xyaxis.line")
                .font(.system(size: 72))
                .foregroundColor(.blue.opacity(0.35))
            VStack(spacing: 8) {
                Text("还没有健康指标")
                    .font(.title2.bold())
                Text("记录您的健康数据，AI将帮您\n分析健康趋势")
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }
            Button(action: { showAddMetric = true }) {
                Label("添加第一条指标", systemImage: "plus.circle.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 28)
                    .padding(.vertical, 12)
                    .background(Color.blue)
                    .cornerRadius(22)
            }
            .padding(.top, 8)
            Spacer()
        }
    }

    var summarySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("近7天摘要")
                .font(.system(size: 16, weight: .semibold))

            if viewModel.last7DaysSummary.isEmpty {
                Text("近7天无记录")
                    .font(.system(size: 14))
                    .foregroundColor(.secondary)
                    .padding(.vertical, 8)
            } else {
                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(viewModel.last7DaysSummary, id: \.type) { summary in
                        MetricCard(
                            type: summary.type,
                            latest: summary.latest,
                            count: summary.count
                        )
                        .onTapGesture {
                            selectedMetricType = summary.type
                        }
                    }
                }
            }
        }
    }

    var allMetricsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("所有指标")
                .font(.system(size: 16, weight: .semibold))

            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(HealthMetric.MetricType.allCases, id: \.self) { type in
                    if let latest = viewModel.latestMetric(for: type) {
                        MetricCard(
                            type: type,
                            latest: latest,
                            count: viewModel.metrics(for: type).count
                        )
                        .onTapGesture { selectedMetricType = type }
                    } else {
                        AddMetricCard(type: type) {
                            showAddMetric = true
                        }
                    }
                }
            }
        }
    }
}

extension HealthMetric.MetricType: Identifiable {
    public var id: String { rawValue }
}

struct MetricCard: View {
    let type: HealthMetric.MetricType
    let latest: HealthMetric
    let count: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                ZStack {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(type.chartColor.opacity(0.15))
                        .frame(width: 36, height: 36)
                    Image(systemName: type.icon)
                        .font(.system(size: 16))
                        .foregroundColor(type.chartColor)
                }
                Spacer()
                if latest.isAbnormal {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 13))
                        .foregroundColor(.orange)
                }
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(latest.displayValue)
                    .font(.system(size: 22, weight: .bold))
                    .foregroundColor(latest.isAbnormal ? .orange : .primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(latest.unit)
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
            }

            HStack {
                Text(type.rawValue)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.secondary)
                Spacer()
                Text("\(count)条")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
            }
        }
        .padding(14)
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 6, x: 0, y: 2)
    }
}

struct AddMetricCard: View {
    let type: HealthMetric.MetricType
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color(.systemGroupedBackground))
                        .frame(width: 36, height: 36)
                    Image(systemName: type.icon)
                        .font(.system(size: 16))
                        .foregroundColor(.secondary)
                }

                Text(type.rawValue)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.secondary)

                Text("点击添加")
                    .font(.system(size: 11))
                    .foregroundColor(.blue)
            }
            .frame(maxWidth: .infinity)
            .padding(14)
            .background(Color(.systemBackground))
            .cornerRadius(16)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color(.separator), lineWidth: 1)
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
}

#Preview {
    MetricsView(memberId: UUID())
}
