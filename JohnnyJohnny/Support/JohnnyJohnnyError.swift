import Foundation

enum JohnnyJohnnyError: LocalizedError, Equatable, Sendable {
    case configuration(String)
    case authentication(String)
    case authenticationExpired
    case insufficientScope
    case offline
    case permission(String)
    case api(status: Int, code: String, message: String)
    case invalidResponse
    case speech(String)
    case storage(String)
    case cancelled
    case unknown(String)

    var errorDescription: String? {
        switch self {
        case .configuration(let message): return message
        case .authentication(let message): return message
        case .authenticationExpired: return "Your sign-in has expired. Sign in again to continue."
        case .insufficientScope: return "This account does not have the invoke:assistant permission."
        case .offline: return "Johnny-Johnny cannot be reached while this iPhone is offline."
        case .permission(let message): return message
        case .api(_, _, let message): return message
        case .invalidResponse: return "Johnny-Johnny returned a response the app could not read."
        case .speech(let message): return message
        case .storage(let message): return message
        case .cancelled: return "The operation was cancelled."
        case .unknown(let message): return message
        }
    }

    var recoverySuggestion: String? {
        switch self {
        case .authenticationExpired:
            return "Sign in again."
        case .insufficientScope:
            return "Assign an Auth0 role that grants invoke:assistant, then sign in again."
        case .offline:
            return "Reconnect to Wi-Fi or cellular data and retry."
        case .permission:
            return "Open Settings and allow Microphone and Speech Recognition access."
        case .api(let status, _, _) where status >= 500:
            return "Retry after the service recovers."
        default:
            return nil
        }
    }
}
