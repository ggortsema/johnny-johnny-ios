import Combine
import AVFoundation
import Foundation
import Speech

@MainActor
final class SpeechRecognitionController: ObservableObject {
    enum CaptureMode: Equatable {
        case pressAndHold
        case handsFree
    }

    @Published private(set) var transcript = ""
    @Published private(set) var isListening = false
    @Published private(set) var isTranscribing = false

    var onPartialTranscript: ((String) -> Void)?
    var onFinalTranscript: ((String) -> Void)?
    var onFailure: ((JohnnyJohnnyError) -> Void)?

    private let audioEngine = AVAudioEngine()
    private let speechRecognizer: SFSpeechRecognizer?
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private var silenceTask: Task<Void, Never>?
    private var finalizationTask: Task<Void, Never>?
    private var captureMode: CaptureMode = .pressAndHold
    private var tapInstalled = false
    private var deliveredFinalResult = false

    init(locale: Locale = .current) {
        self.speechRecognizer = SFSpeechRecognizer(locale: locale)
    }

    func start(mode: CaptureMode) async throws {
        guard !isListening else { return }
        try Task.checkCancellation()
        guard try await requestPermissions() else {
            throw JohnnyJohnnyError.permission(
                "Johnny-Johnny needs Microphone and Speech Recognition access for voice input."
            )
        }
        try Task.checkCancellation()
        guard let speechRecognizer, speechRecognizer.isAvailable else {
            throw JohnnyJohnnyError.speech("Speech recognition is not currently available.")
        }

        cancelCurrentTask()
        transcript = ""
        captureMode = mode
        deliveredFinalResult = false

        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        request.addsPunctuation = true
        request.taskHint = .dictation
        recognitionRequest = request

        let audioSession = AVAudioSession.sharedInstance()
        do {
            try audioSession.setCategory(
                .playAndRecord,
                mode: .measurement,
                options: [.duckOthers, .allowBluetooth, .defaultToSpeaker]
            )
            try audioSession.setActive(true, options: .notifyOthersOnDeactivation)

            let inputNode = audioEngine.inputNode
            let recordingFormat = inputNode.outputFormat(forBus: 0)
            guard recordingFormat.sampleRate > 0, recordingFormat.channelCount > 0 else {
                throw JohnnyJohnnyError.speech("The active audio input route is not available.")
            }

            inputNode.installTap(onBus: 0, bufferSize: 1_024, format: recordingFormat) { [weak request] buffer, _ in
                request?.append(buffer)
            }
            tapInstalled = true

            audioEngine.prepare()
            try audioEngine.start()
        } catch let error as JohnnyJohnnyError {
            cleanUpAudioSession()
            throw error
        } catch {
            cleanUpAudioSession()
            throw JohnnyJohnnyError.speech("Voice capture could not start: \(error.localizedDescription)")
        }

        recognitionTask = speechRecognizer.recognitionTask(with: request) { [weak self] result, error in
            let text = result?.bestTranscription.formattedString
            let isFinal = result?.isFinal ?? false
            let errorMessage = error?.localizedDescription

            Task { @MainActor [weak self] in
                self?.handleRecognitionResult(text: text, isFinal: isFinal, errorMessage: errorMessage)
            }
        }

        isListening = true
        isTranscribing = false
    }

    func stop() {
        guard isListening else { return }
        silenceTask?.cancel()
        silenceTask = nil

        audioEngine.stop()
        removeInputTap()
        recognitionRequest?.endAudio()
        isListening = false
        isTranscribing = true

        finalizationTask?.cancel()
        finalizationTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 1_250_000_000)
            guard !Task.isCancelled else { return }
            self?.deliverFinalTranscriptIfNeeded()
        }
    }

    func cancel() {
        deliveredFinalResult = true
        transcript = ""
        onPartialTranscript?("")
        cancelCurrentTask()
        isListening = false
        isTranscribing = false
        cleanUpAudioSession()
    }

    private func requestPermissions() async throws -> Bool {
        let speechStatus: SFSpeechRecognizerAuthorizationStatus = await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status)
            }
        }

        guard speechStatus == .authorized else { return false }

        let microphoneGranted: Bool = await withCheckedContinuation { continuation in
            AVAudioApplication.requestRecordPermission { granted in
                continuation.resume(returning: granted)
            }
        }
        return microphoneGranted
    }

    private func handleRecognitionResult(text: String?, isFinal: Bool, errorMessage: String?) {
        if let text, !text.isEmpty {
            transcript = text
            onPartialTranscript?(text)
            scheduleSilenceCompletionIfNeeded()
        }

        if isFinal {
            deliverFinalTranscriptIfNeeded()
            return
        }

        if let errorMessage, !deliveredFinalResult {
            if transcript.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                deliveredFinalResult = true
                cancelCurrentTask()
                cleanUpAudioSession()
                isListening = false
                isTranscribing = false
                onFailure?(.speech("Speech recognition stopped: \(errorMessage)"))
            } else {
                deliverFinalTranscriptIfNeeded()
            }
        }
    }

    private func scheduleSilenceCompletionIfNeeded() {
        guard captureMode == .handsFree, isListening else { return }
        silenceTask?.cancel()
        silenceTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 1_800_000_000)
            guard !Task.isCancelled else { return }
            self?.stop()
        }
    }

    private func deliverFinalTranscriptIfNeeded() {
        guard !deliveredFinalResult else { return }
        deliveredFinalResult = true
        finalizationTask?.cancel()
        finalizationTask = nil
        silenceTask?.cancel()
        silenceTask = nil

        let finalText = transcript.trimmingCharacters(in: .whitespacesAndNewlines)
        recognitionTask?.cancel()
        recognitionTask = nil
        recognitionRequest = nil
        isListening = false
        isTranscribing = false
        cleanUpAudioSession()

        if finalText.isEmpty {
            onFailure?(.speech("No speech was detected. Press and hold the microphone, then try again."))
        } else {
            onFinalTranscript?(finalText)
        }
    }

    private func cancelCurrentTask() {
        finalizationTask?.cancel()
        finalizationTask = nil
        silenceTask?.cancel()
        silenceTask = nil
        recognitionTask?.cancel()
        recognitionTask = nil
        recognitionRequest?.endAudio()
        recognitionRequest = nil
        if audioEngine.isRunning {
            audioEngine.stop()
        }
        removeInputTap()
    }

    private func removeInputTap() {
        guard tapInstalled else { return }
        audioEngine.inputNode.removeTap(onBus: 0)
        tapInstalled = false
    }

    private func cleanUpAudioSession() {
        if audioEngine.isRunning {
            audioEngine.stop()
        }
        removeInputTap()
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
}
