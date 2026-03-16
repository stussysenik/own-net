import SwiftUI
import Combine

// MARK: - Search ViewModel
// Manages client-side search state with debounced input.
// Uses SearchEngine for lexical scoring across all card fields.
// Supports type and tag filtering.

@MainActor
final class SearchViewModel: ObservableObject {

    // MARK: - Published State

    @Published var query = ""
    @Published var results: [Card] = []
    @Published var selectedType: CardType?
    @Published var selectedTags: Set<String> = []
    @Published var isSearching = false

    // MARK: - Private

    private var cancellables = Set<AnyCancellable>()
    private var allCards: [Card] = []

    init() {
        // Debounce search input — 250ms delay to avoid scoring on every keystroke
        $query
            .debounce(for: .milliseconds(250), scheduler: RunLoop.main)
            .removeDuplicates()
            .sink { [weak self] _ in
                self?.performSearch()
            }
            .store(in: &cancellables)

        // Re-search when filters change
        $selectedType
            .sink { [weak self] _ in self?.performSearch() }
            .store(in: &cancellables)

        $selectedTags
            .sink { [weak self] _ in self?.performSearch() }
            .store(in: &cancellables)
    }

    // MARK: - Public API

    /// Update the card pool for searching.
    /// Called when CardsViewModel loads/refreshes.
    func updateCards(_ cards: [Card]) {
        allCards = cards
        performSearch()
    }

    /// Clear all filters and query
    func reset() {
        query = ""
        selectedType = nil
        selectedTags = []
    }

    /// All unique tags from the card collection, sorted by frequency
    var availableTags: [String] {
        var tagCounts: [String: Int] = [:]
        for card in allCards {
            for tag in card.tags {
                tagCounts[tag, default: 0] += 1
            }
        }
        return tagCounts.sorted { $0.value > $1.value }.map(\.key)
    }

    // MARK: - Search Logic

    private func performSearch() {
        isSearching = true

        // Apply type and tag filters first
        var filtered = allCards

        if let type = selectedType {
            filtered = filtered.filter { $0.type == type }
        }

        if !selectedTags.isEmpty {
            filtered = filtered.filter { card in
                selectedTags.isSubset(of: Set(card.tags))
            }
        }

        // Then apply lexical search
        results = SearchEngine.search(cards: filtered, query: query)
        isSearching = false
    }
}
