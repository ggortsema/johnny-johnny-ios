import Foundation

enum ConversationRole: String, Codable, Sendable {
    case user
    case assistant
}

enum MessageDeliveryState: String, Codable, Sendable {
    case delivered
    case failed
}

struct ConversationMessage: Identifiable, Codable, Equatable, Sendable {
    let id: UUID
    let role: ConversationRole
    var text: String
    let createdAt: Date
    var model: String?
    var usage: TokenUsage?
    var deliveryState: MessageDeliveryState

    init(
        id: UUID = UUID(),
        role: ConversationRole,
        text: String,
        createdAt: Date = Date(),
        model: String? = nil,
        usage: TokenUsage? = nil,
        deliveryState: MessageDeliveryState = .delivered
    ) {
        self.id = id
        self.role = role
        self.text = text
        self.createdAt = createdAt
        self.model = model
        self.usage = usage
        self.deliveryState = deliveryState
    }
}
