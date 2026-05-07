import SwiftUI
import PhotosUI

struct AddMemberView: View {
    @Environment(\.dismiss) var dismiss
    let existingMember: FamilyMember?
    let onSave: (FamilyMember) -> Void

    @State private var name = ""
    @State private var dateOfBirth = Calendar.current.date(byAdding: .year, value: -30, to: Date()) ?? Date()
    @State private var gender = FamilyMember.Gender.male
    @State private var height = ""
    @State private var weight = ""
    @State private var bloodType: FamilyMember.BloodType? = nil
    @State private var emergencyContact = ""
    @State private var emergencyPhone = ""
    @State private var allergyHistory = ""
    @State private var medicalHistory = ""
    @State private var currentMedications = ""
    @State private var insuranceNumber = ""
    @State private var isMainAccount = false
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var avatarData: Data?
    @State private var showValidationError = false

    init(existingMember: FamilyMember? = nil, onSave: @escaping (FamilyMember) -> Void) {
        self.existingMember = existingMember
        self.onSave = onSave

        if let m = existingMember {
            _name = State(initialValue: m.name)
            _dateOfBirth = State(initialValue: m.dateOfBirth)
            _gender = State(initialValue: m.gender)
            _height = State(initialValue: m.height.map { String(Int($0)) } ?? "")
            _weight = State(initialValue: m.weight.map { String(format: "%.1f", $0) } ?? "")
            _bloodType = State(initialValue: m.bloodType)
            _emergencyContact = State(initialValue: m.emergencyContact)
            _emergencyPhone = State(initialValue: m.emergencyPhone)
            _allergyHistory = State(initialValue: m.allergyHistory)
            _medicalHistory = State(initialValue: m.medicalHistory)
            _currentMedications = State(initialValue: m.currentMedications.joined(separator: "、"))
            _insuranceNumber = State(initialValue: m.insuranceNumber)
            _isMainAccount = State(initialValue: m.isMainAccount)
            _avatarData = State(initialValue: m.avatarData)
        }
    }

    var body: some View {
        NavigationView {
            Form {
                // Avatar section
                Section {
                    HStack {
                        Spacer()
                        VStack(spacing: 12) {
                            PhotosPicker(selection: $selectedPhoto, matching: .images) {
                                ZStack {
                                    Circle()
                                        .fill(
                                            LinearGradient(
                                                colors: [.blue, .cyan],
                                                startPoint: .topLeading,
                                                endPoint: .bottomTrailing
                                            )
                                        )
                                        .frame(width: 80, height: 80)

                                    if let data = avatarData, let image = UIImage(data: data) {
                                        Image(uiImage: image)
                                            .resizable()
                                            .scaledToFill()
                                            .frame(width: 80, height: 80)
                                            .clipShape(Circle())
                                    } else if !name.isEmpty {
                                        Text(String(name.prefix(1)))
                                            .font(.system(size: 32, weight: .bold))
                                            .foregroundColor(.white)
                                    } else {
                                        Image(systemName: "person.fill")
                                            .font(.system(size: 32))
                                            .foregroundColor(.white)
                                    }

                                    // Camera overlay
                                    Circle()
                                        .fill(Color(.systemBackground))
                                        .frame(width: 26, height: 26)
                                        .overlay(
                                            Image(systemName: "camera.fill")
                                                .font(.system(size: 12))
                                                .foregroundColor(.blue)
                                        )
                                        .offset(x: 26, y: 26)
                                }
                            }
                            .onChange(of: selectedPhoto) { item in
                                Task {
                                    if let data = try? await item?.loadTransferable(type: Data.self) {
                                        avatarData = data
                                    }
                                }
                            }

                            Text("点击更换头像")
                                .font(.system(size: 12))
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                    }
                    .padding(.vertical, 8)
                }

                Section("基本信息") {
                    HStack {
                        Text("姓名")
                        Spacer()
                        TextField("请输入姓名", text: $name)
                            .multilineTextAlignment(.trailing)
                    }

                    DatePicker("出生日期", selection: $dateOfBirth, displayedComponents: .date)
                        .environment(\.locale, Locale(identifier: "zh_CN"))

                    Picker("性别", selection: $gender) {
                        ForEach(FamilyMember.Gender.allCases, id: \.self) { g in
                            Text(g.rawValue).tag(g)
                        }
                    }

                    HStack {
                        Text("身高")
                        Spacer()
                        TextField("cm", text: $height)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 80)
                        Text("cm")
                            .foregroundColor(.secondary)
                    }

                    HStack {
                        Text("体重")
                        Spacer()
                        TextField("kg", text: $weight)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 80)
                        Text("kg")
                            .foregroundColor(.secondary)
                    }

                    Picker("血型", selection: $bloodType) {
                        Text("未设置").tag(Optional<FamilyMember.BloodType>(nil))
                        ForEach(FamilyMember.BloodType.allCases, id: \.self) { bt in
                            Text(bt.rawValue).tag(Optional(bt))
                        }
                    }

                    Toggle("设为主账户", isOn: $isMainAccount)
                }

                Section("紧急联系") {
                    HStack {
                        Text("联系人")
                        Spacer()
                        TextField("紧急联系人姓名", text: $emergencyContact)
                            .multilineTextAlignment(.trailing)
                    }
                    HStack {
                        Text("联系电话")
                        Spacer()
                        TextField("手机号码", text: $emergencyPhone)
                            .keyboardType(.phonePad)
                            .multilineTextAlignment(.trailing)
                    }
                }

                Section("健康档案") {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("过敏史")
                            .font(.system(size: 14))
                            .foregroundColor(.secondary)
                        TextField("如：青霉素过敏、花粉过敏等（无则留空）", text: $allergyHistory, axis: .vertical)
                            .lineLimit(3, reservesSpace: false)
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("既往病史")
                            .font(.system(size: 14))
                            .foregroundColor(.secondary)
                        TextField("如：高血压、糖尿病等（无则留空）", text: $medicalHistory, axis: .vertical)
                            .lineLimit(3, reservesSpace: false)
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("当前用药")
                            .font(.system(size: 14))
                            .foregroundColor(.secondary)
                        TextField("多个药物用顿号分隔（无则留空）", text: $currentMedications, axis: .vertical)
                            .lineLimit(3, reservesSpace: false)
                    }
                }

                Section("医保信息") {
                    HStack {
                        Text("医保编号")
                        Spacer()
                        TextField("医保卡号码", text: $insuranceNumber)
                            .multilineTextAlignment(.trailing)
                    }
                }
            }
            .navigationTitle(existingMember == nil ? "添加成员" : "编辑成员")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("保存") { saveMember() }
                        .bold()
                }
            }
            .alert("请填写姓名", isPresented: $showValidationError) {
                Button("确定", role: .cancel) {}
            }
        }
    }

    func saveMember() {
        guard !name.trimmingCharacters(in: .whitespaces).isEmpty else {
            showValidationError = true
            return
        }

        var member = existingMember ?? FamilyMember(
            name: "",
            dateOfBirth: Date(),
            gender: .male,
            emergencyContact: "",
            emergencyPhone: "",
            allergyHistory: "",
            medicalHistory: "",
            currentMedications: [],
            insuranceNumber: ""
        )

        member.name = name.trimmingCharacters(in: .whitespaces)
        member.dateOfBirth = dateOfBirth
        member.gender = gender
        member.height = Double(height)
        member.weight = Double(weight)
        member.bloodType = bloodType
        member.emergencyContact = emergencyContact
        member.emergencyPhone = emergencyPhone
        member.allergyHistory = allergyHistory
        member.medicalHistory = medicalHistory
        member.currentMedications = currentMedications.components(separatedBy: "、").filter { !$0.isEmpty }
        member.insuranceNumber = insuranceNumber
        member.isMainAccount = isMainAccount
        member.avatarData = avatarData

        onSave(member)
        dismiss()
    }
}

#Preview {
    AddMemberView { _ in }
}
