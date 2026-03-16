import Foundation

// MARK: - Search Engine
// Client-side lexical search ported from search.ts (167 lines).
// Provides instant, offline-capable search across all card fields.
// Will be replaced by Zig core in Phase 2.
//
// Scoring tiers:
//   - Tag match: 500 (exact), 250 (partial)
//   - Title: 120–180 (position-dependent)
//   - Summary: 110, Tags: 100, Content: 75, Author: 70, Domain: 55
//   - Token matches add per-field bonuses
//   - All-tokens-match bonuses for each field
//   - Recency tie-breaking on updatedAt → createdAt

struct SearchEngine: Sendable {

    // MARK: - Stop Words

    private static let stopWords: Set<String> = [
        "a", "an", "and", "as", "at", "by", "for", "from",
        "in", "into", "of", "on", "or", "the", "to", "with",
    ]

    // MARK: - Public API

    /// Search cards by query string, returning sorted results by relevance.
    /// Empty query returns all cards sorted by recency.
    static func search(cards: [Card], query: String) -> [Card] {
        let normalized = normalizeSearchValue(query)
        guard !normalized.isEmpty else {
            return cards.sorted(by: compareByRecency)
        }

        return cards
            .map { card in (card: card, score: getLexicalScore(card: card, query: normalized)) }
            .filter { $0.score > 0 }
            .sorted { a, b in
                if a.score != b.score { return a.score > b.score }
                return compareByRecency(a.card, b.card)
            }
            .map(\.card)
    }

    // MARK: - Normalization

    /// Normalize a string for search: lowercase, NFKD, strip diacritics,
    /// keep only letters, numbers, #, spaces, hyphens.
    private static func normalizeSearchValue(_ value: String?) -> String {
        guard let value, !value.isEmpty else { return "" }

        return value
            .lowercased()
            .precomposedStringWithCompatibilityMapping  // NFKD normalization
            .folding(options: .diacriticInsensitive, locale: .current)  // Strip diacritics
            .replacingOccurrences(
                of: #"[^\p{L}\p{N}#\s\-]"#,
                with: " ",
                options: .regularExpression
            )
            .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespaces)
    }

    // MARK: - Tokenization

    /// Generates token variants for basic stemming
    private static func getTokenVariant(_ token: String) -> String? {
        guard token.count > 3 else { return nil }
        if token.hasSuffix("ies") { return String(token.dropLast(3)) + "y" }
        if token.hasSuffix("ing") { return String(token.dropLast(3)) }
        if token.hasSuffix("ed") { return String(token.dropLast(2)) }
        if token.hasSuffix("es") { return String(token.dropLast(2)) }
        if token.hasSuffix("s") { return String(token.dropLast(1)) }
        return nil
    }

    /// Tokenize a query: normalize, split, filter stop words, add stem variants
    private static func tokenizeQuery(_ query: String) -> [String] {
        let normalized = normalizeSearchValue(query)
        guard !normalized.isEmpty else { return [] }

        let rawTokens = normalized.split(separator: " ").map(String.init)
        let filtered = rawTokens.count > 1
            ? rawTokens.filter { !stopWords.contains($0) }
            : rawTokens

        var variants = Set<String>()
        for token in filtered {
            variants.insert(token)
            if let variant = getTokenVariant(token) {
                variants.insert(variant)
            }
        }

        return Array(variants)
    }

    // MARK: - Field Extraction

    private struct CardFields {
        let title: String
        let summary: String
        let content: String
        let tags: [String]
        let author: String
        let domain: String
    }

    private static func getCardFields(_ card: Card) -> CardFields {
        CardFields(
            title: normalizeSearchValue(card.title),
            summary: normalizeSearchValue(card.metadata.summary),
            content: normalizeSearchValue(card.content.map { String($0.prefix(1200)) }),
            tags: card.tags.map { normalizeSearchValue($0) }.filter { !$0.isEmpty },
            author: normalizeSearchValue(
                card.metadata.authorName ?? card.metadata.authorHandle ?? card.metadata.author
            ),
            domain: normalizeSearchValue(Platform.extractDomain(from: card.url))
        )
    }

    // MARK: - Scoring

    private static func countTokenMatches(value: String, tokens: [String]) -> Int {
        guard !value.isEmpty, !tokens.isEmpty else { return 0 }
        return tokens.reduce(0) { count, token in count + (value.contains(token) ? 1 : 0) }
    }

    private static func getLexicalScore(card: Card, query: String) -> Int {
        let fields = getCardFields(card)

        // Hash-tag search: #tag → exact/partial tag match
        if query.hasPrefix("#") {
            let normalizedTag = String(query.dropFirst())
            if fields.tags.contains(where: { $0 == normalizedTag }) { return 500 }
            if fields.tags.contains(where: { $0.contains(normalizedTag) }) { return 250 }
            return 0
        }

        let tokens = tokenizeQuery(query)
        guard !tokens.isEmpty else { return 0 }

        let joinedTags = fields.tags.joined(separator: " ")
        let combined = [fields.title, fields.summary, fields.content, fields.author, fields.domain, joinedTags]
            .filter { !$0.isEmpty }
            .joined(separator: " ")

        var score = 0

        // Full-query phrase matches (high value)
        if fields.title.contains(query) {
            score += fields.title.hasPrefix(query) ? 180 : 120
        }
        if fields.summary.contains(query) { score += 110 }
        if joinedTags.contains(query) { score += 100 }
        if fields.content.contains(query) { score += 75 }
        if fields.author.contains(query) { score += 70 }
        if fields.domain.contains(query) { score += 55 }

        // Per-token matches (additive)
        let titleMatches = countTokenMatches(value: fields.title, tokens: tokens)
        let summaryMatches = countTokenMatches(value: fields.summary, tokens: tokens)
        let contentMatches = countTokenMatches(value: fields.content, tokens: tokens)
        let tagMatches = tokens.filter { token in fields.tags.contains(where: { $0.contains(token) }) }.count
        let authorMatches = countTokenMatches(value: fields.author, tokens: tokens)
        let domainMatches = countTokenMatches(value: fields.domain, tokens: tokens)
        let combinedMatches = countTokenMatches(value: combined, tokens: tokens)

        score += titleMatches * 40
        score += summaryMatches * 28
        score += tagMatches * 24
        score += authorMatches * 20
        score += domainMatches * 18
        score += contentMatches * 10

        // All-tokens-match bonuses
        if titleMatches == tokens.count { score += 90 }
        if summaryMatches == tokens.count { score += 70 }
        if tagMatches == tokens.count { score += 60 }
        if combinedMatches == tokens.count { score += 35 }

        return score
    }

    // MARK: - Recency Comparison

    /// Compare two cards by recency (updatedAt, then createdAt).
    /// Returns true if `a` is more recent than `b`.
    private static func compareByRecency(_ a: Card, _ b: Card) -> Bool {
        if a.updatedAt != b.updatedAt { return a.updatedAt > b.updatedAt }
        return a.createdAt > b.createdAt
    }
}
