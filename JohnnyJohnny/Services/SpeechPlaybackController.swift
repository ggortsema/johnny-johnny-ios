import Combine
import AVFoundation
import Foundation

struct SpeechVoiceOption: Identifiable, Hashable {
    let identifier: String
    let name: String
    let language: String
    let localizedLanguage: String
    let quality: AVSpeechSynthesisVoiceQuality

    var id: String { identifier }

    var qualityLabel: String {
        switch quality {
        case .premium:
            return "Premium"
        case .enhanced:
            return "Enhanced"
        default:
            return "Default"
        }
    }

    var displayName: String {
        "\(name) — \(localizedLanguage) — \(qualityLabel)"
    }
}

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

    static func availableVoices() -> [SpeechVoiceOption] {
        let currentLanguage = Locale.current.language.languageCode?.identifier

        return AVSpeechSynthesisVoice.speechVoices()
            .map { voice in
                let localizedLanguage = Locale.current.localizedString(
                    forIdentifier: voice.language
                ) ?? voice.language

                return SpeechVoiceOption(
                    identifier: voice.identifier,
                    name: voice.name,
                    language: voice.language,
                    localizedLanguage: localizedLanguage,
                    quality: voice.quality
                )
            }
            .sorted { lhs, rhs in
                let lhsCurrentLanguage = languageCode(for: lhs.language) == currentLanguage
                let rhsCurrentLanguage = languageCode(for: rhs.language) == currentLanguage

                if lhsCurrentLanguage != rhsCurrentLanguage {
                    return lhsCurrentLanguage
                }
                if lhs.quality != rhs.quality {
                    return qualityRank(lhs.quality) > qualityRank(rhs.quality)
                }
                if lhs.localizedLanguage != rhs.localizedLanguage {
                    return lhs.localizedLanguage.localizedCaseInsensitiveCompare(
                        rhs.localizedLanguage
                    ) == .orderedAscending
                }
                return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
            }
    }

    func speak(
        _ text: String,
        selectedVoiceIdentifier: String?,
        preferEnhancedVoices: Bool
    ) {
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
        utterance.voice = resolvedVoice(
            selectedVoiceIdentifier: selectedVoiceIdentifier,
            preferEnhancedVoices: preferEnhancedVoices
        )
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate
        activeUtterance = utterance
        isSpeaking = true
        synthesizer.speak(utterance)
    }

    func stop() {
        stop(notify: true)
    }

    private func resolvedVoice(
        selectedVoiceIdentifier: String?,
        preferEnhancedVoices: Bool
    ) -> AVSpeechSynthesisVoice? {
        if let selectedVoiceIdentifier,
           let selectedVoice = AVSpeechSynthesisVoice(identifier: selectedVoiceIdentifier) {
            return selectedVoice
        }

        let localeIdentifier = Locale.current.identifier.replacingOccurrences(of: "_", with: "-")
        guard preferEnhancedVoices else {
            return AVSpeechSynthesisVoice(language: localeIdentifier)
        }

        let available = AVSpeechSynthesisVoice.speechVoices()
        let preferredLanguageCode = Locale.current.language.languageCode?.identifier

        let matchingLanguage = available.filter {
            Self.languageCode(for: $0.language) == preferredLanguageCode
        }

        let candidates = matchingLanguage.isEmpty ? available : matchingLanguage

        return candidates.max { lhs, rhs in
            Self.qualityRank(lhs.quality) < Self.qualityRank(rhs.quality)
        } ?? AVSpeechSynthesisVoice(language: localeIdentifier)
    }

    private static func qualityRank(_ quality: AVSpeechSynthesisVoiceQuality) -> Int {
        switch quality {
        case .premium:
            return 3
        case .enhanced:
            return 2
        default:
            return 1
        }
    }

    private static func languageCode(for identifier: String) -> String? {
        Locale(identifier: identifier).language.languageCode?.identifier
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
