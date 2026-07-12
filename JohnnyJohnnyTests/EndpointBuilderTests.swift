import Foundation
import XCTest
@testable import JohnnyJohnny

final class EndpointBuilderTests: XCTestCase {
    func testBuildsAPIEndpointWithoutDroppingBasePath() throws {
        let baseURL = try XCTUnwrap(URL(string: "https://johnny-johnny.mycroftai.org/api/v1"))

        let url = try EndpointBuilder.url(baseURL: baseURL, path: "/assistant/responses/")

        XCTAssertEqual(
            url.absoluteString,
            "https://johnny-johnny.mycroftai.org/api/v1/assistant/responses"
        )
    }

    func testEmptyPathReturnsBaseURL() throws {
        let baseURL = try XCTUnwrap(URL(string: "https://johnny-johnny.mycroftai.org/api/v1"))

        XCTAssertEqual(try EndpointBuilder.url(baseURL: baseURL, path: "///"), baseURL)
    }
}
