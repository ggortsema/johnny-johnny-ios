import AppIntents
import SwiftUI

struct SettingsView: View {
    @ObservedObject var viewModel: AssistantViewModel
    @ObservedObject var authSession: AuthSession
    @ObservedObject var settings: AppSettings
    let configuration: AppConfiguration

    @Environment(\.dismiss) private var dismiss
    @State private var clearConfirmationPresented = false
    @State private var logoutConfirmationPresented = false

    var body: some View {
        NavigationStack {
            Form {
                accountSection
                voiceSection
                modelSection
                conversationSection
                shortcutSection
                aboutSection
                logoutSection
            }
            .scrollContentBackground(.hidden)
            .background(JohnnyJohnnyBackground())
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .foregroundStyle(Color.jjAccent)
                }
            }
        }
        .confirmationDialog(
            "Clear the local transcript?",
            isPresented: $clearConfirmationPresented,
            titleVisibility: .visible
        ) {
            Button("Clear transcript", role: .destructive) {
                Task { await viewModel.clearConversation() }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This only removes conversation data stored on this iPhone.")
        }
        .confirmationDialog(
            "Sign out of Johnny-Johnny?",
            isPresented: $logoutConfirmationPresented,
            titleVisibility: .visible
        ) {
            Button("Sign out", role: .destructive) {
                viewModel.stopSpeaking()
                Task {
                    await authSession.logout()
                    dismiss()
                }
            }
            Button("Cancel", role: .cancel) {}
        }
    }

    private var accountSection: some View {
        Section("Account") {
            if let principal = viewModel.principal {
                LabeledContent("Signed in as") {
                    Text(principal.subject)
                        .font(.caption.monospaced())
                        .foregroundStyle(Color.jjSoftText)
                        .multilineTextAlignment(.trailing)
                        .textSelection(.enabled)
                }
                if let clientID = principal.clientID {
                    LabeledContent("OAuth client") {
                        Text(clientID)
                            .font(.caption2.monospaced())
                            .foregroundStyle(Color.jjMutedText)
                            .lineLimit(1)
                    }
                }
                VStack(alignment: .leading, spacing: 8) {
                    Text("Granted scopes")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.jjMutedText)
                    FlexibleScopeList(scopes: principal.scopes)
                }
                .padding(.vertical, 4)
            } else {
                HStack {
                    ProgressView().tint(Color.jjAccent)
                    Text("Loading authenticated account…")
                        .foregroundStyle(Color.jjSoftText)
                }
            }
        }
    }

    private var voiceSection: some View {
        Section {
            Toggle(isOn: $settings.autoReadResponses) {
                Label("Automatically read responses", systemImage: "speaker.wave.2.fill")
            }
            .tint(Color.jjAccent)

            Toggle(isOn: $settings.preferEnhancedSpeechVoices) {
                Label("Prefer enhanced voices", systemImage: "waveform.badge.plus")
            }
            .tint(Color.jjAccent)

            Picker("Spoken voice", selection: $settings.selectedSpeechVoiceIdentifier) {
                Text("Automatic best available")
                    .tag(nil as String?)

                ForEach(SpeechPlaybackController.availableVoices()) { voice in
                    Text(voice.displayName)
                        .tag(voice.identifier as String?)
                }
            }
            .tint(Color.jjAccent)

            Button {
                viewModel.previewSelectedVoice()
            } label: {
                Label("Preview selected voice", systemImage: "play.circle.fill")
            }
            .foregroundStyle(Color.jjAccent)

            Toggle(isOn: $settings.sendOnRelease) {
                Label("Automatically send voice messages", systemImage: "paperplane.fill")
            }
            .tint(Color.jjAccent)

            Toggle(isOn: $settings.keepAwake) {
                Label("Keep screen awake", systemImage: "sun.max.fill")
            }
            .tint(Color.jjAccent)

            if viewModel.isSpeaking {
                Button {
                    viewModel.stopSpeaking()
                } label: {
                    Label("Stop spoken response", systemImage: "stop.fill")
                }
                .foregroundStyle(Color.jjDanger)
            }
        } header: {
            Text("Voice")
        } footer: {
            Text("Choose any speech voice installed on this iPhone. Automatic selection prefers Premium, then Enhanced, then Default quality in your current language. Additional voices can be downloaded in iPhone Spoken Content settings. Automatic voice sending uses release for push-to-talk and two seconds of silence for Action-button listening.")
        }
    }

    @ViewBuilder
    private var modelSection: some View {
        Section {
            if viewModel.models.isEmpty {
                LabeledContent("Selection") {
                    Text("Server default")
                        .foregroundStyle(Color.jjMutedText)
                }
            } else {
                Picker("Model", selection: Binding(
                    get: { viewModel.selectedModelID ?? "" },
                    set: { viewModel.selectModel($0) }
                )) {
                    ForEach(viewModel.models) { model in
                        Text(model.isDefault ? "\(model.label) · default" : model.label)
                            .tag(model.id)
                    }
                }
                .tint(Color.jjAccent)
            }
        } header: {
            Text("Assistant model")
        } footer: {
            Text("Only models returned by the authenticated server allowlist are shown.")
        }
    }

    private var conversationSection: some View {
        Section {
            Button {
                Task { await viewModel.clearConversation() }
                dismiss()
            } label: {
                Label("Start a new conversation", systemImage: "square.and.pencil")
            }
            .foregroundStyle(Color.jjAccent)

            Button(role: .destructive) {
                clearConfirmationPresented = true
            } label: {
                Label("Clear local transcript", systemImage: "trash")
            }
        } header: {
            Text("Local conversation")
        } footer: {
            Text("Conversation history is stored on this iPhone. The current backend remains stateless between messages.")
        }
    }

    private var shortcutSection: some View {
        Section("Action button, Siri, and Shortcuts") {
            VStack(alignment: .leading, spacing: 12) {
                Label("Talk to Johnny-Johnny", systemImage: "waveform.and.mic")
                    .font(.headline)
                Text("The included App Shortcut opens the app directly into hands-free listening mode. Assign it to the iPhone Action button in Settings.")
                    .font(.footnote)
                    .foregroundStyle(Color.jjSoftText)
                ShortcutsLink()
                    .shortcutsLinkStyle(.automaticOutline)
            }
            .padding(.vertical, 5)
        }
    }

    private var aboutSection: some View {
        Section("Connection") {
            LabeledContent("API") {
                Text(configuration.apiBaseURL.absoluteString)
                    .font(.caption2.monospaced())
                    .foregroundStyle(Color.jjSoftText)
                    .lineLimit(1)
            }
            LabeledContent("Auth0 tenant") {
                Text(configuration.auth0Domain)
                    .font(.caption2.monospaced())
                    .foregroundStyle(Color.jjSoftText)
                    .lineLimit(1)
            }
            LabeledContent("Version") {
                Text(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0")
                    .foregroundStyle(Color.jjSoftText)
            }
        }
    }

    private var logoutSection: some View {
        Section {
            Button(role: .destructive) {
                logoutConfirmationPresented = true
            } label: {
                Label("Sign out", systemImage: "rectangle.portrait.and.arrow.right")
                    .frame(maxWidth: .infinity, alignment: .center)
            }
        }
    }
}

private struct FlexibleScopeList: View {
    let scopes: [String]

    private let columns = [GridItem(.adaptive(minimum: 110), spacing: 7)]

    var body: some View {
        LazyVGrid(columns: columns, alignment: .leading, spacing: 7) {
            ForEach(scopes, id: \.self) { scope in
                Label(scope, systemImage: "checkmark")
                    .font(.caption2.monospaced())
                    .foregroundStyle(Color.jjAccent)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 6)
                    .background(Color.jjAccent.opacity(0.08), in: Capsule())
            }
        }
    }
}
