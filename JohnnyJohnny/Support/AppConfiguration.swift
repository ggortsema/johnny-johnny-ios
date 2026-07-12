import Foundation

struct AppConfiguration: Equatable, Sendable {
    let auth0ClientID: String
    let auth0Domain: String
    let auth0Audience: String
    let auth0Scope: String
    let apiBaseURL: URL
    let bundleIdentifier: String

    static func load(bundle: Bundle = .main) -> AppConfiguration {
        let bundleIdentifier = bundle.bundleIdentifier ?? "org.mycroftai.johnnyjohnny"
        guard
            let url = bundle.url(forResource: "Auth0", withExtension: "plist"),
            let data = try? Data(contentsOf: url),
            let object = try? PropertyListSerialization.propertyList(from: data, format: nil),
            let values = object as? [String: Any]
        else {
            return AppConfiguration(
                auth0ClientID: "",
                auth0Domain: "",
                auth0Audience: "",
                auth0Scope: "",
                apiBaseURL: URL(string: "https://johnny-johnny.mycroftai.org/api/v1")!,
                bundleIdentifier: bundleIdentifier
            )
        }

        let baseURLText = values["APIBaseURL"] as? String ?? "https://johnny-johnny.mycroftai.org/api/v1"
        return AppConfiguration(
            auth0ClientID: values["ClientId"] as? String ?? "",
            auth0Domain: values["Domain"] as? String ?? "",
            auth0Audience: values["Audience"] as? String ?? "",
            auth0Scope: values["Scope"] as? String ?? "openid profile email offline_access invoke:assistant",
            apiBaseURL: URL(string: baseURLText) ?? URL(string: "https://johnny-johnny.mycroftai.org/api/v1")!,
            bundleIdentifier: bundleIdentifier
        )
    }

    var validationMessage: String? {
        let trimmedClientID = auth0ClientID.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedClientID.isEmpty || trimmedClientID.contains("REPLACE_WITH") {
            return "Add the Client ID from a dedicated Auth0 Native application to Auth0.plist."
        }
        if auth0Domain.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return "Auth0.plist is missing the Auth0 tenant domain."
        }
        if auth0Audience.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return "Auth0.plist is missing the Johnny-Johnny API audience."
        }
        guard apiBaseURL.scheme == "https" else {
            return "The Johnny-Johnny API base URL must use HTTPS."
        }
        return nil
    }

    var callbackURL: String {
        "\(bundleIdentifier)://\(auth0Domain)/ios/\(bundleIdentifier)/callback"
    }
}
