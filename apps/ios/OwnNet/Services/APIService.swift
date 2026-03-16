import Foundation

// MARK: - API Service
// Handles POST to the existing Vercel /api/save endpoint.
// This preserves the full enrichment pipeline (scraping, AI classification,
// image analysis) running on the existing backend during Phase 1.
// Will be replaced by Elixir/Phoenix backend in Phase 3.

actor APIService {
    static let shared = APIService()

    private init() {}

    // MARK: - Save Card

    /// Save a URL to OwnNet via the existing API endpoint.
    /// The server handles scraping, classification, and enrichment.
    func saveURL(
        _ url: String,
        type: CardType? = nil,
        title: String? = nil,
        tags: [String]? = nil,
        source: SaveSource = .manual
    ) async throws -> SaveResponse {
        let endpoint = Config.apiSaveEndpoint
        guard let apiURL = URL(string: endpoint) else {
            throw APIError.invalidURL
        }

        var request = URLRequest(url: apiURL)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 15

        // Get auth token for the request
        guard let token = await KeychainService.shared.getToken() else {
            throw APIError.unauthorized
        }
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        // Build request body
        var body: [String: Any] = [
            "url": url,
            "source": source.rawValue,
        ]
        if let type { body["type"] = type.rawValue }
        if let title { body["title"] = title }
        if let tags { body["tags"] = tags }

        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }

        switch httpResponse.statusCode {
        case 200, 201:
            return try JSONDecoder.supabase.decode(SaveResponse.self, from: data)
        case 401:
            throw APIError.unauthorized
        default:
            let message = String(data: data, encoding: .utf8) ?? "Unknown error"
            throw APIError.serverError(statusCode: httpResponse.statusCode, message: message)
        }
    }

    /// Save a note (no URL, just text content)
    func saveNote(content: String, tags: [String]? = nil) async throws -> SaveResponse {
        let endpoint = Config.apiSaveEndpoint
        guard let apiURL = URL(string: endpoint) else {
            throw APIError.invalidURL
        }

        var request = URLRequest(url: apiURL)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 15

        guard let token = await KeychainService.shared.getToken() else {
            throw APIError.unauthorized
        }
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        var body: [String: Any] = [
            "content": content,
            "type": "note",
            "source": "manual",
        ]
        if let tags { body["tags"] = tags }

        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }

        guard (200...201).contains(httpResponse.statusCode) else {
            throw APIError.serverError(
                statusCode: httpResponse.statusCode,
                message: String(data: data, encoding: .utf8) ?? "Unknown error"
            )
        }

        return try JSONDecoder.supabase.decode(SaveResponse.self, from: data)
    }
}

// MARK: - Request/Response Types

enum SaveSource: String, Codable, Sendable {
    case iosShareExtension = "ios-share-extension"
    case manual
}

struct SaveResponse: Codable, Sendable {
    let success: Bool
    let card: Card?
    let error: String?
}

// MARK: - Errors

enum APIError: LocalizedError {
    case invalidURL
    case unauthorized
    case invalidResponse
    case serverError(statusCode: Int, message: String)

    var errorDescription: String? {
        switch self {
        case .invalidURL: "Invalid API endpoint"
        case .unauthorized: "Please log in first"
        case .invalidResponse: "Invalid server response"
        case .serverError(let code, let msg): "Server error (\(code)): \(msg)"
        }
    }
}

// MARK: - JSONDecoder Extension

extension JSONDecoder {
    /// Decoder configured for Supabase snake_case fields
    static let supabase: JSONDecoder = {
        let decoder = JSONDecoder()
        // We use CodingKeys instead of keyDecodingStrategy
        // because our models have explicit key mappings
        return decoder
    }()
}
