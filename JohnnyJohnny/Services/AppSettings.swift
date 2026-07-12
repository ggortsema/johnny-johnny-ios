import Combine
import Foundation

@MainActor
final class AppSettings: ObservableObject {
    private enum Key {
        static let autoReadResponses = "settings.autoReadResponses"
        static let keepAwake = "settings.keepAwake"
        static let sendOnRelease = "settings.sendOnRelease"
        static let selectedModelID = "settings.selectedModelID"
        static let selectedSpeechVoiceIdentifier = "settings.selectedSpeechVoiceIdentifier"
        static let preferEnhancedSpeechVoices = "settings.preferEnhancedSpeechVoices"
    }

    private let defaults: UserDefaults

    @Published var autoReadResponses: Bool {
        didSet { defaults.set(autoReadResponses, forKey: Key.autoReadResponses) }
    }

    @Published var keepAwake: Bool {
        didSet { defaults.set(keepAwake, forKey: Key.keepAwake) }
    }

    @Published var sendOnRelease: Bool {
        didSet { defaults.set(sendOnRelease, forKey: Key.sendOnRelease) }
    }

    @Published var selectedModelID: String? {
        didSet {
            persistOptionalString(selectedModelID, forKey: Key.selectedModelID)
        }
    }

    @Published var selectedSpeechVoiceIdentifier: String? {
        didSet {
            persistOptionalString(
                selectedSpeechVoiceIdentifier,
                forKey: Key.selectedSpeechVoiceIdentifier
            )
        }
    }

    @Published var preferEnhancedSpeechVoices: Bool {
        didSet {
            defaults.set(
                preferEnhancedSpeechVoices,
                forKey: Key.preferEnhancedSpeechVoices
            )
        }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.autoReadResponses = defaults.bool(forKey: Key.autoReadResponses)
        self.keepAwake = defaults.bool(forKey: Key.keepAwake)
        self.sendOnRelease = defaults.bool(forKey: Key.sendOnRelease)
        self.selectedModelID = defaults.string(forKey: Key.selectedModelID)
        self.selectedSpeechVoiceIdentifier = defaults.string(
            forKey: Key.selectedSpeechVoiceIdentifier
        )

        if defaults.object(forKey: Key.preferEnhancedSpeechVoices) == nil {
            self.preferEnhancedSpeechVoices = true
        } else {
            self.preferEnhancedSpeechVoices = defaults.bool(
                forKey: Key.preferEnhancedSpeechVoices
            )
        }
    }

    private func persistOptionalString(_ value: String?, forKey key: String) {
        if let value, !value.isEmpty {
            defaults.set(value, forKey: key)
        } else {
            defaults.removeObject(forKey: key)
        }
    }
}
