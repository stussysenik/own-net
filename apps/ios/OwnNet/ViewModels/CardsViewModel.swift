import SwiftUI

// MARK: - Cards ViewModel
// Manages the card collection state for the main feed.
// Handles pagination (50/page), infinite scroll, and Realtime subscriptions.
// ObservableObject published to SwiftUI views via @StateObject.

@MainActor
final class CardsViewModel: ObservableObject {

    // MARK: - Published State

    @Published var cards: [Card] = []
    @Published var isLoading = false
    @Published var isLoadingMore = false
    @Published var error: String?
    @Published var hasMorePages = true

    // MARK: - Private State

    private var currentPage = 0
    private var realtimeTask: Task<Void, Never>?
    private let supabase = SupabaseService.shared

    // MARK: - Lifecycle

    /// Load initial cards and subscribe to realtime updates
    func loadInitial() async {
        guard !isLoading else { return }
        isLoading = true
        error = nil

        do {
            let fetched = try await supabase.fetchCards(page: 0)
            cards = fetched
            currentPage = 0
            hasMorePages = fetched.count >= 50
            startRealtimeSubscription()
        } catch {
            self.error = error.localizedDescription
        }

        isLoading = false
    }

    /// Load next page (called on infinite scroll)
    func loadMore() async {
        guard !isLoadingMore, hasMorePages else { return }
        isLoadingMore = true

        do {
            let nextPage = currentPage + 1
            let fetched = try await supabase.fetchCards(page: nextPage)

            cards.append(contentsOf: fetched)
            currentPage = nextPage
            hasMorePages = fetched.count >= 50
        } catch {
            self.error = error.localizedDescription
        }

        isLoadingMore = false
    }

    /// Refresh all cards (pull-to-refresh)
    func refresh() async {
        currentPage = 0
        do {
            let fetched = try await supabase.fetchCards(page: 0)
            cards = fetched
            hasMorePages = fetched.count >= 50
        } catch {
            self.error = error.localizedDescription
        }
    }

    // MARK: - Card Actions

    func deleteCard(_ card: Card) async {
        do {
            try await supabase.deleteCard(card.id)
            cards.removeAll { $0.id == card.id }
        } catch {
            self.error = error.localizedDescription
        }
    }

    func archiveCard(_ card: Card) async {
        do {
            try await supabase.archiveCard(card.id)
            cards.removeAll { $0.id == card.id }
        } catch {
            self.error = error.localizedDescription
        }
    }

    func restoreCard(_ card: Card) async {
        do {
            try await supabase.restoreCard(card.id)
            // Card will reappear via realtime or next refresh
        } catch {
            self.error = error.localizedDescription
        }
    }

    // MARK: - Realtime

    private func startRealtimeSubscription() {
        realtimeTask?.cancel()
        realtimeTask = Task {
            for await change in supabase.subscribeToCardChanges() {
                guard !Task.isCancelled else { break }
                handleCardChange(change)
            }
        }
    }

    private func handleCardChange(_ change: CardChange) {
        switch change {
        case .inserted(let card):
            // Prepend new cards (most recent first)
            if !card.isDeleted && !card.isArchived {
                cards.insert(card, at: 0)
            }
        case .updated(let card):
            if let index = cards.firstIndex(where: { $0.id == card.id }) {
                if card.isDeleted || card.isArchived {
                    cards.remove(at: index)
                } else {
                    cards[index] = card
                }
            }
        case .deleted(let id):
            cards.removeAll { $0.id == id }
        }
    }

    deinit {
        realtimeTask?.cancel()
    }
}
