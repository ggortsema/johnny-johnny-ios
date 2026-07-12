import SwiftUI

struct MessageBubble: View {
    let message: ConversationMessage
    let isSpeaking: Bool
    let onCopy: () -> Void
    let onSpeak: () -> Void
    let onStopSpeaking: () -> Void
    let onRetry: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            if message.role == .user {
                Spacer(minLength: 44)
            } else {
                avatar
            }

            VStack(alignment: message.role == .user ? .trailing : .leading, spacing: 7) {
                HStack(spacing: 7) {
                    Text(message.role == .assistant ? "Johnny-Johnny" : "You")
                        .font(.caption.weight(.bold))
                    if let model = message.model {
                        Text(model)
                            .font(.caption2.monospaced())
                            .foregroundStyle(Color.jjMutedText)
                    }
                }
                .foregroundStyle(Color.jjSoftText)

                Text(message.text)
                    .font(.body)
                    .lineSpacing(4)
                    .textSelection(.enabled)
                    .foregroundStyle(message.role == .assistant ? Color.white : Color.jjSoftText)
                    .padding(.horizontal, 15)
                    .padding(.vertical, 12)
                    .background(bubbleBackground, in: RoundedRectangle(cornerRadius: 17, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 17, style: .continuous)
                            .stroke(Color.white.opacity(message.role == .assistant ? 0.07 : 0.04))
                    }
                    .contextMenu {
                        Button(action: onCopy) {
                            Label("Copy", systemImage: "doc.on.doc")
                        }
                        if message.role == .assistant {
                            Button(action: isSpeaking ? onStopSpeaking : onSpeak) {
                                Label(
                                    isSpeaking ? "Stop speaking" : "Read aloud",
                                    systemImage: isSpeaking ? "stop.fill" : "speaker.wave.2.fill"
                                )
                            }
                        }
                        if message.role == .user && message.deliveryState == .failed {
                            Button(action: onRetry) {
                                Label("Retry", systemImage: "arrow.clockwise")
                            }
                        }
                    }

                actionRow
            }

            if message.role == .assistant {
                Spacer(minLength: 28)
            } else {
                avatar
            }
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .contain)
    }

    private var avatar: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(message.role == .assistant ? Color.jjAccent.opacity(0.14) : Color.jjRaisedPanel)
            if message.role == .assistant {
                Image(systemName: "sparkles")
                    .foregroundStyle(Color.jjAccent)
            } else {
                Text("You")
                    .font(.system(size: 8, weight: .black))
                    .foregroundStyle(Color.jjSoftText)
            }
        }
        .frame(width: 34, height: 34)
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private var actionRow: some View {
        HStack(spacing: 16) {
            Button(action: onCopy) {
                Label("Copy", systemImage: "doc.on.doc")
            }
            if message.role == .assistant {
                Button(action: isSpeaking ? onStopSpeaking : onSpeak) {
                    Label(
                        isSpeaking ? "Stop" : "Read aloud",
                        systemImage: isSpeaking ? "stop.fill" : "speaker.wave.2.fill"
                    )
                }
            }
            if message.role == .user && message.deliveryState == .failed {
                Button(action: onRetry) {
                    Label("Retry", systemImage: "arrow.clockwise")
                }
                .foregroundStyle(Color.jjDanger)
            }
        }
        .font(.caption2.weight(.semibold))
        .foregroundStyle(Color.jjMutedText)
        .buttonStyle(.plain)
    }

    private var bubbleBackground: Color {
        message.role == .assistant ? Color.jjPanel : Color.jjRaisedPanel
    }
}
