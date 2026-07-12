import SwiftUI

struct ErrorCard: View {
    let error: JohnnyJohnnyError
    var onDismiss: (() -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(Color.jjDanger)
                VStack(alignment: .leading, spacing: 4) {
                    Text(error.errorDescription ?? "Something went wrong.")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                    if let suggestion = error.recoverySuggestion {
                        Text(suggestion)
                            .font(.footnote)
                            .foregroundStyle(Color.jjSoftText)
                    }
                }
                Spacer(minLength: 0)
                if let onDismiss {
                    Button(action: onDismiss) {
                        Image(systemName: "xmark")
                            .font(.caption.weight(.bold))
                            .padding(7)
                            .background(Color.white.opacity(0.07), in: Circle())
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(Color.jjSoftText)
                    .accessibilityLabel("Dismiss error")
                }
            }
        }
        .padding(14)
        .background(Color.jjDanger.opacity(0.10), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.jjDanger.opacity(0.25))
        }
    }
}
