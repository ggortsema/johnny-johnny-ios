import SwiftUI

struct ConfigurationRequiredView: View {
    let configuration: AppConfiguration
    let message: String

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                JohnnyJohnnyMark(size: 68)

                VStack(alignment: .leading, spacing: 8) {
                    Text("Configuration required")
                        .font(.caption.weight(.bold))
                        .textCase(.uppercase)
                        .tracking(1.4)
                        .foregroundStyle(Color.jjAccent)
                    Text("Connect the native Auth0 application")
                        .font(.largeTitle.bold())
                        .foregroundStyle(.white)
                    Text(message)
                        .font(.body)
                        .foregroundStyle(Color.jjSoftText)
                }

                VStack(alignment: .leading, spacing: 12) {
                    Label("Edit JohnnyJohnny/Resources/Auth0.plist", systemImage: "doc.badge.gearshape")
                    Text("Replace REPLACE_WITH_NATIVE_AUTH0_CLIENT_ID with the Client ID from an Auth0 application whose type is Native.")
                        .foregroundStyle(Color.jjSoftText)
                    Divider().overlay(Color.white.opacity(0.08))
                    Text("Allowed callback and logout URL")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.jjMutedText)
                    Text(configuration.callbackURL)
                        .font(.system(.footnote, design: .monospaced))
                        .textSelection(.enabled)
                        .foregroundStyle(Color.jjAccent)
                }
                .padding(18)
                .background(Color.jjPanel, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(Color.white.opacity(0.08))
                }

                Text("No Auth0 client secret belongs in this app.")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.jjMutedText)
            }
            .frame(maxWidth: 620, alignment: .leading)
            .padding(.horizontal, 24)
            .padding(.vertical, 48)
        }
    }
}
