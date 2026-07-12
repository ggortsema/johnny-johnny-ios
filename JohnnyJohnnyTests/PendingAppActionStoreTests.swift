import Foundation
import XCTest
@testable import JohnnyJohnny

final class PendingAppActionStoreTests: XCTestCase {
    func testStartListeningRequestIsConsumedOnce() throws {
        let suiteName = "PendingAppActionStoreTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        PendingAppActionStore.requestStartListening(defaults: defaults)

        XCTAssertTrue(PendingAppActionStore.consumeStartListening(defaults: defaults))
        XCTAssertFalse(PendingAppActionStore.consumeStartListening(defaults: defaults))
    }
}
