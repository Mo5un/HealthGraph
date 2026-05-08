import SwiftUI

struct RecordDetailView: View {
    @State var record: HealthRecord
    @ObservedObject var viewModel: RecordsViewModel
    @Environment(\.dismiss) var dismiss
    @State private var showEditSheet = false
    @State private var currentImageIndex = 0
    @State private var showFullOCR = false

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Header info
                headerCard

                // Image carousel
                if !record.imageData.isEmpty {
                    imageCarousel
                }

                // Extracted items table
                if !record.extractedItems.isEmpty {
                    extractedItemsCard
                }

                // OCR text
                if !record.ocrText.isEmpty {
                    ocrTextCard
                }

                // Notes
                if !record.notes.isEmpty {
                    notesCard
                }

                Spacer(minLength: 20)
            }
            .padding(.horizontal, 16)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(record.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("编辑") { showEditSheet = true }
            }
        }
        .sheet(isPresented: $showEditSheet) {
            AddRecordView(existingRecord: record, memberId: record.memberId) { updated in
                record = updated
                viewModel.saveRecord(updated)
            }
        }
    }

    var headerCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14)
                        .fill(Color.blue.opacity(0.12))
                        .frame(width: 56, height: 56)
                    Image(systemName: record.recordType.icon)
                        .font(.system(size: 26))
                        .foregroundColor(.blue)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(record.recordType.rawValue)
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                    Text(record.title)
                        .font(.system(size: 18, weight: .semibold))
                    Text(record.date, style: .date)
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                }

                Spacer()
            }

            Divider()

            HStack(spacing: 24) {
                if !record.hospital.isEmpty {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("医院")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                        Text(record.hospital)
                            .font(.system(size: 14, weight: .medium))
                    }
                }

                if !record.doctor.isEmpty {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("医生")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                        Text(record.doctor)
                            .font(.system(size: 14, weight: .medium))
                    }
                }

                Spacer()
            }
        }
        .padding(16)
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 6, x: 0, y: 2)
    }

    var imageCarousel: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("档案图片", systemImage: "photo.stack.fill")
                    .font(.system(size: 15, weight: .semibold))
                Spacer()
                Text("\(currentImageIndex + 1)/\(record.imageData.count)")
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)

            TabView(selection: $currentImageIndex) {
                ForEach(Array(record.imageData.enumerated()), id: \.offset) { index, data in
                    if let uiImage = UIImage(data: data) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFit()
                            .cornerRadius(10)
                            .padding(.horizontal, 8)
                            .tag(index)
                    }
                }
            }
            .tabViewStyle(.page)
            .frame(height: 260)
            .padding(.bottom, 16)
        }
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 6, x: 0, y: 2)
    }

    var extractedItemsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("识别结果", systemImage: "list.bullet.clipboard.fill")
                    .font(.system(size: 15, weight: .semibold))
                Spacer()
                let abnormalCount = record.extractedItems.filter { $0.isAbnormal }.count
                if abnormalCount > 0 {
                    Text("\(abnormalCount)项异常")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.orange)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.orange.opacity(0.12))
                        .cornerRadius(8)
                } else {
                    Text("全部正常")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.green)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.green.opacity(0.12))
                        .cornerRadius(8)
                }
            }

            // Table header
            HStack {
                Text("项目")
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text("结果")
                    .frame(width: 80, alignment: .trailing)
                Text("单位")
                    .frame(width: 60, alignment: .trailing)
                Text("参考范围")
                    .frame(width: 80, alignment: .trailing)
            }
            .font(.system(size: 11, weight: .semibold))
            .foregroundColor(.secondary)
            .padding(.horizontal, 4)

            Divider()

            VStack(spacing: 8) {
                ForEach(record.extractedItems) { item in
                    HStack {
                        Text(item.name)
                            .font(.system(size: 14))
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Text(item.value)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(item.isAbnormal ? .orange : .primary)
                            .frame(width: 80, alignment: .trailing)
                        Text(item.unit)
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                            .frame(width: 60, alignment: .trailing)
                        Text(item.referenceRange)
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                            .frame(width: 80, alignment: .trailing)
                    }
                    .padding(.horizontal, 4)

                    if item.id != record.extractedItems.last?.id {
                        Divider()
                    }
                }
            }
        }
        .padding(16)
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 6, x: 0, y: 2)
    }

    var ocrTextCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("OCR识别文本", systemImage: "text.viewfinder")
                    .font(.system(size: 15, weight: .semibold))
                Spacer()
                Button(showFullOCR ? "收起" : "展开") {
                    withAnimation { showFullOCR.toggle() }
                }
                .font(.system(size: 13))
                .foregroundColor(.blue)
            }

            Text(record.ocrText)
                .font(.system(size: 13))
                .foregroundColor(.secondary)
                .lineSpacing(4)
                .lineLimit(showFullOCR ? nil : 4)
        }
        .padding(16)
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 6, x: 0, y: 2)
    }

    var notesCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("备注", systemImage: "note.text")
                .font(.system(size: 15, weight: .semibold))

            Text(record.notes)
                .font(.system(size: 14))
                .lineSpacing(4)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 6, x: 0, y: 2)
    }
}

#Preview {
    NavigationView {
        RecordDetailView(
            record: HealthRecord(
                memberId: UUID(),
                title: "年度体检报告",
                recordType: .checkup,
                date: Date(),
                hospital: "协和医院",
                doctor: "王医生",
                notes: "整体健康状况良好",
                imageData: [],
                ocrText: "血红蛋白: 138 g/L\n血糖: 5.2 mmol/L",
                extractedItems: [
                    HealthRecord.ExtractedItem(
                        name: "血红蛋白",
                        value: "138",
                        unit: "g/L",
                        referenceRange: "120-160",
                        isAbnormal: false
                    )
                ]
            ),
            viewModel: RecordsViewModel(memberId: UUID())
        )
    }
}
