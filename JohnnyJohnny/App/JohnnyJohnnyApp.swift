import SwiftUI

@main
@MainActor
struct JohnnyJohnnyApp: App {
    @StateObject private var container = AppContainer()

    var body: some Scene {
        WindowGroup {
            RootView(
                configuration: container.configuration,
                authSession: container.authSession,
                assistantViewModel: container.assistantViewModel,
                settings: container.settings
            )
            .preferredColorScheme(.dark)
        }
    }
}
