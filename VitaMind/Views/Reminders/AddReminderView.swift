import SwiftUI

struct AddReminderView: View {
    @Environment(\.dismiss) var dismiss
    let memberId: UUID
    let onSave: (ReminderItem) -> Void

    @State private var title = ""
    @State private var reminderType = ReminderItem.ReminderType.medication
    @State private var time = Date()
    @State private var repeatFrequency = ReminderItem.RepeatFrequency.daily
    @State private var notes = ""
    @State private var showMedicationFields = true

    // Medication fields
    @State private var medicationName = ""
    @State private var medicationDosage = ""
    @State private var medicationInstructions = ""

    @State private var showValidationError = false

    var body: some View {
        NavigationView {
            Form {
                Section("基本设置") {
                    Picker("提醒类型", selection: $reminderType) {
                        ForEach(ReminderItem.ReminderType.allCases, id: \.self) { type in
                            Label(type.rawValue, systemImage: type.icon).tag(type)
                        }
                    }
                    .onChange(of: reminderType) { type in
                        showMedicationFields = (type == .medication)
                        if title.isEmpty {
                            title = type.rawValue
                        }
                    }

                    HStack {
                        Text("提醒名称")
                        Spacer()
                        TextField("提醒标题", text: $title)
                            .multilineTextAlignment(.trailing)
                    }
                }

                Section("时间设置") {
                    DatePicker(
                        "提醒时间",
                        selection: $time,
                        displayedComponents: .hourAndMinute
                    )
                    .environment(\.locale, Locale(identifier: "zh_CN"))

                    Picker("重复频率", selection: $repeatFrequency) {
                        ForEach(ReminderItem.RepeatFrequency.allCases, id: \.self) { freq in
                            Text(freq.rawValue).tag(freq)
                        }
                    }
                }

                if reminderType == .medication || showMedicationFields {
                    Section("药物信息") {
                        HStack {
                            Text("药物名称")
                            Spacer()
                            TextField("如：阿司匹林", text: $medicationName)
                                .multilineTextAlignment(.trailing)
                        }

                        HStack {
                            Text("剂量")
                            Spacer()
                            TextField("如：100mg", text: $medicationDosage)
                                .multilineTextAlignment(.trailing)
                        }

                        HStack {
                            Text("服药说明")
                            Spacer()
                            TextField("如：饭后服用", text: $medicationInstructions)
                                .multilineTextAlignment(.trailing)
                        }
                    }
                }

                if reminderType == .feeding {
                    Section("喂养详情") {
                        HStack {
                            Text("喂养方式")
                            Spacer()
                            TextField("如：母乳、配方奶", text: $notes)
                                .multilineTextAlignment(.trailing)
                        }

                        // Common feeding intervals
                        VStack(alignment: .leading, spacing: 8) {
                            Text("常用间隔参考")
                                .font(.system(size: 13))
                                .foregroundColor(.secondary)
                            HStack(spacing: 8) {
                                ForEach(["每2小时", "每3小时", "每4小时"], id: \.self) { interval in
                                    Button(interval) {
                                        notes = interval
                                    }
                                    .font(.system(size: 12))
                                    .foregroundColor(.blue)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(Color.blue.opacity(0.1))
                                    .cornerRadius(10)
                                }
                            }
                        }
                    }
                }

                Section("备注") {
                    if reminderType != .feeding {
                        TextField("添加备注（可选）", text: $notes, axis: .vertical)
                            .lineLimit(3, reservesSpace: false)
                    }
                }

                // Preview
                Section("预览") {
                    HStack(spacing: 12) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 12)
                                .fill(Color.orange.opacity(0.15))
                                .frame(width: 46, height: 46)
                            Image(systemName: reminderType.icon)
                                .font(.system(size: 20))
                                .foregroundColor(.orange)
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            Text(title.isEmpty ? reminderType.rawValue : title)
                                .font(.system(size: 15, weight: .medium))
                            HStack(spacing: 4) {
                                Text(time, style: .time)
                                    .font(.system(size: 12))
                                    .foregroundColor(.secondary)
                                Text("·")
                                    .foregroundColor(.secondary)
                                Text(repeatFrequency.rawValue)
                                    .font(.system(size: 12))
                                    .foregroundColor(.secondary)
                            }
                        }

                        Spacer()
                    }
                    .padding(.vertical, 4)
                }
            }
            .navigationTitle("添加提醒")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("保存") { saveReminder() }
                        .bold()
                }
            }
            .alert("请填写提醒名称", isPresented: $showValidationError) {
                Button("确定", role: .cancel) {}
            }
            .onAppear {
                title = reminderType.rawValue
                showMedicationFields = (reminderType == .medication)
            }
        }
    }

    func saveReminder() {
        let finalTitle = title.trimmingCharacters(in: .whitespaces)
        guard !finalTitle.isEmpty else {
            showValidationError = true
            return
        }

        var medicationInfo: ReminderItem.MedicationInfo? = nil
        if reminderType == .medication && !medicationName.isEmpty {
            medicationInfo = ReminderItem.MedicationInfo(
                name: medicationName,
                dosage: medicationDosage,
                instructions: medicationInstructions
            )
        }

        let reminder = ReminderItem(
            memberId: memberId,
            title: finalTitle,
            type: reminderType,
            time: time,
            repeatFrequency: repeatFrequency,
            isActive: true,
            notes: notes,
            medication: medicationInfo
        )

        onSave(reminder)
        dismiss()
    }
}

#Preview {
    AddReminderView(memberId: UUID()) { _ in }
}
