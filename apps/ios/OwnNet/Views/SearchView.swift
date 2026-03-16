import SwiftUI

// MARK: - Search View
// Debounced search input with type/tag filters.
// Results from SearchEngine are displayed in the masonry grid.

struct SearchView: View {
    @StateObject private var searchVM = SearchViewModel()
    @EnvironmentObject private var cardsVM: CardsViewModel

    @State private var selectedCard: Card?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Search bar
                searchBar

                // Filter chips
                filterChips

                // Results
                if searchVM.query.isEmpty && searchVM.selectedType == nil && searchVM.selectedTags.isEmpty {
                    emptyState
                } else if searchVM.results.isEmpty {
                    noResults
                } else {
                    resultsList
                }
            }
            .navigationTitle("Search")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Done") { dismiss() }
                }
            }
            .onChange(of: cardsVM.cards) { _, newCards in
                searchVM.updateCards(newCards)
            }
            .onAppear {
                searchVM.updateCards(cardsVM.cards)
            }
            .sheet(item: $selectedCard) { card in
                if let binding = bindingForCard(card.id) {
                    CardDetailView(card: binding) {
                        selectedCard = nil
                    }
                }
            }
        }
    }

    // MARK: - Search Bar

    private var searchBar: some View {
        HStack(spacing: Spacing.md) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
            TextField("Search cards...", text: $searchVM.query)
                .textFieldStyle(.plain)
                .autocorrectionDisabled()
            if !searchVM.query.isEmpty {
                Button {
                    searchVM.query = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(Spacing.lg)
        .background(Color.gray.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: Radius.md))
        .padding(.horizontal, Spacing.xl)
        .padding(.vertical, Spacing.md)
    }

    // MARK: - Filter Chips

    private var filterChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Spacing.md) {
                // Type filter
                ForEach(CardType.allCases) { type in
                    Button {
                        withAnimation {
                            searchVM.selectedType = searchVM.selectedType == type ? nil : type
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: type.systemImage)
                                .font(.system(size: Density.badgeIconSize))
                            Text(type.displayName)
                                .font(.system(size: TypographyScale.label))
                        }
                        .padding(.horizontal, Density.badgePaddingX)
                        .padding(.vertical, Density.badgePaddingY)
                        .background(
                            searchVM.selectedType == type
                                ? Color.accentColor.opacity(0.15)
                                : Color.gray.opacity(0.08)
                        )
                        .clipShape(Capsule())
                        .foregroundStyle(
                            searchVM.selectedType == type ? .primary : .secondary
                        )
                    }
                }
            }
            .padding(.horizontal, Spacing.xl)
            .padding(.vertical, Spacing.xs)
        }
    }

    // MARK: - Results

    private var resultsList: some View {
        MasonryGridView(items: searchVM.results) { card in
            CardView(card: card) {
                selectedCard = card
            }
        }
    }

    // MARK: - Empty States

    private var emptyState: some View {
        VStack(spacing: Spacing.xl) {
            Spacer()
            Image(systemName: "magnifyingglass")
                .font(.system(size: 48))
                .foregroundStyle(.tertiary)
            Text("Search your mind")
                .font(.system(size: TypographyScale.title, weight: .medium))
                .foregroundStyle(.secondary)
            Text("Search by title, content, tags, author, or domain")
                .font(.system(size: TypographyScale.caption))
                .foregroundStyle(.tertiary)
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }

    private var noResults: some View {
        VStack(spacing: Spacing.xl) {
            Spacer()
            Image(systemName: "magnifyingglass")
                .font(.system(size: 48))
                .foregroundStyle(.tertiary)
            Text("No results")
                .font(.system(size: TypographyScale.title, weight: .medium))
                .foregroundStyle(.secondary)
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Helpers

    private func bindingForCard(_ id: String) -> Binding<Card>? {
        guard let index = cardsVM.cards.firstIndex(where: { $0.id == id }) else { return nil }
        return $cardsVM.cards[index]
    }
}
