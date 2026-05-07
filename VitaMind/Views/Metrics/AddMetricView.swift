import SwiftUI

struct AddMetricView: View {
    @Environment(\.dismiss) var dismiss
    let memberId: UUID
    let onSave: (HealthMetric) -> Void

    @State private var metricType = HealthMetric.MetricType.bloodPressure
    @State private var valueText = ""
    @State private var secondaryValueText = ""  // for BP diastolic
    @State private var date = Date()
    @State private var notes = ""
    @State private var showValidationError = false
    @State private var validationMessage = ""

    var body: some View {
        NavigationView {
            Form {
                Section("指标类型") {
                    Picker("选择指标", selection: $metricType) {
                        ForEach(HealthMetric.MetricType.allCases, id: \.self) { type in
                            Label(type.rawValue, systemImage: type.icon).tag(type)
                        }
                    }

                    // Normal range hint
                    HStack {
                        Image(systemName: "info.circle")
                            .foregroundColor(.blue)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("正常参考范围")
                                .font(.system(size: 12))
                                .foregroundColor(.secondary)
                            Text("\(metricType.normalRange.min, specifier: "%.1f") - \(metricType.normalRange.max, specifier: "%.1f") \(metricType.defaultUnit)")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(.primary)
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section("数值录入") {
                    if metricType == .bloodPressure {
                        VStack(spacing: 12) {
                            HStack {
                                Text("收缩压")
                                    .frame(width: 60, alignment: .leading)
                                TextField("如：120", text: $valueText)
                                    .keyboardType(.decimalPad)
                                Text("mmHg")
                                    .foregroundColor(.secondary)
                            }
                            HStack {
                                Text("舒张压")
                                    .frame(width: 60, alignment: .leading)
                                TextField("如：80", text: $secondaryValueText)
                                    .keyboardType(.decimalPad)
                                Text("mmHg")
                                    .foregroundColor(.secondary)
                            }
                        }
                    } else {
                        HStack {
                            Text(metricType.rawValue)
                                .foregroundColor(.secondary)
                            Spacer()
                            TextField("输入数值", text: $valueText)
                                .keyboardType(.decimalPad)
                                .multilineTextAlignment(.trailing)
                            Text(metricType.defaultUnit)
                                .foregroundColor(.secondary)
                        }
                    }

                    // Live preview
                    if !valueText.isEmpty {
                        HStack {
                            Image(systemName: metricType.icon)
                                .foregroundColor(metricType.chartColor)
                            Text("预览：")
                                .foregroundColor(.secondary)

                            if let value = Double(valueText) {
                                let isAbnormal =
                                    value < metricType.normalRange.min
                                    || value > metricType.normalRange.max
                                Text(
                                    metricType == .bloodPressure && !secondaryValueText.isEmpty
                                        ? "\(valueText)/\(secondaryValueText) mmHg"
                                        : "\(valueText) \(metricType.defaultUnit)"
                                )
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundColor(isAbnormal ? .orange : .primary)

                                if isAbnormal {
                                    Image(systemName: "exclamationmark.triangle.fill")
                                        .foregroundColor(.orange)
                                        .font(.system(size: 13))
                                }
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }

                Section("记录时间") {
                    DatePicker(
                        "测量时间",
                        selection: $date,
                        in: ...Date(),
                        displayedComponents: [.date, .hourAndMinute]
                    )
                    .environment(\.locale, Locale(identifier: "zh_CN"))
                }

                Section("备注") {
                    TextField("如：饭前测量、运动后测量等", text: $notes, axis: .vertical)
                        .lineLimit(3, reservesSpace: false)
                }
            }
            .navigationTitle("记录指标")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("保存") { saveMetric() }
                        .bold()
                }
            }
            .alert(validationMessage, isPresented: $showValidationError) {
                Button("确定", role: .cancel) {}
            }
        }
    }

    func saveMetric() {
        guard let value = Double(valueText), !valueText.isEmpty else {
            validationMessage = "请输入有效的数值"
            showValidationError = true
            return
        }

        if metricType == .bloodPressure && secondaryValueText.isEmpty {
            validationMessage = "请同时输入舒张压"
            showValidationError = true
            return
        }

        let secondaryValue = Double(secondaryValueText)

        let metric = HealthMetric(
            memberId: memberId,
            type: metricType,
            date: date,
            value: value,
            secondaryValue: secondaryValue,
            unit: metricType.defaultUnit,
            notes: notes
        )

        onSave(metric)
        dismiss()
    }
}

#Preview {
    AddMetricView(memberId: UUID()) { _ in }
}
