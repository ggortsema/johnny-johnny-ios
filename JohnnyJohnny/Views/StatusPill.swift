import SwiftUI

struct StatusPill: View {
    let state: InteractionState

    var body: some View {
        HStack(spacing: 7) {
            Image(systemName: state.systemImageName)
                .symbolEffect(.pulse, isActive: state == .listening || state == .thinking)
            Text(state.title)
                .lineLimit(1)
        }
        .font(.caption.weight(.semibold))
        .foregroundStyle(foregroundColor)
        .padding(.horizontal, 11)
        .padding(.vertical, 7)
        .background(backgroundColor, in: Capsule())
        .overlay {
            Capsule().stroke(foregroundColor.opacity(0.18))
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Status: \(state.title)")
    }

    private var foregroundColor: Color {
        switch state {
        case .offline, .authenticationExpired, .requestFailed:
            return .jjDanger
        case .listening, .speaking, .thinking:
            return .jjAccent
        default:
            return .jjSoftText
        }
    }

    private var backgroundColor: Color {
        foregroundColor.opacity(0.09)
    }
}
