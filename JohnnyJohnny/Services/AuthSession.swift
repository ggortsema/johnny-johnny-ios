import Combine
import Auth0
import Foundation

@MainActor
final class AuthSession: ObservableObject {
    enum Phase: Equatable {
        case checking
        case configurationRequired(String)
        case signedOut
        case signingIn
        case authenticated
    }

    private enum InstallKey {
        static let hasLaunched = "auth.hasLaunched"
    }

    @Published private(set) var phase: Phase = .checking
    @Published private(set) var lastError: JohnnyJohnnyError?

    let configuration: AppConfiguration

    private let credentialsManager: CredentialsManager?
    private let defaults: UserDefaults

    init(configuration: AppConfiguration, defaults: UserDefaults = .standard) {
        self.configuration = configuration
        self.defaults = defaults

        if configuration.validationMessage == nil {
            let authentication = Auth0.authentication(
                clientId: configuration.auth0ClientID,
                domain: configuration.auth0Domain
            )
            self.credentialsManager = CredentialsManager(authentication: authentication)
        } else {
            self.credentialsManager = nil
        }
    }

    func restore() async {
        guard phase == .checking else { return }
        guard let credentialsManager else {
            phase = .configurationRequired(
                configuration.validationMessage ?? "Auth0 configuration is incomplete."
            )
            return
        }

        if !defaults.bool(forKey: InstallKey.hasLaunched) {
            _ = credentialsManager.clear()
            defaults.set(true, forKey: InstallKey.hasLaunched)
        }

        do {
            _ = try await credentialsManager.credentials()
            phase = .authenticated
        } catch {
            phase = .signedOut
        }
    }

    func login() async {
        guard configuration.validationMessage == nil else {
            phase = .configurationRequired(
                configuration.validationMessage ?? "Auth0 configuration is incomplete."
            )
            return
        }
        guard let credentialsManager else { return }

        phase = .signingIn
        lastError = nil

        do {
            let credentials = try await Auth0
                .webAuth(clientId: configuration.auth0ClientID, domain: configuration.auth0Domain)
                .audience(configuration.auth0Audience)
                .scope(configuration.auth0Scope)
                .start()

            guard credentialsManager.store(credentials: credentials) else {
                throw JohnnyJohnnyError.authentication("The Auth0 credentials could not be stored in the iOS Keychain.")
            }
            phase = .authenticated
        } catch WebAuthError.userCancelled {
            phase = .signedOut
        } catch is CancellationError {
            phase = .signedOut
        } catch {
            lastError = .authentication(error.localizedDescription)
            phase = .signedOut
        }
    }

    func accessToken() async throws -> String {
        guard let credentialsManager else {
            throw JohnnyJohnnyError.configuration(
                configuration.validationMessage ?? "Auth0 configuration is incomplete."
            )
        }
        do {
            return try await credentialsManager.credentials().accessToken
        } catch CredentialsManagerError.noCredentials {
            markExpired()
            throw JohnnyJohnnyError.authenticationExpired
        } catch CredentialsManagerError.noRefreshToken {
            markExpired()
            throw JohnnyJohnnyError.authenticationExpired
        } catch CredentialsManagerError.sessionExpired {
            markExpired()
            throw JohnnyJohnnyError.authenticationExpired
        } catch let error as CredentialsManagerError {
            if let authenticationError = error.cause as? AuthenticationError,
               authenticationError.code == "invalid_grant" || authenticationError.isLoginRequired {
                markExpired()
                throw JohnnyJohnnyError.authenticationExpired
            }
            throw JohnnyJohnnyError.authentication(
                "The secure session could not be refreshed. Check your connection and retry."
            )
        } catch {
            throw JohnnyJohnnyError.authentication(
                "The secure session could not be refreshed. Check your connection and retry."
            )
        }
    }

    func logout() async {
        guard let credentialsManager else {
            phase = .signedOut
            return
        }

        lastError = nil
        var warnings: [String] = []

        do {
            try await credentialsManager.revoke()
        } catch {
            warnings.append("the refresh token could not be revoked")
        }

        do {
            try await Auth0
                .webAuth(clientId: configuration.auth0ClientID, domain: configuration.auth0Domain)
                .clearSession()
        } catch {
            warnings.append("the Auth0 browser session could not be cleared")
        }

        // Local logout must always complete, even if a remote operation is unavailable.
        _ = credentialsManager.clear()
        if !warnings.isEmpty {
            lastError = .authentication(
                "The local session was cleared, but \(warnings.joined(separator: " and "))."
            )
        }
        phase = .signedOut
    }

    func markExpired() {
        if let credentialsManager {
            _ = credentialsManager.clear()
        }
        lastError = .authenticationExpired
        phase = .signedOut
    }

    func clearError() {
        lastError = nil
    }
}
