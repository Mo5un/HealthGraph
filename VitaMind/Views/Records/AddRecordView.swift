import SwiftUI
import PhotosUI

struct AddRecordView: View {
    @Environment(\.dismiss) var dismiss
    let memberId: UUID
    let existingRecord: HealthRecord?
    let onSave: (HealthRecord) -> Void

    @State private var title = ""
    @State private var recordType = HealthRecord.RecordType.checkup
    @State private var date = Date()
    @State private var hospital = ""
    @State private var doctor = ""
    @State private var notes = ""
    @State private var selectedPhotos: [PhotosPickerItem] = []
    @State private var imageDataList: [Data] = []
    @State private var ocrText = ""
    @State private var extractedItems: [HealthRecord.ExtractedItem] = []
    @State private var isProcessingOCR = false
    @State private var showValidationError = false
    @State private var showPhotoOptions = false
    @State private var showCamera = false

    init(existingRecord: HealthRecord? = nil, memberId: UUID, onSave: @escaping (HealthRecord) -> Void) {
        self.existingRecord = existingRecord
        self.memberId = memberId
        self.onSave = onSave

        if let r = existingRecord {
            _title = State(initialValue: r.title)
            _recordType = State(initialValue: r.recordType)
            _date = State(initialValue: r.date)
            _hospital = State(initialValue: r.hospital)
            _doctor = State(initialValue: r.doctor)
            _notes = State(initialValue: r.notes)
            _imageDataList = State(initialValue: r.imageData)
            _ocrText = State(initialValue: r.ocrText)
            _extractedItems = State(initialValue: r.extractedItems)
        }
    }

    var body: some View {
        NavigationView {
            Form {
                Section("基本信息") {
                    HStack {
                        Text("档案名称")
                        Spacer()
                        TextField("如：年度体检报告", text: $title)
                            .multilineTextAlignment(.trailing)
                    }

                    Picker("档案类型", selection: $recordType) {
                        ForEach(HealthRecord.RecordType.allCases, id: \.self) { type in
                            Label(type.rawValue, systemImage: type.icon).tag(type)
                        }
                    }

                    DatePicker("日期", selection: $date, displayedComponents: .date)
                        .environment(\.locale, Locale(identifier: "zh_CN"))

                    HStack {
                        Text("医院")
                        Spacer()
                        TextField("就诊医院", text: $hospital)
                            .multilineTextAlignment(.trailing)
                    }

                    HStack {
                        Text("医生")
                        Spacer()
                        TextField("主治医生", text: $doctor)
                            .multilineTextAlignment(.trailing)
                    }
                }

                Section("档案图片") {
                    HStack(spacing: 12) {
                        PhotosPicker(
                            selection: $selectedPhotos,
                            maxSelectionCount: 10,
                            matching: .images
                        ) {
                            Label("从相册选择", systemImage: "photo.on.rectangle")
                                .font(.system(size: 15))
                                .foregroundColor(.blue)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(Color.blue.opacity(0.08))
                                .cornerRadius(10)
                        }
                        .onChange(of: selectedPhotos) { items in
                            Task {
                                var newData: [Data] = []
                                for item in items {
                                    if let data = try? await item.loadTransferable(type: Data.self) {
                                        newData.append(data)
                                    }
                                }
                                await MainActor.run {
                                    imageDataList = newData
                                }
                            }
                        }

                        Button(action: { showCamera = true }) {
                            Label("拍照上传", systemImage: "camera")
                                .font(.system(size: 15))
                                .foregroundColor(.blue)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(Color.blue.opacity(0.08))
                                .cornerRadius(10)
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))

                    if !imageDataList.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(Array(imageDataList.enumerated()), id: \.offset) { index, data in
                                    if let image = UIImage(data: data) {
                                        ZStack(alignment: .topTrailing) {
                                            Image(uiImage: image)
                                                .resizable()
                                                .scaledToFill()
                                                .frame(width: 80, height: 80)
                                                .clipShape(RoundedRectangle(cornerRadius: 8))

                                            Button(action: {
                                                imageDataList.remove(at: index)
                                            }) {
                                                Image(systemName: "xmark.circle.fill")
                                                    .font(.system(size: 18))
                                                    .foregroundColor(.white)
                                                    .shadow(radius: 2)
                                            }
                                            .offset(x: 4, y: -4)
                                        }
                                    }
                                }
                            }
                            .padding(.vertical, 4)
                        }

                        // OCR button
                        Button(action: performOCR) {
                            HStack(spacing: 8) {
                                if isProcessingOCR {
                                    ProgressView()
                                        .scaleEffect(0.8)
                                } else {
                                    Image(systemName: "text.viewfinder")
                                }
                                Text(isProcessingOCR ? "识别中..." : "智能识别文字（OCR）")
                            }
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(isProcessingOCR ? Color.gray : Color.blue)
                            .cornerRadius(10)
                        }
                        .disabled(isProcessingOCR)
                    }
                }

                if !extractedItems.isEmpty {
                    Section("识别结果（可编辑）") {
                        ForEach($extractedItems) { $item in
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text(item.name)
                                        .font(.system(size: 14, weight: .medium))
                                    Spacer()
                                    Toggle("", isOn: $item.isAbnormal)
                                        .labelsHidden()
                                        .scaleEffect(0.8)
                                }
                                HStack(spacing: 12) {
                                    TextField("数值", text: $item.value)
                                        .font(.system(size: 14))
                                        .keyboardType(.decimalPad)
                                    Text(item.unit)
                                        .font(.system(size: 13))
                                        .foregroundColor(.secondary)
                                    Spacer()
                                    Text("参考: \(item.referenceRange)")
                                        .font(.system(size: 11))
                                        .foregroundColor(.secondary)
                                }
                            }
                            .padding(.vertical, 2)
                        }
                    }
                }

                if !ocrText.isEmpty {
                    Section("识别文本") {
                        Text(ocrText)
                            .font(.system(size: 13))
                            .foregroundColor(.secondary)
                            .lineLimit(6)
                    }
                }

                Section("备注") {
                    TextField("添加备注信息", text: $notes, axis: .vertical)
                        .lineLimit(4, reservesSpace: false)
                }
            }
            .navigationTitle(existingRecord == nil ? "添加档案" : "编辑档案")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("保存") { saveRecord() }
                        .bold()
                }
            }
            .alert("请填写档案名称", isPresented: $showValidationError) {
                Button("确定", role: .cancel) {}
            }
            .fullScreenCover(isPresented: $showCamera) {
                CameraMultiCaptureView { images in
                    let newData = images.compactMap { $0.jpegData(compressionQuality: 0.85) }
                    imageDataList.append(contentsOf: newData)
                }
            }
        }
    }

    func performOCR() {
        guard !imageDataList.isEmpty else { return }
        isProcessingOCR = true
        ocrText = ""
        extractedItems = []

        var allText = ""
        var processedCount = 0

        for data in imageDataList {
            if let image = UIImage(data: data) {
                OCRService.shared.extractText(from: image) { text in
                    allText += text + "\n"
                    processedCount += 1

                    if processedCount == self.imageDataList.count {
                        self.ocrText = allText.trimmingCharacters(in: .whitespacesAndNewlines)
                        self.extractedItems = OCRService.shared.extractHealthValues(from: allText)
                        self.isProcessingOCR = false
                    }
                }
            } else {
                processedCount += 1
                if processedCount == imageDataList.count {
                    self.isProcessingOCR = false
                }
            }
        }
    }

    func saveRecord() {
        guard !title.trimmingCharacters(in: .whitespaces).isEmpty else {
            showValidationError = true
            return
        }

        var record = existingRecord ?? HealthRecord(
            memberId: memberId,
            title: "",
            recordType: .other,
            date: Date(),
            hospital: "",
            doctor: "",
            notes: "",
            imageData: [],
            ocrText: "",
            extractedItems: []
        )

        record.title = title.trimmingCharacters(in: .whitespaces)
        record.recordType = recordType
        record.date = date
        record.hospital = hospital
        record.doctor = doctor
        record.notes = notes
        record.imageData = imageDataList
        record.ocrText = ocrText
        record.extractedItems = extractedItems

        onSave(record)
        dismiss()
    }
}

#Preview {
    AddRecordView(memberId: UUID()) { _ in }
}
