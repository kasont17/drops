import SwiftUI

// MARK: - Ben Avatar (reusable)

struct BenAvatar: View {
    var size: CGFloat = 36

    var body: some View {
        Image("ben-avatar")
            .resizable()
            .aspectRatio(contentMode: .fill)
            .frame(width: size, height: size)
            .clipShape(Circle())
    }
}

// MARK: - AI Chat View

struct AIChatView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(AppRouter.self) private var router
    @Environment(PaletteStore.self) private var store
    let paletteId: UUID

    @State private var inputText = ""

    var body: some View {
        VStack(spacing: 0) {
            // Drag Handle
            RoundedRectangle(cornerRadius: 3)
                .fill(Color.dropTextSecondary.opacity(0.3))
                .frame(width: 36, height: 5)
                .padding(.top, DropSpacing.md)
                .padding(.bottom, DropSpacing.lg)

            // Header
            AgentHeader(onClose: { dismiss() })
                .padding(.horizontal, DropSpacing.screenMargin)
                .padding(.bottom, DropSpacing.lg)

            // Chat Thread
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: DropSpacing.lg) {
                        ForEach(store.chatMessages) { message in
                            ChatBubble(message: message)
                                .id(message.id)
                        }

                        if store.isAIThinking {
                            AIThinkingIndicator()
                        }
                    }
                    .padding(.horizontal, DropSpacing.screenMargin)
                    .padding(.bottom, DropSpacing.lg)
                }
                .onChange(of: store.chatMessages.count) { _, _ in
                    if let lastMessage = store.chatMessages.last {
                        withAnimation {
                            proxy.scrollTo(lastMessage.id, anchor: .bottom)
                        }
                    }
                }
            }

            // Thought starters (above input)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: DropSpacing.sm) {
                    AgentChip(text: "Find spots nearby") {
                        sendQuickMessage("Find some great spots nearby for our plan")
                    }
                    AgentChip(text: "Build itinerary") {
                        dismiss()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                            router.navigate(to: .timeline(paletteId: paletteId))
                        }
                    }
                    AgentChip(text: "Start a vote") {
                        Task {
                            let roundId = await store.startVoteRound()
                            dismiss()
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                                router.navigate(to: .voteRound(roundId: roundId))
                            }
                        }
                    }
                }
                .padding(.horizontal, DropSpacing.screenMargin)
            }
            .padding(.bottom, DropSpacing.sm)

            // Input Bar
            ChatInputBar(
                text: $inputText,
                onSend: { sendMessage() }
            )
            .padding(.horizontal, DropSpacing.screenMargin)
            .padding(.bottom, DropSpacing.lg)
        }
        .background(Color.dropBackground)
        .presentationDetents([.large])
        .presentationDragIndicator(.hidden)
        .task {
            await store.loadChat(paletteId: paletteId)
        }
    }

    private func sendMessage() {
        guard !inputText.isEmpty else { return }
        let text = inputText
        inputText = ""

        Task {
            await store.sendChatMessage(text)
        }
    }

    private func sendQuickMessage(_ text: String) {
        Task {
            await store.sendChatMessage(text)
        }
    }
}

// MARK: - Agent Header

struct AgentHeader: View {
    let onClose: () -> Void

    var body: some View {
        HStack {
            HStack(spacing: DropSpacing.md) {
                BenAvatar(size: 36)

                Text("Ben")
                    .font(.dropTitle3)
                    .foregroundColor(.dropTextPrimary)
            }

            Spacer()

            Button(action: onClose) {
                Image("icon-xmark")
                    .renderingMode(.template)
                    .resizable()
                    .frame(width: 14, height: 14)
                    .foregroundColor(.dropTextSecondary)
                    .frame(width: 32, height: 32)
                    .background(Color.dropSurface)
                    .clipShape(Circle())
            }
        }
    }
}

struct AgentChip: View {
    let text: String
    var action: (() -> Void)? = nil

    var body: some View {
        Button {
            action?()
        } label: {
            Text(text)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.dropTextPrimary)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(Color.dropSurface)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.dropDivider, lineWidth: 1)
                )
        }
    }
}

// MARK: - Chat Bubble

struct ChatBubble: View {
    let message: ChatDisplayMessage

    var body: some View {
        HStack(alignment: .top, spacing: DropSpacing.sm) {
            if message.role == .ai {
                BenAvatar(size: 28)
            }

            if message.role == .user {
                Spacer(minLength: 60)
            }

            VStack(alignment: message.role == .user ? .trailing : .leading, spacing: DropSpacing.md) {
                Text(message.content)
                    .font(.dropBody)
                    .foregroundColor(message.role == .user ? .dropTextPrimary : .white)
                    .padding(DropSpacing.lg)
                    .background {
                        if message.role == .user {
                            Color.dropSurface
                        } else {
                            LinearGradient.dropAI
                        }
                    }
                    .cornerRadius(DropRadius.md)

                if let suggestions = message.suggestions, message.role == .ai {
                    VStack(spacing: DropSpacing.sm) {
                        ForEach(suggestions) { suggestion in
                            SuggestionCard(suggestion: suggestion)
                        }
                    }
                }
            }

            if message.role == .ai {
                Spacer(minLength: 40)
            }
        }
    }
}

// MARK: - Suggestion Card

struct SuggestionCard: View {
    let suggestion: ChatTileSuggestion
    @State private var isAdded = false

    var body: some View {
        HStack(spacing: DropSpacing.md) {
            AsyncImage(url: suggestion.imageURL) { image in
                image.resizable().aspectRatio(contentMode: .fill)
            } placeholder: {
                Rectangle().fill(Color.dropDivider)
            }
            .frame(width: 56, height: 56)
            .cornerRadius(DropRadius.sm)

            VStack(alignment: .leading, spacing: DropSpacing.xs) {
                Text(suggestion.title)
                    .font(.dropCallout)
                    .foregroundColor(.dropTextPrimary)

                if let description = suggestion.description {
                    Text(description)
                        .font(.dropCaption1)
                        .foregroundColor(.dropTextSecondary)
                        .lineLimit(2)
                }
            }

            Spacer()

            Button {
                withAnimation(.spring(response: 0.3)) {
                    isAdded = true
                }
            } label: {
                if isAdded {
                    Image("icon-checkmark")
                        .renderingMode(.template)
                        .resizable()
                        .frame(width: 20, height: 20)
                        .foregroundColor(.dropSuccess)
                        .frame(width: 28, height: 28)
                        .background(Color.dropSuccess.opacity(0.15))
                        .clipShape(Circle())
                } else {
                    Image("icon-plus")
                        .renderingMode(.template)
                        .resizable()
                        .frame(width: 16, height: 16)
                        .foregroundColor(.dropAccentSolid)
                        .frame(width: 28, height: 28)
                        .background(Color.dropAccentSolid.opacity(0.15))
                        .clipShape(Circle())
                }
            }
            .disabled(isAdded)
        }
        .padding(DropSpacing.md)
        .background(Color.dropSurface)
        .cornerRadius(DropRadius.md)
        .dropShadow(.sm)
    }
}

// MARK: - AI Thinking Indicator

struct AIThinkingIndicator: View {
    @State private var dotPhase = 0

    var body: some View {
        HStack(alignment: .top, spacing: DropSpacing.sm) {
            BenAvatar(size: 28)

            HStack(spacing: 6) {
                ForEach(0..<3, id: \.self) { index in
                    Circle()
                        .fill(Color.white)
                        .frame(width: 8, height: 8)
                        .scaleEffect(dotPhase == index ? 1.2 : 0.8)
                        .opacity(dotPhase == index ? 1.0 : 0.4)
                }
            }
            .padding(DropSpacing.lg)
            .background(LinearGradient.dropAI)
            .cornerRadius(DropRadius.md)

            Spacer(minLength: 60)
        }
        .onAppear {
            Timer.scheduledTimer(withTimeInterval: 0.4, repeats: true) { timer in
                withAnimation(.easeInOut(duration: 0.3)) {
                    dotPhase = (dotPhase + 1) % 3
                }
            }
        }
    }
}

// MARK: - Chat Input Bar

struct ChatInputBar: View {
    @Binding var text: String
    let onSend: () -> Void

    var body: some View {
        HStack(spacing: DropSpacing.md) {
            TextField("Ask Ben anything...", text: $text)
                .font(.dropBody)
                .foregroundColor(.dropTextPrimary)
                .padding(.horizontal, DropSpacing.lg)
                .padding(.vertical, DropSpacing.md)
                .background(Color.dropSurface)
                .cornerRadius(DropRadius.pill(height: 48))

            Button(action: onSend) {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.system(size: 32))
                    .foregroundColor(text.isEmpty ? .dropDivider : .dropAccentSolid)
            }
            .disabled(text.isEmpty)
        }
    }
}

// MARK: - Models

struct ChatTileSuggestion: Identifiable {
    let id = UUID()
    let title: String
    let description: String?
    let imageURL: URL?
}
