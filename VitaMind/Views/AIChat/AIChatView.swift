import SwiftUI

struct AIChatView: View {
    let memberId: UUID
    @StateObject private var viewModel = AIChatViewModel()
    @State private var metricsVM: MetricsViewModel?
    @EnvironmentObject var appViewModel: AppViewModel
    @FocusState private var isInputFocused: Bool
    @State private var scrollProxy: ScrollViewProxy?

    let quickQuestions = [
        "血压偏高怎么办",
        "血糖偏高怎么办",
        "如何解读化验单",
        "用药注意事项",
        "如何改善睡眠",
        "胆固醇高怎么办",
    ]

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Chat messages
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 12) {
                            ForEach(viewModel.messages) { message in
                                ChatBubble(message: message)
                                    .id(message.id)
                            }

                            if viewModel.isLoading {
                                TypingIndicator()
                                    .id("typing")
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                    }
                    .onChange(of: viewModel.messages.count) { _ in
                        withAnimation {
                            if viewModel.isLoading {
                                proxy.scrollTo("typing", anchor: .bottom)
                            } else if let lastId = viewModel.messages.last?.id {
                                proxy.scrollTo(lastId, anchor: .bottom)
                            }
                        }
                    }
                    .onChange(of: viewModel.isLoading) { _ in
                        withAnimation {
                            proxy.scrollTo("typing", anchor: .bottom)
                        }
                    }
                }

                // Quick question chips (show when input is not focused and chat is short)
                if !isInputFocused && viewModel.messages.count < 4 {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(quickQuestions, id: \.self) { question in
                                Button(action: {
                                    viewModel.inputText = question
                                    sendMessage()
                                }) {
                                    Text(question)
                                        .font(.system(size: 13))
                                        .foregroundColor(.blue)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 7)
                                        .background(Color.blue.opacity(0.1))
                                        .cornerRadius(16)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 16)
                                                .stroke(Color.blue.opacity(0.3), lineWidth: 1)
                                        )
                                }
                                .buttonStyle(PlainButtonStyle())
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                    }
                    .background(Color(.systemBackground))
                }

                Divider()

                // Input bar
                HStack(spacing: 12) {
                    TextField("输入健康问题...", text: $viewModel.inputText, axis: .vertical)
                        .textFieldStyle(.plain)
                        .font(.system(size: 15))
                        .lineLimit(1...4)
                        .keyboardType(.default)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(Color(.systemGroupedBackground))
                        .cornerRadius(22)
                        .focused($isInputFocused)
                        .onSubmit {
                            sendMessage()
                        }

                    Button(action: sendMessage) {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.system(size: 34))
                            .foregroundColor(
                                viewModel.inputText.trimmingCharacters(in: .whitespaces).isEmpty
                                    ? .secondary : .blue
                            )
                    }
                    .disabled(
                        viewModel.inputText.trimmingCharacters(in: .whitespaces).isEmpty
                            || viewModel.isLoading
                    )
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(Color(.systemBackground))
            }
            .navigationTitle("AI健康助手")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: clearChat) {
                        Image(systemName: "trash")
                            .foregroundColor(.secondary)
                    }
                }
            }
            .onAppear {
                metricsVM = MetricsViewModel(memberId: memberId)
            }
        }
    }

    func sendMessage() {
        let member = appViewModel.selectedMember
        let metrics = metricsVM?.metrics ?? []
        viewModel.sendMessage(member, metrics: metrics)
    }

    func clearChat() {
        viewModel.messages = []
        viewModel.messages.append(AIChatViewModel.ChatMessage(
            content: "您好！我是您的AI健康助手。有什么健康问题需要解答吗？",
            isUser: false
        ))
    }
}

struct ChatBubble: View {
    let message: AIChatViewModel.ChatMessage

    var body: some View {
        HStack(alignment: .bottom, spacing: 8) {
            if message.isUser {
                Spacer(minLength: 60)
            } else {
                // AI avatar
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [.blue, .cyan],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 32, height: 32)
                    Image(systemName: "brain.head.profile")
                        .font(.system(size: 14))
                        .foregroundColor(.white)
                }
            }

            VStack(alignment: message.isUser ? .trailing : .leading, spacing: 4) {
                Text(message.content)
                    .font(.system(size: 15))
                    .foregroundColor(message.isUser ? .white : .primary)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(
                        message.isUser
                            ? LinearGradient(
                                colors: [.blue, Color(red: 0.28, green: 0.62, blue: 1.0)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                            : LinearGradient(
                                colors: [Color(.systemBackground), Color(.systemBackground)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                    )
                    .cornerRadius(18)
                    .shadow(
                        color: message.isUser ? .blue.opacity(0.25) : .black.opacity(0.06),
                        radius: 4, x: 0, y: 2
                    )

                Text(message.timestamp, style: .time)
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
            }

            if !message.isUser {
                Spacer(minLength: 60)
            }
        }
    }
}

struct TypingIndicator: View {
    @State private var phase = 0

    var body: some View {
        HStack(alignment: .bottom, spacing: 8) {
            // AI avatar
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [.blue, .cyan],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 32, height: 32)
                Image(systemName: "brain.head.profile")
                    .font(.system(size: 14))
                    .foregroundColor(.white)
            }

            HStack(spacing: 5) {
                ForEach(0..<3) { index in
                    Circle()
                        .fill(Color.secondary)
                        .frame(width: 8, height: 8)
                        .scaleEffect(phase == index ? 1.3 : 1.0)
                        .animation(
                            .easeInOut(duration: 0.4).repeatForever().delay(Double(index) * 0.15),
                            value: phase
                        )
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(Color(.systemBackground))
            .cornerRadius(18)
            .shadow(color: .black.opacity(0.06), radius: 4, x: 0, y: 2)

            Spacer(minLength: 60)
        }
        .onAppear {
            withAnimation {
                phase = 1
            }
        }
    }
}

#Preview {
    AIChatView(memberId: UUID())
        .environmentObject(AppViewModel())
}
