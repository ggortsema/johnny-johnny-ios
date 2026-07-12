import SwiftUI

struct LoginView: View {
    @ObservedObject var authSession: AuthSession

    var body: some View {
        ScrollView {
            VStack(spacing: 28) {
                Spacer(minLength: 42)
                JohnnyJohnnyMark(size: 88)

                VStack(spacing: 10) {
                    Text("Johnny-Johnny")
                        .font(.system(.largeTitle, design: .rounded, weight: .bold))
                        .foregroundStyle(.white)
                    Text("A voice-first controller for your authenticated assistant.")
                        .font(.title3)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(Color.jjSoftText)
                }

                VStack(alignment: .leading, spacing: 14) {
                    Label("Universal Login with PKCE", systemImage: "lock.shield.fill")
                    Label("Tokens protected by the iOS Keychain", systemImage: "key.fill")
                    Label("Assistant access only", systemImage: "waveform.and.mic")
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.jjSoftText)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(20)
                .background(Color.jjPanel, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(Color.white.opacity(0.08))
                }

                Button {
                    Task { await authSession.login() }
                } label: {
                    HStack(spacing: 10) {
                        if authSession.phase == .signingIn {
                            ProgressView().tint(Color.jjBackground)
                        } else {
                            Image(systemName: "person.badge.key.fill")
                        }
                        Text(authSession.phase == .signingIn ? "Opening Auth0…" : "Sign in securely")
                    }
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .frame(height: 56)
                    .background(Color.jjAccent, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .foregroundStyle(Color.jjBackground)
                }
                .disabled(authSession.phase == .signingIn)
                .accessibilityHint("Opens Auth0 Universal Login")

                if let error = authSession.lastError {
                    ErrorCard(error: error) {
                        authSession.clearError()
                    }
                }

                Text("API · johnny-johnny.mycroftai.org")
                    .font(.caption.monospaced())
                    .foregroundStyle(Color.jjMutedText)
                Spacer(minLength: 28)
            }
            .frame(maxWidth: 560)
            .padding(.horizontal, 24)
        }
    }
}
