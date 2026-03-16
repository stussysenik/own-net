import Foundation
import Supabase

// MARK: - Supabase Service
// Handles all CRUD operations against the existing Supabase backend.
// Uses supabase-swift SDK for type-safe queries with Codable support.
// Supabase handles snake_case ↔ camelCase via CodingKeys on our models.

@MainActor
final class SupabaseService: ObservableObject {
    static let shared = SupabaseService()

    // MARK: - Configuration

    /// Supabase project URL — set in Config.swift or environment
    private let supabaseURL: URL
    /// Supabase anon key — safe to embed (RLS enforces access)
    private let supabaseKey: String

    /// The Supabase client instance
    let client: SupabaseClient

    /// Page size for paginated queries
    private let pageSize = 50

    private init() {
        self.supabaseURL = URL(string: Config.supabaseURL)!
        self.supabaseKey = Config.supabaseAnonKey
        self.client = SupabaseClient(supabaseURL: supabaseURL, supabaseKey: supabaseKey)
    }

    // MARK: - Auth

    /// Current authenticated user ID
    var currentUserId: String? {
        get async {
            try? await client.auth.session.user.id.uuidString
        }
    }

    /// Sign in with an existing Supabase access token (from Keychain)
    func restoreSession(accessToken: String, refreshToken: String) async throws {
        try await client.auth.setSession(accessToken: accessToken, refreshToken: refreshToken)
    }

    // MARK: - Cards CRUD

    /// Fetch cards with pagination, excluding soft-deleted ones.
    /// Returns cards sorted by created_at descending (newest first).
    func fetchCards(page: Int = 0) async throws -> [Card] {
        let from = page * pageSize
        let to = from + pageSize - 1

        let cards: [Card] = try await client.database
            .from("cards")
            .select()
            .is("deleted_at", value: "null")
            .is("archived_at", value: "null")
            .order("created_at", ascending: false)
            .range(from: from, to: to)
            .execute()
            .value

        return cards
    }

    /// Fetch a single card by ID
    func fetchCard(id: String) async throws -> Card {
        let card: Card = try await client.database
            .from("cards")
            .select()
            .eq("id", value: id)
            .single()
            .execute()
            .value

        return card
    }

    /// Fetch archived cards
    func fetchArchivedCards(page: Int = 0) async throws -> [Card] {
        let from = page * pageSize
        let to = from + pageSize - 1

        let cards: [Card] = try await client.database
            .from("cards")
            .select()
            .is("deleted_at", value: "null")
            .not("archived_at", operator: .is, value: "null")
            .order("archived_at", ascending: false)
            .range(from: from, to: to)
            .execute()
            .value

        return cards
    }

    /// Update a card's fields (partial update)
    func updateCard(_ id: String, fields: [String: AnyJSON]) async throws {
        try await client.database
            .from("cards")
            .update(fields)
            .eq("id", value: id)
            .execute()
    }

    /// Soft-delete a card (set deleted_at timestamp)
    func deleteCard(_ id: String) async throws {
        let now = ISO8601DateFormatter().string(from: Date())
        try await updateCard(id, fields: ["deleted_at": .string(now)])
    }

    /// Restore a soft-deleted card
    func restoreCard(_ id: String) async throws {
        try await updateCard(id, fields: ["deleted_at": .null])
    }

    /// Archive a card
    func archiveCard(_ id: String) async throws {
        let now = ISO8601DateFormatter().string(from: Date())
        try await updateCard(id, fields: ["archived_at": .string(now)])
    }

    /// Unarchive a card
    func unarchiveCard(_ id: String) async throws {
        try await updateCard(id, fields: ["archived_at": .null])
    }

    /// Update card tags
    func updateTags(_ id: String, tags: [String]) async throws {
        let jsonTags = tags.map { AnyJSON.string($0) }
        try await updateCard(id, fields: ["tags": .array(jsonTags)])
    }

    /// Update card note
    func updateNote(_ id: String, note: String) async throws {
        let now = ISO8601DateFormatter().string(from: Date())
        try await client.database
            .from("cards")
            .update([
                "metadata": AnyJSON.object([
                    "note": .string(note),
                    "note_updated_at": .string(now),
                ]),
            ])
            .eq("id", value: id)
            .execute()
    }

    // MARK: - Spaces

    /// Fetch all spaces for the current user
    func fetchSpaces() async throws -> [Space] {
        let spaces: [Space] = try await client.database
            .from("spaces")
            .select()
            .order("created_at", ascending: false)
            .execute()
            .value

        return spaces
    }

    // MARK: - Realtime

    /// Subscribe to real-time changes on the cards table.
    /// Returns an AsyncStream of card change events.
    func subscribeToCardChanges() -> AsyncStream<CardChange> {
        AsyncStream { continuation in
            let channel = client.realtimeV2.channel("cards-changes")

            let insertions = channel.postgresChange(
                InsertAction.self,
                table: "cards"
            )

            let updates = channel.postgresChange(
                UpdateAction.self,
                table: "cards"
            )

            Task {
                await channel.subscribe()
            }

            Task {
                for await insert in insertions {
                    if let card = try? JSONDecoder().decode(Card.self, from: JSONSerialization.data(withJSONObject: insert.record)) {
                        continuation.yield(.inserted(card))
                    }
                }
            }

            Task {
                for await update in updates {
                    if let card = try? JSONDecoder().decode(Card.self, from: JSONSerialization.data(withJSONObject: update.record)) {
                        continuation.yield(.updated(card))
                    }
                }
            }

            continuation.onTermination = { _ in
                Task {
                    await channel.unsubscribe()
                }
            }
        }
    }
}

// MARK: - Card Change Event

enum CardChange: Sendable {
    case inserted(Card)
    case updated(Card)
    case deleted(String) // card ID
}
