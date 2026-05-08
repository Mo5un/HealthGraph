import SwiftUI

struct ReportsView: View {
    let memberId: UUID
    @EnvironmentObject var appViewModel: AppViewModel
    @State private var metricsVM: MetricsViewModel?
    @State private var recordsVM: RecordsViewModel?
    @State private var selectedPeriod: ReportPeriod = .monthly
    @State private var generatedPDFData: Data?
    @State private var isGenerating = false
    @State private var showShareSheet = false
    @State private var showGenerateSuccess = false

    enum ReportPeriod: String, CaseIterable {
        case weekly = "本周"
        case monthly = "本月"
        case quarterly = "本季度"
        case yearly = "本年"

        var days: Int {
            switch self {
            case .weekly: return 7
            case .monthly: return 30
            case .quarterly: return 90
            case .yearly: return 365
            }
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Period selector
                Picker("报告周期", selection: $selectedPeriod) {
                    ForEach(ReportPeriod.allCases, id: \.self) { period in
                        Text(period.rawValue).tag(period)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 16)
                .padding(.top, 12)

                // Member info card
                if let member = appViewModel.selectedMember {
                    memberCard(member: member)
                        .padding(.horizontal, 16)
                }

                // Stats summary
                if let metricsVM = metricsVM {
                    metricsStatsCard(vm: metricsVM)
                        .padding(.horizontal, 16)
                }

                if let recordsVM = recordsVM {
                    recordsStatsCard(vm: recordsVM)
                        .padding(.horizontal, 16)
                }

                // Generate button
                generateSection
                    .padding(.horizontal, 16)

                Spacer(minLength: 20)
            }
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("健康报告")
        .onAppear {
            metricsVM = MetricsViewModel(memberId: memberId)
            recordsVM = RecordsViewModel(memberId: memberId)
        }
        .sheet(isPresented: $showShareSheet) {
            if let data = generatedPDFData {
                ShareSheetView(data: data)
            }
        }
        .alert("报告已生成", isPresented: $showGenerateSuccess) {
            Button("分享报告") {
                showShareSheet = true
            }
            Button("稍后", role: .cancel) {}
        } message: {
            Text("健康报告已生成，可以分享给医生或保存到文件。")
        }
    }

    func memberCard(member: FamilyMember) -> some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [.blue, .cyan],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 56, height: 56)

                if let avatarData = member.avatarData, let uiImage = UIImage(data: avatarData) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 56, height: 56)
                        .clipShape(Circle())
                } else {
                    Text(String(member.name.prefix(1)))
                        .font(.system(size: 22, weight: .bold))
                        .foregroundColor(.white)
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(member.name)
                    .font(.system(size: 17, weight: .semibold))
                Text("\(member.age)岁 · \(member.gender.rawValue)")
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
                Text("\(selectedPeriod.rawValue)健康报告")
                    .font(.system(size: 13))
                    .foregroundColor(.blue)
            }

            Spacer()

            Image(systemName: "doc.richtext.fill")
                .font(.system(size: 28))
                .foregroundColor(.blue.opacity(0.6))
        }
        .padding(16)
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 6, x: 0, y: 2)
    }

    func metricsStatsCard(vm: MetricsViewModel) -> some View {
        let cutoff = Calendar.current.date(byAdding: .day, value: -selectedPeriod.days, to: Date())!
        let periodMetrics = vm.metrics.filter { $0.date >= cutoff }

        return VStack(alignment: .leading, spacing: 12) {
            Label("健康指标", systemImage: "chart.xyaxis.line")
                .font(.system(size: 15, weight: .semibold))

            if periodMetrics.isEmpty {
                Text("该时间段无健康指标记录")
                    .font(.system(size: 14))
                    .foregroundColor(.secondary)
                    .padding(.vertical, 8)
            } else {
                let grouped = Dictionary(grouping: periodMetrics, by: { $0.type })
                VStack(spacing: 8) {
                    ForEach(Array(grouped.keys).sorted { $0.rawValue < $1.rawValue }, id: \.self) { type in
                        let items = grouped[type]!
                        let latest = items.sorted { $0.date > $1.date }.first!
                        let abnormalCount = items.filter { $0.isAbnormal }.count

                        HStack {
                            Image(systemName: type.icon)
                                .foregroundColor(type.chartColor)
                                .frame(width: 20)

                            Text(type.rawValue)
                                .font(.system(size: 14))

                            Spacer()

                            VStack(alignment: .trailing, spacing: 2) {
                                Text("\(latest.displayValue) \(latest.unit)")
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundColor(latest.isAbnormal ? .orange : .primary)
                                Text("\(items.count)次记录" + (abnormalCount > 0 ? " · \(abnormalCount)次异常" : ""))
                                    .font(.system(size: 11))
                                    .foregroundColor(abnormalCount > 0 ? .orange : .secondary)
                            }
                        }
                        .padding(.vertical, 4)

                        if type != Array(grouped.keys).sorted(by: { $0.rawValue < $1.rawValue }).last {
                            Divider()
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

    func recordsStatsCard(vm: RecordsViewModel) -> some View {
        let cutoff = Calendar.current.date(byAdding: .day, value: -selectedPeriod.days, to: Date())!
        let periodRecords = vm.records.filter { $0.date >= cutoff }
        let grouped = Dictionary(grouping: periodRecords, by: { $0.recordType })

        return VStack(alignment: .leading, spacing: 12) {
            Label("健康档案", systemImage: "doc.text.fill")
                .font(.system(size: 15, weight: .semibold))

            if periodRecords.isEmpty {
                Text("该时间段无健康档案记录")
                    .font(.system(size: 14))
                    .foregroundColor(.secondary)
                    .padding(.vertical, 8)
            } else {
                HStack(spacing: 20) {
                    VStack(spacing: 4) {
                        Text("\(periodRecords.count)")
                            .font(.system(size: 28, weight: .bold))
                            .foregroundColor(.blue)
                        Text("总档案数")
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity)

                    Divider().frame(height: 40)

                    VStack(spacing: 4) {
                        Text("\(grouped.count)")
                            .font(.system(size: 28, weight: .bold))
                            .foregroundColor(.green)
                        Text("档案类型")
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity)

                    Divider().frame(height: 40)

                    VStack(spacing: 4) {
                        let abnormal = periodRecords.filter { !$0.extractedItems.filter { $0.isAbnormal }.isEmpty }
                        Text("\(abnormal.count)")
                            .font(.system(size: 28, weight: .bold))
                            .foregroundColor(abnormal.isEmpty ? .gray : .orange)
                        Text("含异常项")
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                }
                .padding(.vertical, 8)
            }
        }
        .padding(16)
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 6, x: 0, y: 2)
    }

    var generateSection: some View {
        VStack(spacing: 12) {
            Button(action: generateReport) {
                HStack(spacing: 10) {
                    if isGenerating {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                            .scaleEffect(0.9)
                    } else {
                        Image(systemName: "doc.badge.arrow.up.fill")
                            .font(.system(size: 18))
                    }
                    Text(isGenerating ? "生成中..." : "生成\(selectedPeriod.rawValue)健康报告")
                        .font(.system(size: 17, weight: .semibold))
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 54)
                .background(
                    Group {
                        if isGenerating {
                            Color.gray
                        } else {
                            LinearGradient(
                                colors: [.blue, Color(red: 0.28, green: 0.62, blue: 1.0)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        }
                    }
                )
                .cornerRadius(27)
                .shadow(color: .blue.opacity(0.35), radius: 10, x: 0, y: 5)
            }
            .disabled(isGenerating)

            if generatedPDFData != nil {
                Button(action: { showShareSheet = true }) {
                    HStack(spacing: 8) {
                        Image(systemName: "square.and.arrow.up")
                        Text("分享报告")
                    }
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(.blue)
                    .frame(maxWidth: .infinity)
                    .frame(height: 48)
                    .background(Color.blue.opacity(0.1))
                    .cornerRadius(24)
                }
            }

            Text("报告包含健康指标趋势、档案摘要等信息，可导出为PDF分享给医生")
                .font(.system(size: 12))
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(16)
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 6, x: 0, y: 2)
    }

    func generateReport() {
        guard let member = appViewModel.selectedMember else { return }
        isGenerating = true

        DispatchQueue.global(qos: .userInitiated).async {
            let metrics = metricsVM?.metrics ?? []
            let records = recordsVM?.records ?? []
            let data = PDFService.shared.generateHealthReport(
                member: member,
                metrics: metrics,
                records: records
            )

            DispatchQueue.main.async {
                self.isGenerating = false
                self.generatedPDFData = data
                self.showGenerateSuccess = true
            }
        }
    }
}

struct ShareSheetView: UIViewControllerRepresentable {
    let data: Data

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent("健康报告.pdf")
        try? data.write(to: tempURL)
        let vc = UIActivityViewController(activityItems: [tempURL], applicationActivities: nil)
        return vc
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

#Preview {
    NavigationView {
        ReportsView(memberId: UUID())
    }
    .environmentObject(AppViewModel())
}
