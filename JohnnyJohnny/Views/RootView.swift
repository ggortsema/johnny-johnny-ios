import SwiftUI
import UIKit

struct RootView: View {
    let configuration: AppConfiguration
    @ObservedObject var authSession: AuthSession
    @ObservedObject var assistantViewModel: AssistantViewModel
    @ObservedObject var settings: AppSettings

    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ZStack {
            JohnnyJohnnyBackground()

            switch authSession.phase {
            case .checking:
                BootView()
            case .configurationRequired(let message):
                ConfigurationRequiredView(configuration: configuration, message: message)
            case .signedOut, .signingIn:
                LoginView(authSession: authSession)
            case .authenticated:
                AssistantView(
                    viewModel: assistantViewModel,
                    authSession: authSession,
                    configuration: configuration
                )
            }
        }
        .task {
            await authSession.restore()
            if authSession.phase == .authenticated {
                await assistantViewModel.bootstrap()
            }
            updateIdleTimer()
        }
        .onChange(of: authSession.phase) { phase in
            switch phase {
            case .authenticated:
                Task { await assistantViewModel.bootstrap() }
            case .signedOut, .configurationRequired:
                assistantViewModel.resetForSignedOut()
            case .checking, .signingIn:
                break
            }
            updateIdleTimer()
        }
        .onChange(of: scenePhase) { phase in
            updateIdleTimer()
            if phase == .active {
                Task { await assistantViewModel.handleSceneActive() }
            } else if phase == .background {
                assistantViewModel.handleSceneBackgrounded()
            }
        }
        .onChange(of: settings.keepAwake) { _ in
            updateIdleTimer()
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
        }
    }

    private func updateIdleTimer() {
        UIApplication.shared.isIdleTimerDisabled = settings.keepAwake && scenePhase == .active
    }
}
