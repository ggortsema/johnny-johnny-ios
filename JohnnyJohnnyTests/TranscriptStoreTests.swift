import Foundation
import XCTest
@testable import JohnnyJohnny

final class TranscriptStoreTests: XCTestCase {
    func testRoundTripAndClear() async throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        let fileURL = directory.appendingPathComponent("conversation.json")
        let store = TranscriptStore(fileURL: fileURL)
        let createdAt = Date(timeIntervalSince1970: 1_720_000_000)
        let messages = [
            ConversationMessage(
                id: UUID(uuidString: "11111111-1111-1111-1111-111111111111")!,
                role: .user,
                text: "What should we work on next?",
                createdAt: createdAt
            ),
            ConversationMessage(
                id: UUID(uuidString: "22222222-2222-2222-2222-222222222222")!,
                role: .assistant,
                text: "Build the native voice controller.",
                createdAt: createdAt.addingTimeInterval(2),
                model: "gpt-5.6",
                usage: TokenUsage(inputTokens: 8, outputTokens: 7)
            ),
        ]

        try await store.save(messages)
        let loadedMessages = try await store.load()
        XCTAssertEqual(loadedMessages, messages)

        try await store.clear()
        let clearedMessages = try await store.load()
        XCTAssertTrue(clearedMessages.isEmpty)
    }
}
