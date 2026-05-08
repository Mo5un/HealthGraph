import SwiftUI

struct RecordsView: View {
    let memberId: UUID
    @StateObject private var viewModel: RecordsViewModel
    @EnvironmentObject var appViewModel: AppViewModel
    @State private var showAddRecord = false
    @State private var showTrend = false

    init(memberId: UUID) {
        self.memberId = memberId
        _viewModel = StateObject(wrappedValue: RecordsViewModel(memberId: memberId))
    }

    var body: some View {
        NavigationView {
            ZStack(alignment: .bottomTrailing) {
                VStack(spacing: 0) {
                    // Search bar
                    HStack(spacing: 8) {
                        Image(systemName: "magnifyingglass")
                            .foregroundColor(.secondary)
                        TextField("搜索档案", text: $viewModel.searchText)
                    }
                    .padding(10)
                    .background(Color(.systemGroupedBackground))
                    .cornerRadius(10)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)

                    // Filter chips
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            FilterChip(
                                title: "全部",
                                isSelected: viewModel.selectedType == nil,
                                color: .blue
                            ) {
                                viewModel.selectedType = nil
                            }

                            ForEach(HealthRecord.RecordType.allCases, id: \.self) { type in
                                FilterChip(
                                    title: type.rawValue,
                                    isSelected: viewModel.selectedType == type,
                                    color: .blue
                                ) {
                                    viewModel.selectedType = viewModel.selectedType == type ? nil : type
                                }
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 6)
                    }

                    // Records list
                    if viewModel.filteredRecords.isEmpty {
                        Spacer()
                        VStack(spacing: 16) {
                            Image(systemName: viewModel.records.isEmpty ? "doc.badge.plus" : "magnifyingglass")
                                .font(.system(size: 56))
                                .foregroundColor(.blue.opacity(0.4))
                            Text(viewModel.records.isEmpty ? "还没有健康档案" : "没有找到相关档案")
                                .font(.title3.bold())
                                .foregroundColor(.secondary)
                            if viewModel.records.isEmpty {
                                Text("点击右下角按钮添加第一份健康档案")
                                    .font(.body)
                                    .foregroundColor(.secondary)
                                    .multilineTextAlignment(.center)
                            }
                        }
                        Spacer()
                    } else {
                        List {
                            ForEach(viewModel.groupedRecords, id: \.type) { group in
                                Section {
                                    ForEach(group.records) { record in
                                        NavigationLink(destination: RecordDetailView(record: record, viewModel: viewModel)) {
                                            RecordRow(record: record)
                                        }
                                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                            Button(role: .destructive) {
                                                viewModel.deleteRecord(record)
                                            } label: {
                                                Label("删除", systemImage: "trash.fill")
                                            }
                                        }
                                    }
                                } header: {
                                    HStack(spacing: 6) {
                                        Image(systemName: group.type.icon)
                                            .font(.system(size: 12))
                                        Text(group.type.rawValue)
                                            .font(.system(size: 13, weight: .semibold))
                                    }
                                    .foregroundColor(.blue)
                                }
                            }
                        }
                        .listStyle(.insetGrouped)
                    }
                }

                // FAB
                Button(action: { showAddRecord = true }) {
                    Image(systemName: "plus")
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(width: 56, height: 56)
                        .background(Color.blue)
                        .clipShape(Circle())
                        .shadow(color: .blue.opacity(0.4), radius: 8, x: 0, y: 4)
                }
                .padding(.trailing, 20)
                .padding(.bottom, 24)
            }
            .navigationTitle(appViewModel.selectedMember.map { "\($0.name)的档案" } ?? "健康档案")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showTrend = true }) {
                        Image(systemName: "chart.xyaxis.line")
                    }
                    .disabled(viewModel.records.filter { !$0.extractedItems.isEmpty }.count < 2)
                }
            }
            .sheet(isPresented: $showTrend) {
                RecordTrendView(records: viewModel.records)
            }
            .sheet(isPresented: $showAddRecord) {
                AddRecordView(memberId: memberId) { record in
                    viewModel.saveRecord(record)
                }
            }
        }
    }
}

struct FilterChip: View {
    let title: String
    let isSelected: Bool
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 13, weight: isSelected ? .semibold : .regular))
                .foregroundColor(isSelected ? .white : .primary)
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .background(isSelected ? color : Color(.systemGroupedBackground))
                .cornerRadius(16)
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(isSelected ? color : Color.clear, lineWidth: 1)
                )
        }
        .buttonStyle(PlainButtonStyle())
        .animation(.spring(response: 0.3), value: isSelected)
    }
}

struct RecordRow: View {
    let record: HealthRecord

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(Color.blue.opacity(0.12))
                    .frame(width: 44, height: 44)
                Image(systemName: record.recordType.icon)
                    .font(.system(size: 20))
                    .foregroundColor(.blue)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(record.title)
                    .font(.system(size: 15, weight: .medium))
                    .lineLimit(1)

                HStack(spacing: 6) {
                    if !record.hospital.isEmpty {
                        Text(record.hospital)
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                    }
                    if !record.doctor.isEmpty {
                        if !record.hospital.isEmpty { Text("·").foregroundColor(.secondary).font(.system(size: 12)) }
                        Text(record.doctor)
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                    }
                }

                if !record.extractedItems.isEmpty {
                    HStack(spacing: 4) {
                        let abnormal = record.extractedItems.filter { $0.isAbnormal }
                        if !abnormal.isEmpty {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.system(size: 10))
                                .foregroundColor(.orange)
                            Text("\(abnormal.count)项异常")
                                .font(.system(size: 11))
                                .foregroundColor(.orange)
                        } else {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 10))
                                .foregroundColor(.green)
                            Text("指标正常")
                                .font(.system(size: 11))
                                .foregroundColor(.green)
                        }
                    }
                }
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Text(record.date, style: .date)
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
                if !record.imageData.isEmpty {
                    Image(systemName: "photo.fill")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    RecordsView(memberId: UUID())
}
