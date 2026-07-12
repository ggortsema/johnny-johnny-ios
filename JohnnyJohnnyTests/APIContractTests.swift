import Foundation
import XCTest
@testable import JohnnyJohnny

final class APIContractTests: XCTestCase {
    private let decoder = JSONDecoder()
    private let encoder = JSONEncoder()

    func testWhoAmIContractDecodes() throws {
        let json = #"{"subject":"auth0|grant","client_id":"native-client","scopes":["openid","invoke:assistant"]}"#
        let principal = try decoder.decode(AuthenticatedPrincipal.self, from: Data(json.utf8))

        XCTAssertEqual(principal.subject, "auth0|grant")
        XCTAssertEqual(principal.clientID, "native-client")
        XCTAssertEqual(principal.scopes, ["openid", "invoke:assistant"])
        XCTAssertTrue(principal.canInvokeAssistant)
    }

    func testModelCatalogContractDecodes() throws {
        let json = #"{"default_model":"gpt-5.6","models":[{"id":"gpt-5.6","label":"GPT-5.6","is_default":true},{"id":"gpt-5.6-mini","label":"GPT-5.6 mini","is_default":false}]}"#
        let catalog = try decoder.decode(AssistantModelCatalog.self, from: Data(json.utf8))

        XCTAssertEqual(catalog.defaultModel, "gpt-5.6")
        XCTAssertEqual(catalog.models.count, 2)
        XCTAssertEqual(catalog.models.first?.id, "gpt-5.6")
        XCTAssertEqual(catalog.models.first?.isDefault, true)
    }

    func testModelCatalogPrefersRememberedAllowedModel() throws {
        let catalog = AssistantModelCatalog(
            defaultModel: "default",
            models: [
                AssistantModel(id: "default", label: "Default", isDefault: true),
                AssistantModel(id: "remembered", label: "Remembered", isDefault: false),
            ]
        )

        XCTAssertEqual(catalog.preferredModelID(remembered: "remembered"), "remembered")
    }

    func testModelCatalogRejectsUnavailableRememberedAndInconsistentDefaults() throws {
        let catalog = AssistantModelCatalog(
            defaultModel: "missing-server-default",
            models: [
                AssistantModel(id: "fallback", label: "Fallback", isDefault: true),
                AssistantModel(id: "other", label: "Other", isDefault: false),
            ]
        )

        XCTAssertEqual(catalog.preferredModelID(remembered: "missing-local-model"), "fallback")
    }

    func testEmptyModelCatalogHasNoPreferredModel() throws {
        let catalog = AssistantModelCatalog(defaultModel: "missing", models: [])

        XCTAssertNil(catalog.preferredModelID(remembered: nil))
    }

    func testAssistantResponseContractDecodes() throws {
        let json = #"{"response_id":"resp_123","text":"Hello from Johnny-Johnny.","model":"gpt-5.6","usage":{"input_tokens":12,"output_tokens":8}}"#
        let response = try decoder.decode(AssistantResponse.self, from: Data(json.utf8))

        XCTAssertEqual(response.responseID, "resp_123")
        XCTAssertEqual(response.text, "Hello from Johnny-Johnny.")
        XCTAssertEqual(response.model, "gpt-5.6")
        XCTAssertEqual(response.usage, TokenUsage(inputTokens: 12, outputTokens: 8))
    }

    func testAssistantRequestOmitsModelWhenUsingServerDefault() throws {
        let request = AssistantResponseRequest(text: "Hello", model: nil)
        let data = try encoder.encode(request)
        let object = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])

        XCTAssertEqual(object["text"] as? String, "Hello")
        XCTAssertNil(object["model"])
    }

    func testStableErrorEnvelopeDecodes() throws {
        let json = #"{"error":{"code":"insufficient_scope","message":"Missing required scope."}}"#
        let envelope = try decoder.decode(APIErrorEnvelope.self, from: Data(json.utf8))

        XCTAssertEqual(envelope.error.code, "insufficient_scope")
        XCTAssertEqual(envelope.error.message, "Missing required scope.")
    }
}
