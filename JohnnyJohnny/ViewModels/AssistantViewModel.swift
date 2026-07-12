import Combine
import Foundation
import UIKit

@MainActor
final class AssistantViewModel: ObservableObject {
    @Published private(set) var messages: [ConversationMessage] = []
    @Published var draft = ""
    @Published private(set) var liveTranscript = ""
    @Published private(set) var state: InteractionState = .ready
    @Published private(set) var principal: AuthenticatedPrincipal?
    @Published private(set) var models: [AssistantModel] = []
    @Published private(set) var selectedModelID: String?
    @Published private(set) var lastError: JohnnyJohnnyError?
    @Published private(set) var isBootstrapping = false

    let settings: AppSettings
    let network: NetworkMonitor

    private let authSession: AuthSession
    private let apiClient: JohnnyJohnnyAPIClient
    private let transcriptStore: TranscriptStore
    private let speechRecognition: SpeechRecognitionController
    private let speechPlayback: SpeechPlaybackController

    private var cancellables = Set<AnyCancellable>()
    private var didLoadTranscript = false
    private var didBootstrap = false
    private var pressIsDown = false
    private var activeCaptureMode: SpeechRecognitionController.CaptureMode?
    private var voiceStartTask: Task<Void, Never>?
    private var draftBeforeVoice = ""
    private var autoSendVoiceOnFinalTranscript = false

    init(
        authSession: AuthSession,
        apiClient: JohnnyJohnnyAPIClient,
        transcriptStore: TranscriptStore,
        speechRecognition: SpeechRecognitionController,
        speechPlayback: SpeechPlaybackController,
        settings: AppSettings,
        network: NetworkMonitor
    ) {
        self.authSession = authSession
        self.apiClient = apiClient
        self.transcriptStore = transcriptStore
        self.speechRecognition = speechRecognition
        self.speechPlayback = speechPlayback
        self.settings = settings
        self.network = network
        self.selectedModelID = settings.selectedModelID

        speechRecognition.onPartialTranscript = { [weak self] text in
            self?.liveTranscript = text
        }
        speechRecognition.onFinalTranscript = { [weak self] text in
            self?.finishVoiceCapture(with: text)
        }
        speechRecognition.onFailure = { [weak self] error in
            self?.handle(error)
        }
        speechPlayback.onFinished = { [weak self] in
            guard let self else { return }
            if self.state == .speaking {
                self.state = self.network.isOnline ? .ready : .offline
            }
        }
        speechPlayback.onFailure = { [weak self] error in
            self?.handle(error)
        }

        network.$isOnline
            .removeDuplicates()
            .sink { [weak self] online in
                guard let self else { return }
                if online {
                    if self.state == .offline {
                        self.state = .ready
                    }
                    if self.lastError == .offline {
                        self.lastError = nil
                    }
                    if self.authSession.phase == .authenticated {
                        Task { @MainActor [weak self] in
                            await self?.bootstrap()
                        }
                    }
                } else if self.state != .listening && self.state != .transcribing && self.state != .speaking {
                    self.state = .offline
                }
            }
            .store(in: &cancellables)

        NotificationCenter.default.publisher(for: .johnnyJohnnyStartListeningRequested)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                Task { @MainActor [weak self] in
                    await self?.consumePendingActionIfPossible()
                }
            }
            .store(in: &cancellables)
    }

    var canSend: Bool {
        !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !state.isBusy
    }

    var isListening: Bool {
        state == .listening
    }

    var isHandsFreeListening: Bool {
        isListening && activeCaptureMode == .handsFree
    }

    var isPressToTalkListening: Bool {
        isListening && activeCaptureMode == .pressAndHold
    }

    var isSpeaking: Bool {
        speechPlayback.isSpeaking
    }

    func bootstrap() async {
        guard authSession.phase == .authenticated else { return }
        guard !isBootstrapping else { return }
        if didBootstrap {
            await consumePendingActionIfPossible()
            return
        }

        isBootstrapping = true
        lastError = nil
        defer { isBootstrapping = false }

        if !didLoadTranscript {
            do {
                messages = try await transcriptStore.load()
            } catch let error as JohnnyJohnnyError {
                lastError = error
            } catch {
                lastError = .storage(error.localizedDescription)
            }
            didLoadTranscript = true
        }

        do {
            let principal = try await apiClient.whoAmI()
            guard principal.canInvokeAssistant else {
                throw JohnnyJohnnyError.insufficientScope
            }
            self.principal = principal

            do {
                let catalog = try await apiClient.modelCatalog()
                models = catalog.models
                let preferredModelID = catalog.preferredModelID(
                    remembered: settings.selectedModelID
                )
                selectedModelID = preferredModelID
                settings.selectedModelID = preferredModelID
            } catch let error as JohnnyJohnnyError {
                if case .api(let status, _, _) = error, status == 404 {
                    models = []
                    selectedModelID = nil
                } else {
                    throw error
                }
            }

            didBootstrap = true
            state = network.isOnline ? .ready : .offline
            await consumePendingActionIfPossible()
        } catch let error as JohnnyJohnnyError {
            handle(error)
        } catch {
            handle(.unknown(error.localizedDescription))
        }
    }

    func resetForSignedOut() {
        stopSpeaking()
        voiceStartTask?.cancel()
        voiceStartTask = nil
        pressIsDown = false
        autoSendVoiceOnFinalTranscript = false
        speechRecognition.cancel()
        principal = nil
        models = []
        selectedModelID = settings.selectedModelID
        didBootstrap = false
        activeCaptureMode = nil
        liveTranscript = ""
        state = .ready
    }

    func handleSceneActive() async {
        guard authSession.phase == .authenticated else { return }
        await bootstrap()
        await consumePendingActionIfPossible()
    }

    func handleSceneBackgrounded() {
        voiceStartTask?.cancel()
        voiceStartTask = nil
        pressIsDown = false
        autoSendVoiceOnFinalTranscript = false

        guard state == .listening || state == .transcribing else { return }

        let capturedText = liveTranscript.trimmingCharacters(in: .whitespacesAndNewlines)
        speechRecognition.cancel()
        activeCaptureMode = nil
        liveTranscript = ""

        if capturedText.isEmpty {
            draft = draftBeforeVoice
            state = network.isOnline ? .ready : .offline
        } else {
            draft = capturedText
            state = .review
        }
    }

    func selectModel(_ id: String) {
        guard models.contains(where: { $0.id == id }) else { return }
        selectedModelID = id
        settings.selectedModelID = id
    }

    func beginPressToTalk() {
        guard !state.isBusy else { return }
        if isHandsFreeListening {
            stopVoiceCapture()
            return
        }
        guard !isListening else { return }

        pressIsDown = true
        voiceStartTask?.cancel()
        voiceStartTask = Task { [weak self] in
            await self?.startVoiceCapture(mode: .pressAndHold)
        }
    }

    func endPressToTalk() {
        pressIsDown = false
        if isPressToTalkListening {
            autoSendVoiceOnFinalTranscript = settings.sendOnRelease
            stopVoiceCapture()
        } else {
            voiceStartTask?.cancel()
        }
    }

    func toggleHandsFreeListening() {
        if isListening {
            stopVoiceCapture()
            return
        }
        voiceStartTask?.cancel()
        autoSendVoiceOnFinalTranscript = settings.sendOnRelease
        voiceStartTask = Task { [weak self] in
            await self?.startVoiceCapture(mode: .handsFree)
        }
    }

    func stopVoiceCapture() {
        guard isListening else { return }
        state = .transcribing
        speechRecognition.stop()
        Haptics.listeningStopped()
    }

    func cancelVoiceReview() {
        voiceStartTask?.cancel()
        voiceStartTask = nil
        pressIsDown = false
        autoSendVoiceOnFinalTranscript = false
        speechRecognition.cancel()
        liveTranscript = ""
        draft = draftBeforeVoice
        activeCaptureMode = nil
        state = network.isOnline ? .ready : .offline
    }

    func sendDraft() async {
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        await performSend(text: text, retrying: nil)
    }

    func retry(_ message: ConversationMessage) async {
        guard message.role == .user, message.deliveryState == .failed else { return }
        await performSend(text: message.text, retrying: message.id)
    }

    func copy(_ message: ConversationMessage) {
        UIPasteboard.general.string = message.text
        Haptics.success()
    }

    func speak(_ message: ConversationMessage) {
        guard message.role == .assistant else { return }
        voiceStartTask?.cancel()
        voiceStartTask = nil
        pressIsDown = false
        speechRecognition.cancel()
        activeCaptureMode = nil
        liveTranscript = ""
        speechPlayback.speak(
            message.text,
            selectedVoiceIdentifier: settings.selectedSpeechVoiceIdentifier,
            preferEnhancedVoices: settings.preferEnhancedSpeechVoices
        )
        if speechPlayback.isSpeaking {
            state = .speaking
        }
    }

    func previewSelectedVoice() {
        voiceStartTask?.cancel()
        voiceStartTask = nil
        pressIsDown = false
        speechRecognition.cancel()
        activeCaptureMode = nil
        liveTranscript = ""
        speechPlayback.speak(
            "Hello Grant. This is the selected Johnny-Johnny voice.",
            selectedVoiceIdentifier: settings.selectedSpeechVoiceIdentifier,
            preferEnhancedVoices: settings.preferEnhancedSpeechVoices
        )
        if speechPlayback.isSpeaking {
            state = .speaking
        }
    }

    func stopSpeaking() {
        speechPlayback.stop()
        if state == .speaking {
            state = network.isOnline ? .ready : .offline
        }
    }

    func clearConversation() async {
        stopSpeaking()
        voiceStartTask?.cancel()
        voiceStartTask = nil
        pressIsDown = false
        speechRecognition.cancel()
        messages = []
        draft = ""
        liveTranscript = ""
        activeCaptureMode = nil
        do {
            try await transcriptStore.clear()
            state = network.isOnline ? .ready : .offline
        } catch let error as JohnnyJohnnyError {
            handle(error)
        } catch {
            handle(.storage(error.localizedDescription))
        }
    }

    func dismissError() {
        lastError = nil
        if case .requestFailed = state {
            state = network.isOnline ? .ready : .offline
        }
    }

    private func startVoiceCapture(mode: SpeechRecognitionController.CaptureMode) async {
        guard authSession.phase == .authenticated else { return }
        guard !state.isBusy, !isListening else { return }

        stopSpeaking()
        lastError = nil
        draftBeforeVoice = draft
        liveTranscript = ""
        let shouldAutoSendHandsFree = mode == .handsFree && autoSendVoiceOnFinalTranscript
        autoSendVoiceOnFinalTranscript = shouldAutoSendHandsFree

        do {
            try await speechRecognition.start(mode: mode)
            guard !Task.isCancelled else {
                speechRecognition.cancel()
                resetVoiceCaptureState()
                return
            }
            if mode == .pressAndHold && !pressIsDown {
                speechRecognition.cancel()
                resetVoiceCaptureState()
                return
            }

            activeCaptureMode = mode
            state = .listening
            Haptics.listeningStarted()
        } catch is CancellationError {
            speechRecognition.cancel()
            resetVoiceCaptureState()
        } catch let error as JohnnyJohnnyError {
            handle(error)
        } catch {
            handle(.speech(error.localizedDescription))
        }
    }

    private func finishVoiceCapture(with text: String) {
        let shouldSendImmediately = autoSendVoiceOnFinalTranscript
        autoSendVoiceOnFinalTranscript = false

        liveTranscript = text
        draft = text
        activeCaptureMode = nil
        Haptics.success()

        if shouldSendImmediately {
            state = .transcribing
            Task { [weak self] in
                await self?.performSend(text: text, retrying: nil)
            }
        } else {
            state = .review
        }
    }

    private func performSend(text: String, retrying messageID: UUID?) async {
        guard network.isOnline else {
            handle(.offline)
            return
        }
        guard authSession.phase == .authenticated else {
            handle(.authenticationExpired)
            return
        }

        stopSpeaking()
        voiceStartTask?.cancel()
        voiceStartTask = nil
        pressIsDown = false
        autoSendVoiceOnFinalTranscript = false
        speechRecognition.cancel()
        lastError = nil
        liveTranscript = ""
        activeCaptureMode = nil

        let userMessageID: UUID
        if let messageID, let index = messages.firstIndex(where: { $0.id == messageID }) {
            messages[index].deliveryState = .delivered
            userMessageID = messageID
        } else {
            let message = ConversationMessage(role: .user, text: text)
            messages.append(message)
            userMessageID = message.id
        }

        draft = ""
        state = .sending
        await persistTranscript()
        await Task.yield()
        state = .thinking

        do {
            let response = try await apiClient.generateResponse(text: text, model: selectedModelID)
            let assistantMessage = ConversationMessage(
                role: .assistant,
                text: response.text,
                model: response.model,
                usage: response.usage
            )
            messages.append(assistantMessage)
            await persistTranscript()
            Haptics.success()

            if settings.autoReadResponses {
                speak(assistantMessage)
            } else {
                state = network.isOnline ? .ready : .offline
            }
        } catch let error as JohnnyJohnnyError {
            if let index = messages.firstIndex(where: { $0.id == userMessageID }) {
                messages[index].deliveryState = .failed
            }
            await persistTranscript()
            handle(error)
        } catch {
            if let index = messages.firstIndex(where: { $0.id == userMessageID }) {
                messages[index].deliveryState = .failed
            }
            await persistTranscript()
            handle(.unknown(error.localizedDescription))
        }
    }

    private func persistTranscript() async {
        do {
            try await transcriptStore.save(messages)
        } catch let error as JohnnyJohnnyError {
            lastError = error
        } catch {
            lastError = .storage(error.localizedDescription)
        }
    }

    private func consumePendingActionIfPossible() async {
        guard didBootstrap, authSession.phase == .authenticated else { return }
        guard state == .ready || state == .offline else { return }
        guard network.isOnline else { return }
        guard PendingAppActionStore.consumeStartListening() else { return }

        toggleHandsFreeListening()
    }

    private func resetVoiceCaptureState() {
        voiceStartTask?.cancel()
        voiceStartTask = nil
        pressIsDown = false
        autoSendVoiceOnFinalTranscript = false
        activeCaptureMode = nil
        liveTranscript = ""
    }

    private func handle(_ error: JohnnyJohnnyError) {
        lastError = error
        Haptics.failure()

        if case .permission = error {
            resetVoiceCaptureState()
        } else if case .speech = error {
            resetVoiceCaptureState()
        }

        switch error {
        case .authenticationExpired:
            state = .authenticationExpired
            authSession.markExpired()
        case .insufficientScope:
            state = .requestFailed(error.errorDescription ?? "Insufficient scope.")
        case .offline:
            state = .offline
        case .cancelled:
            state = network.isOnline ? .ready : .offline
        default:
            state = .requestFailed(error.errorDescription ?? "The request failed.")
        }
    }
}
