import Foundation

@MainActor
final class JohnnyJohnnyAPIClient {
    private let configuration: AppConfiguration
    private let authSession: AuthSession
    private let session: URLSession
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init(
        configuration: AppConfiguration,
        authSession: AuthSession,
        session: URLSession? = nil
    ) {
        self.configuration = configuration
        self.authSession = authSession

        if let session {
            self.session = session
        } else {
            let sessionConfiguration = URLSessionConfiguration.ephemeral
            sessionConfiguration.requestCachePolicy = .reloadIgnoringLocalCacheData
            sessionConfiguration.timeoutIntervalForRequest = 60
            sessionConfiguration.timeoutIntervalForResource = 90
            sessionConfiguration.waitsForConnectivity = false
            self.session = URLSession(configuration: sessionConfiguration)
        }
    }

    func whoAmI() async throws -> AuthenticatedPrincipal {
        try await request(path: "auth/whoami", method: "GET", body: Optional<Data>.none)
    }

    func modelCatalog() async throws -> AssistantModelCatalog {
        try await request(path: "assistant/models", method: "GET", body: Optional<Data>.none)
    }

    func generateResponse(text: String, model: String?) async throws -> AssistantResponse {
        let payload = AssistantResponseRequest(text: text, model: model)
        let data = try encoder.encode(payload)
        return try await request(path: "assistant/responses", method: "POST", body: data)
    }

    private func request<Response: Decodable>(
        path: String,
        method: String,
        body: Data?
    ) async throws -> Response {
        let url = try EndpointBuilder.url(baseURL: configuration.apiBaseURL, path: path)
        let token = try await authSession.accessToken()

        var request = URLRequest(url: url)
        request.httpMethod = method
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if let body {
            request.httpBody = body
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch let error as URLError {
            switch error.code {
            case .notConnectedToInternet, .networkConnectionLost, .cannotFindHost, .cannotConnectToHost:
                throw JohnnyJohnnyError.offline
            case .cancelled:
                throw JohnnyJohnnyError.cancelled
            default:
                throw JohnnyJohnnyError.unknown(error.localizedDescription)
            }
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw JohnnyJohnnyError.invalidResponse
        }

        guard (200..<300).contains(httpResponse.statusCode) else {
            let payload = try? decoder.decode(APIErrorEnvelope.self, from: data).error
            let code = payload?.code ?? "agent_request_failed"
            let message = payload?.message ?? "Johnny-Johnny returned HTTP \(httpResponse.statusCode)."

            if httpResponse.statusCode == 401 {
                throw JohnnyJohnnyError.authenticationExpired
            }
            if httpResponse.statusCode == 403 && code == "insufficient_scope" {
                throw JohnnyJohnnyError.insufficientScope
            }
            throw JohnnyJohnnyError.api(status: httpResponse.statusCode, code: code, message: message)
        }

        do {
            return try decoder.decode(Response.self, from: data)
        } catch {
            throw JohnnyJohnnyError.invalidResponse
        }
    }
}
