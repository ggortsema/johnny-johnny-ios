import SwiftUI

struct AssistantView: View {
    @ObservedObject var viewModel: AssistantViewModel
    @ObservedObject var authSession: AuthSession
    let configuration: AppConfiguration

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @State private var settingsPresented = false
    @State private var isHoldingMicrophone = false
    @State private var clearConfirmationPresented = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                header
                Divider().overlay(Color.white.opacity(0.07))
                transcript
            }
            .background(Color.clear)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                composer
            }
            .toolbar(.hidden, for: .navigationBar)
        }
        .sheet(isPresented: $settingsPresented) {
            SettingsView(
                viewModel: viewModel,
                authSession: authSession,
                settings: viewModel.settings,
                configuration: configuration
            )
            .preferredColorScheme(.dark)
        }
        .confirmationDialog(
            "Clear the local transcript?",
            isPresented: $clearConfirmationPresented,
            titleVisibility: .visible
        ) {
            Button("Clear transcript", role: .destructive) {
                Task { await viewModel.clearConversation() }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This removes the conversation stored on this iPhone. It does not change server state.")
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: dynamicTypeSize.isAccessibilitySize ? 10 : 0) {
            HStack(spacing: 12) {
                JohnnyJohnnyMark(size: 42)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Johnny-Johnny")
                        .font(.headline)
                        .foregroundStyle(.white)
                    modelMenu
                }
                Spacer(minLength: 8)
                if !dynamicTypeSize.isAccessibilitySize {
                    StatusPill(state: viewModel.state)
                }
                settingsButton
            }

            if dynamicTypeSize.isAccessibilitySize {
                StatusPill(state: viewModel.state)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 11)
        .background(Color.jjBackground.opacity(0.92))
    }

    private var settingsButton: some View {
        Button {
            settingsPresented = true
        } label: {
            Image(systemName: "gearshape.fill")
                .font(.body.weight(.semibold))
                .frame(width: 44, height: 44)
                .background(Color.jjPanel, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
        .foregroundStyle(Color.jjSoftText)
        .accessibilityLabel("Settings")
    }

    @ViewBuilder
    private var modelMenu: some View {
        if viewModel.models.isEmpty {
            Text("Server default model")
                .font(.caption2)
                .foregroundStyle(Color.jjMutedText)
        } else {
            Menu {
                ForEach(viewModel.models) { model in
                    Button {
                        viewModel.selectModel(model.id)
                    } label: {
                        if model.id == viewModel.selectedModelID {
                            Label(model.label, systemImage: "checkmark")
                        } else {
                            Text(model.label)
                        }
                    }
                }
            } label: {
                HStack(spacing: 4) {
                    Text(viewModel.models.first(where: { $0.id == viewModel.selectedModelID })?.label ?? "Model")
                    Image(systemName: "chevron.down")
                        .font(.system(size: 8, weight: .bold))
                }
                .font(.caption2.weight(.semibold))
                .foregroundStyle(Color.jjAccent)
            }
        }
    }

    private var transcript: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 20) {
                    if viewModel.messages.isEmpty {
                        welcomeCard
                    }

                    ForEach(viewModel.messages) { message in
                        MessageBubble(
                            message: message,
                            isSpeaking: viewModel.isSpeaking && message.role == .assistant,
                            onCopy: { viewModel.copy(message) },
                            onSpeak: { viewModel.speak(message) },
                            onStopSpeaking: { viewModel.stopSpeaking() },
                            onRetry: { Task { await viewModel.retry(message) } }
                        )
                        .id(message.id)
                    }

                    if viewModel.state == .thinking || viewModel.state == .sending {
                        thinkingRow
                    }

                    if let error = viewModel.lastError {
                        ErrorCard(error: error) {
                            viewModel.dismissError()
                        }
                    }

                    Color.clear
                        .frame(height: 1)
                        .id("transcript-bottom")
                }
                .padding(.horizontal, 16)
                .padding(.top, 22)
                .padding(.bottom, 24)
            }
            .scrollDismissesKeyboard(.interactively)
            .onChange(of: viewModel.messages.count) { _ in
                withAnimation(.easeOut(duration: 0.25)) {
                    proxy.scrollTo("transcript-bottom", anchor: .bottom)
                }
            }
            .onChange(of: viewModel.state) { _ in
                if viewModel.state == .thinking || viewModel.state == .review {
                    withAnimation(.easeOut(duration: 0.25)) {
                        proxy.scrollTo("transcript-bottom", anchor: .bottom)
                    }
                }
            }
        }
    }

    private var welcomeCard: some View {
        VStack(spacing: 14) {
            Image(systemName: "waveform.and.mic")
                .font(.system(size: 34, weight: .medium))
                .foregroundStyle(Color.jjAccent)
                .frame(width: 70, height: 70)
                .background(Color.jjAccent.opacity(0.10), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            Text("How can Johnny-Johnny help?")
                .font(.title2.bold())
                .foregroundStyle(.white)
            Text("Press and hold the microphone to dictate, or type a message below. Your visible transcript stays on this iPhone.")
                .font(.body)
                .multilineTextAlignment(.center)
                .foregroundStyle(Color.jjSoftText)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) {
                    suggestion("What should we work on next?")
                    suggestion("Explain the architecture.")
                }
                VStack(spacing: 8) {
                    suggestion("What should we work on next?")
                    suggestion("Explain the architecture.")
                }
            }
        }
        .padding(22)
        .frame(maxWidth: .infinity)
        .background(Color.jjPanel.opacity(0.82), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(Color.white.opacity(0.07))
        }
    }

    private func suggestion(_ text: String) -> some View {
        Button {
            viewModel.draft = text
        } label: {
            Text(text)
                .font(.caption.weight(.semibold))
                .lineLimit(2)
                .frame(maxWidth: .infinity, minHeight: 42)
                .padding(.horizontal, 8)
                .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
        .foregroundStyle(Color.jjSoftText)
    }

    private var thinkingRow: some View {
        HStack(spacing: 10) {
            Image(systemName: "sparkles")
                .foregroundStyle(Color.jjAccent)
            HStack(spacing: 5) {
                ForEach(0..<3, id: \.self) { index in
                    Circle()
                        .fill(Color.jjAccent)
                        .frame(width: 6, height: 6)
                        .opacity(index == 1 ? 0.45 : 0.9)
                }
            }
            Text(viewModel.state.title)
                .font(.caption)
                .foregroundStyle(Color.jjMutedText)
            Spacer()
        }
        .padding(14)
        .background(Color.jjPanel, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private var composer: some View {
        VStack(spacing: 10) {
            if viewModel.state == .listening || viewModel.state == .transcribing {
                liveVoiceCard
            }

            if viewModel.state == .review {
                reviewHeading
            }

            HStack(alignment: .bottom, spacing: 10) {
                TextField("Message Johnny-Johnny", text: $viewModel.draft, axis: .vertical)
                    .lineLimit(1...5)
                    .textFieldStyle(.plain)
                    .font(.body)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .background(Color.jjPanel, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 15, style: .continuous)
                            .stroke(viewModel.state == .review ? Color.jjAccent.opacity(0.38) : Color.white.opacity(0.08))
                    }
                    .submitLabel(.send)
                    .onSubmit {
                        guard viewModel.canSend else { return }
                        Task { await viewModel.sendDraft() }
                    }

                Button {
                    Task { await viewModel.sendDraft() }
                } label: {
                    Image(systemName: "arrow.up")
                        .font(.headline.weight(.black))
                        .frame(width: 46, height: 46)
                        .background(
                            viewModel.canSend ? Color.jjAccent : Color.jjRaisedPanel,
                            in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                        )
                        .foregroundStyle(viewModel.canSend ? Color.jjBackground : Color.jjMutedText)
                }
                .buttonStyle(.plain)
                .disabled(!viewModel.canSend)
                .accessibilityLabel("Send message")
            }

            HStack(spacing: 14) {
                if viewModel.state == .review {
                    Button("Cancel transcript") {
                        viewModel.cancelVoiceReview()
                    }
                    .buttonStyle(.borderless)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.jjMutedText)
                } else {
                    Text(viewModel.isHandsFreeListening ? (viewModel.settings.sendOnRelease ? "Speak, then pause for two seconds to send" : "Tap Stop when finished") : (viewModel.settings.sendOnRelease ? "Press, speak, and release to send" : "Press and hold to talk"))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.jjMutedText)
                }

                Spacer()

                if viewModel.isSpeaking {
                    Button {
                        viewModel.stopSpeaking()
                    } label: {
                        Label("Stop voice", systemImage: "stop.fill")
                    }
                    .font(.caption.weight(.semibold))
                    .buttonStyle(.plain)
                    .foregroundStyle(Color.jjAccent)
                }

                microphoneControl
            }
        }
        .padding(.horizontal, 14)
        .padding(.top, 12)
        .padding(.bottom, 10)
        .background(.ultraThinMaterial)
        .overlay(alignment: .top) {
            Divider().overlay(Color.white.opacity(0.08))
        }
    }

    private var microphoneControl: some View {
        ZStack {
            Circle()
                .fill(viewModel.isListening ? Color.jjDanger : Color.jjAccent)
            Circle()
                .stroke(Color.white.opacity(0.22), lineWidth: 1)
            Image(systemName: viewModel.isListening ? "stop.fill" : "mic.fill")
                .font(.system(size: 25, weight: .bold))
                .foregroundStyle(Color.jjBackground)
        }
        .frame(width: 68, height: 68)
        .shadow(color: (viewModel.isListening ? Color.jjDanger : Color.jjAccent).opacity(0.24), radius: 16, y: 7)
        .scaleEffect(isHoldingMicrophone ? 0.94 : 1)
        .contentShape(Circle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    guard !isHoldingMicrophone else { return }
                    isHoldingMicrophone = true
                    if viewModel.isHandsFreeListening {
                        viewModel.stopVoiceCapture()
                    } else {
                        viewModel.beginPressToTalk()
                    }
                }
                .onEnded { _ in
                    isHoldingMicrophone = false
                    viewModel.endPressToTalk()
                }
        )
        .accessibilityElement()
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel(viewModel.isListening ? "Stop listening" : "Talk to Johnny-Johnny")
        .accessibilityHint("Double tap to start hands-free listening. Press and hold for push-to-talk.")
        .accessibilityAction {
            viewModel.toggleHandsFreeListening()
        }
    }

    private var liveVoiceCard: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: viewModel.state == .transcribing ? "text.bubble.fill" : "waveform")
                .symbolEffect(.variableColor.iterative, isActive: viewModel.state == .listening)
                .foregroundStyle(Color.jjAccent)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 5) {
                Text(viewModel.state.title)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Color.jjAccent)
                Text(viewModel.liveTranscript.isEmpty ? "Start speaking…" : viewModel.liveTranscript)
                    .font(.body)
                    .foregroundStyle(viewModel.liveTranscript.isEmpty ? Color.jjMutedText : Color.white)
                    .lineLimit(3)
            }
            Spacer(minLength: 4)
            if viewModel.state == .listening {
                Button("Stop") {
                    viewModel.stopVoiceCapture()
                }
                .font(.caption.weight(.bold))
                .buttonStyle(.bordered)
                .tint(Color.jjDanger)
            }
        }
        .padding(13)
        .background(Color.jjPanel, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .stroke(Color.jjAccent.opacity(0.22))
        }
    }

    private var reviewHeading: some View {
        HStack {
            Label("Review and edit before sending", systemImage: "pencil")
                .font(.caption.weight(.bold))
                .foregroundStyle(Color.jjAccent)
            Spacer()
            Button("Cancel") {
                viewModel.cancelVoiceReview()
            }
            .font(.caption.weight(.semibold))
            .buttonStyle(.plain)
            .foregroundStyle(Color.jjMutedText)
        }
    }
}
