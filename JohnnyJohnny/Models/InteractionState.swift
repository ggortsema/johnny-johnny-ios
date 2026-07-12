import Foundation

enum InteractionState: Equatable, Sendable {
    case ready
    case listening
    case transcribing
    case review
    case sending
    case thinking
    case speaking
    case offline
    case authenticationExpired
    case requestFailed(String)

    var title: String {
        switch self {
        case .ready: return "Ready"
        case .listening: return "Listening"
        case .transcribing: return "Transcribing"
        case .review: return "Review"
        case .sending: return "Sending"
        case .thinking: return "Johnny-Johnny is thinking"
        case .speaking: return "Speaking"
        case .offline: return "Offline"
        case .authenticationExpired: return "Authentication expired"
        case .requestFailed: return "Request failed"
        }
    }

    var systemImageName: String {
        switch self {
        case .ready: return "checkmark.circle.fill"
        case .listening: return "waveform"
        case .transcribing: return "text.bubble"
        case .review: return "pencil.and.list.clipboard"
        case .sending: return "paperplane.fill"
        case .thinking: return "sparkles"
        case .speaking: return "speaker.wave.2.fill"
        case .offline: return "wifi.slash"
        case .authenticationExpired: return "lock.trianglebadge.exclamationmark"
        case .requestFailed: return "exclamationmark.triangle.fill"
        }
    }

    var detail: String? {
        if case .requestFailed(let message) = self {
            return message
        }
        return nil
    }

    var isBusy: Bool {
        switch self {
        case .sending, .thinking, .transcribing:
            return true
        default:
            return false
        }
    }
}
