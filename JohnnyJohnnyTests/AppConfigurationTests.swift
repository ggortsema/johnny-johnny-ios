import Foundation
import XCTest
@testable import JohnnyJohnny

final class AppConfigurationTests: XCTestCase {
    func testPlaceholderClientIDRequiresConfiguration() {
        let configuration = makeConfiguration(clientID: "REPLACE_WITH_NATIVE_AUTH0_CLIENT_ID")

        XCTAssertNotNil(configuration.validationMessage)
    }

    func testConfiguredNativeClientIsValid() {
        let configuration = makeConfiguration(clientID: "public-native-client-id")

        XCTAssertNil(configuration.validationMessage)
    }

    func testCallbackURLUsesBundleIdentifierAndTenantDomain() {
        let configuration = makeConfiguration(clientID: "public-native-client-id")

        XCTAssertEqual(
            configuration.callbackURL,
            "org.mycroftai.johnnyjohnny://dev-ude3gljkecu7ylzt.us.auth0.com/ios/org.mycroftai.johnnyjohnny/callback"
        )
    }

    func testNonHTTPSAPIURLIsRejected() {
        let configuration = AppConfiguration(
            auth0ClientID: "public-native-client-id",
            auth0Domain: "dev-ude3gljkecu7ylzt.us.auth0.com",
            auth0Audience: "https://johnny-johnny.mycroftai.org",
            auth0Scope: "openid profile email offline_access invoke:assistant",
            apiBaseURL: URL(string: "http://johnny-johnny.mycroftai.org/api/v1")!,
            bundleIdentifier: "org.mycroftai.johnnyjohnny"
        )

        XCTAssertNotNil(configuration.validationMessage)
    }

    private func makeConfiguration(clientID: String) -> AppConfiguration {
        AppConfiguration(
            auth0ClientID: clientID,
            auth0Domain: "dev-ude3gljkecu7ylzt.us.auth0.com",
            auth0Audience: "https://johnny-johnny.mycroftai.org",
            auth0Scope: "openid profile email offline_access invoke:assistant",
            apiBaseURL: URL(string: "https://johnny-johnny.mycroftai.org/api/v1")!,
            bundleIdentifier: "org.mycroftai.johnnyjohnny"
        )
    }
}
