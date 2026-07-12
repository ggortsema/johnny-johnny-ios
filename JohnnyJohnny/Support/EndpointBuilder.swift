import Foundation

enum EndpointBuilder {
    static func url(baseURL: URL, path: String) throws -> URL {
        let normalizedPath = path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard !normalizedPath.isEmpty else { return baseURL }
        return baseURL.appendingPathComponent(normalizedPath)
    }
}
