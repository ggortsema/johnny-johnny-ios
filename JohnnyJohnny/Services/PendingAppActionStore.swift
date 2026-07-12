import Foundation

extension Notification.Name {
    static let johnnyJohnnyStartListeningRequested = Notification.Name(
        "org.mycroftai.johnnyjohnny.start-listening-requested"
    )
}

enum PendingAppActionStore {
    private static let startListeningKey = "appAction.startListening"

    static func requestStartListening(defaults: UserDefaults = .standard) {
        defaults.set(true, forKey: startListeningKey)
        NotificationCenter.default.post(name: .johnnyJohnnyStartListeningRequested, object: nil)
    }

    static func consumeStartListening(defaults: UserDefaults = .standard) -> Bool {
        guard defaults.bool(forKey: startListeningKey) else { return false }
        defaults.removeObject(forKey: startListeningKey)
        return true
    }
}
