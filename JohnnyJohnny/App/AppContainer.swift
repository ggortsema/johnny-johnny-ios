import Combine
import Foundation

@MainActor
final class AppContainer: ObservableObject {
    let configuration: AppConfiguration
    let settings: AppSettings
    let authSession: AuthSession
    let networkMonitor: NetworkMonitor
    let assistantViewModel: AssistantViewModel

    init() {
        let configuration = AppConfiguration.load()
        let settings = AppSettings()
        let authSession = AuthSession(configuration: configuration)
        let networkMonitor = NetworkMonitor()
        let transcriptStore = TranscriptStore()
        let speechRecognition = SpeechRecognitionController()
        let speechPlayback = SpeechPlaybackController()
        let apiClient = JohnnyJohnnyAPIClient(
            configuration: configuration,
            authSession: authSession
        )

        self.configuration = configuration
        self.settings = settings
        self.authSession = authSession
        self.networkMonitor = networkMonitor
        self.assistantViewModel = AssistantViewModel(
            authSession: authSession,
            apiClient: apiClient,
            transcriptStore: transcriptStore,
            speechRecognition: speechRecognition,
            speechPlayback: speechPlayback,
            settings: settings,
            network: networkMonitor
        )
    }
}
