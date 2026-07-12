import Combine
import Foundation

@MainActor
final class AppSettings: ObservableObject {
    private enum Key {
        static let autoReadResponses = "settings.autoReadResponses"
        static let keepAwake = "settings.keepAwake"
        static let sendOnRelease = "settings.sendOnRelease"
        static let selectedModelID = "settings.selectedModelID"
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
            if let selectedModelID, !selectedModelID.isEmpty {
                defaults.set(selectedModelID, forKey: Key.selectedModelID)
            } else {
                defaults.removeObject(forKey: Key.selectedModelID)
            }
        }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.autoReadResponses = defaults.bool(forKey: Key.autoReadResponses)
        self.keepAwake = defaults.bool(forKey: Key.keepAwake)
        self.sendOnRelease = defaults.bool(forKey: Key.sendOnRelease)
        self.selectedModelID = defaults.string(forKey: Key.selectedModelID)
    }
}
