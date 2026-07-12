import Foundation

struct AuthenticatedPrincipal: Codable, Equatable, Sendable {
    let subject: String
    let clientID: String?
    let scopes: [String]

    enum CodingKeys: String, CodingKey {
        case subject
        case clientID = "client_id"
        case scopes
    }

    var canInvokeAssistant: Bool {
        scopes.contains("invoke:assistant")
    }
}

struct AssistantModel: Codable, Equatable, Identifiable, Sendable {
    let id: String
    let label: String
    let isDefault: Bool

    enum CodingKeys: String, CodingKey {
        case id
        case label
        case isDefault = "is_default"
    }
}

struct AssistantModelCatalog: Codable, Equatable, Sendable {
    let defaultModel: String
    let models: [AssistantModel]

    enum CodingKeys: String, CodingKey {
        case defaultModel = "default_model"
        case models
    }
}

extension AssistantModelCatalog {
    func preferredModelID(remembered: String?) -> String? {
        if let remembered, models.contains(where: { $0.id == remembered }) {
            return remembered
        }
        return models.first(where: { $0.id == defaultModel })?.id
            ?? models.first(where: { $0.isDefault })?.id
            ?? models.first?.id
    }
}

struct AssistantResponseRequest: Encodable, Equatable, Sendable {
    let text: String
    let model: String?
}

struct TokenUsage: Codable, Equatable, Sendable {
    let inputTokens: Int
    let outputTokens: Int

    enum CodingKeys: String, CodingKey {
        case inputTokens = "input_tokens"
        case outputTokens = "output_tokens"
    }
}

struct AssistantResponse: Codable, Equatable, Sendable {
    let responseID: String
    let text: String
    let model: String
    let usage: TokenUsage

    enum CodingKeys: String, CodingKey {
        case responseID = "response_id"
        case text
        case model
        case usage
    }
}

struct APIErrorEnvelope: Decodable, Sendable {
    let error: APIErrorPayload
}

struct APIErrorPayload: Decodable, Sendable {
    let code: String
    let message: String
}
