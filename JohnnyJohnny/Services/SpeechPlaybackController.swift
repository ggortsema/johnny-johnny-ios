import Combine
import AVFoundation
import Foundation

@MainActor
final class SpeechPlaybackController: NSObject, ObservableObject, AVSpeechSynthesizerDelegate {
    @Published private(set) var isSpeaking = false

    var onFinished: (() -> Void)?
    var onFailure: ((JohnnyJohnnyError) -> Void)?

    private let synthesizer = AVSpeechSynthesizer()
    private var activeUtterance: AVSpeechUtterance?

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    func speak(_ text: String) {
        let normalized = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalized.isEmpty else { return }

        stop(notify: false)

        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
            try session.setActive(true, options: .notifyOthersOnDeactivation)
        } catch {
            onFailure?(.speech("Spoken playback could not start: \(error.localizedDescription)"))
            return
        }

        let utterance = AVSpeechUtterance(string: normalized)
        let language = Locale.current.identifier.replacingOccurrences(of: "_", with: "-")
        utterance.voice = AVSpeechSynthesisVoice(language: language)
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate
        activeUtterance = utterance
        isSpeaking = true
        synthesizer.speak(utterance)
    }

    func stop() {
        stop(notify: true)
    }

    private func stop(notify: Bool) {
        guard synthesizer.isSpeaking || isSpeaking else { return }
        activeUtterance = nil
        synthesizer.stopSpeaking(at: .immediate)
        complete(notify: notify)
    }

    private func complete(utterance: AVSpeechUtterance? = nil, notify: Bool = true) {
        if let utterance {
            guard let activeUtterance, activeUtterance === utterance else { return }
        }

        let wasSpeaking = isSpeaking
        activeUtterance = nil
        isSpeaking = false
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        if notify && wasSpeaking {
            onFinished?()
        }
    }

    nonisolated func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer,
        didFinish utterance: AVSpeechUtterance
    ) {
        Task { @MainActor [weak self] in
            self?.complete(utterance: utterance)
        }
    }

    nonisolated func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer,
        didCancel utterance: AVSpeechUtterance
    ) {
        Task { @MainActor [weak self] in
            self?.complete(utterance: utterance)
        }
    }
}
