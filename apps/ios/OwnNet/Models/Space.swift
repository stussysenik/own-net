import Foundation

// MARK: - Space
// A Space is a filtered view of cards.
// Smart Spaces auto-update based on a query string;
// regular Spaces are manual collections.

struct Space: Codable, Identifiable, Equatable, Sendable {
    /// Unique identifier
    let id: String
    /// Owner of the space
    let userId: String
    /// Display name
    var name: String
    /// Query string for Smart Spaces (e.g. "type:article tag:design")
    var query: String?
    /// If true, cards are auto-added when they match the query
    var isSmart: Bool
    /// Timestamp when the space was created
    let createdAt: String

    enum CodingKeys: String, CodingKey {
        case id, name, query
        case userId = "user_id"
        case isSmart = "is_smart"
        case createdAt = "created_at"
    }
}

// MARK: - Smart Space Query Parsing

extension Space {
    /// Parsed filter from a Smart Space query string.
    /// Supports: `type:article`, `tag:design`, free text.
    struct Filter {
        var type: CardType?
        var tags: [String]
        var text: String?
    }

    /// Parses the query string into structured filters
    var filter: Filter? {
        guard let query, !query.isEmpty else { return nil }

        var type: CardType?
        var tags: [String] = []
        var textParts: [String] = []

        for part in query.split(separator: " ") {
            let token = String(part)
            if token.hasPrefix("type:") {
                type = CardType(rawValue: String(token.dropFirst(5)))
            } else if token.hasPrefix("tag:") {
                tags.append(String(token.dropFirst(4)))
            } else {
                textParts.append(token)
            }
        }

        let text = textParts.isEmpty ? nil : textParts.joined(separator: " ")
        return Filter(type: type, tags: tags, text: text)
    }

    /// Tests whether a card matches this Space's filter criteria
    func matches(_ card: Card) -> Bool {
        guard let filter else { return false }

        if let type = filter.type, card.type != type {
            return false
        }

        for tag in filter.tags {
            let normalizedTag = tag.lowercased()
            if !card.tags.contains(where: { $0.lowercased() == normalizedTag }) {
                return false
            }
        }

        if let text = filter.text {
            let query = text.lowercased()
            let haystack = [card.title, card.content, card.metadata.summary]
                .compactMap { $0?.lowercased() }
                .joined(separator: " ")
            if !haystack.contains(query) {
                return false
            }
        }

        return true
    }
}
