import AppIntents

struct TalkToJohnnyJohnnyIntent: AppIntent {
    static let title: LocalizedStringResource = "Talk to Johnny-Johnny"
    static let description = IntentDescription(
        "Open Johnny-Johnny and immediately begin listening for a voice request."
    )
    static let openAppWhenRun = true

    func perform() async throws -> some IntentResult {
        PendingAppActionStore.requestStartListening()
        return .result()
    }
}

struct JohnnyJohnnyShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: TalkToJohnnyJohnnyIntent(),
            phrases: [
                "Talk to \(.applicationName)",
                "Ask \(.applicationName)",
                "Start listening in \(.applicationName)"
            ],
            shortTitle: "Talk to Johnny-Johnny",
            systemImageName: "waveform.and.mic"
        )
    }
}
