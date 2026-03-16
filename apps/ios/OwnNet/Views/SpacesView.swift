import SwiftUI

// MARK: - Spaces View
// Grid of Spaces (filtered card views).
// Smart Spaces auto-filter cards based on query strings.

struct SpacesView: View {
    @State private var spaces: [Space] = []
    @State private var isLoading = false
    @State private var selectedSpace: Space?
    @EnvironmentObject private var cardsVM: CardsViewModel

    private let columns = [
        GridItem(.flexible(), spacing: Spacing.xl),
        GridItem(.flexible(), spacing: Spacing.xl),
    ]

    var body: some View {
        NavigationStack {
            Group {
                if isLoading {
                    ProgressView()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if spaces.isEmpty {
                    emptyState
                } else {
                    spacesGrid
                }
            }
            .navigationTitle("Spaces")
            .task { await loadSpaces() }
            .sheet(item: $selectedSpace) { space in
                spaceDetail(space)
            }
        }
    }

    // MARK: - Grid

    private var spacesGrid: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: Spacing.xl) {
                ForEach(spaces) { space in
                    SpaceCard(space: space, cardCount: cardCount(for: space))
                        .onTapGesture { selectedSpace = space }
                }
            }
            .padding(Spacing.xl)
        }
    }

    // MARK: - Space Card

    private struct SpaceCard: View {
        let space: Space
        let cardCount: Int

        var body: some View {
            VStack(alignment: .leading, spacing: Spacing.md) {
                HStack {
                    Image(systemName: space.isSmart ? "sparkles" : "folder")
                        .foregroundStyle(space.isSmart ? .yellow : .accentColor)
                    Spacer()
                    Text("\(cardCount)")
                        .font(.system(size: TypographyScale.label))
                        .foregroundStyle(.secondary)
                }

                Text(space.name)
                    .font(.system(size: TypographyScale.body, weight: .medium))
                    .lineLimit(2)

                if let query = space.query {
                    Text(query)
                        .font(.system(size: TypographyScale.label))
                        .foregroundStyle(.tertiary)
                        .lineLimit(1)
                }
            }
            .padding(Spacing.xl)
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: Radius.md))
            .cardShadow()
        }
    }

    // MARK: - Space Detail

    private func spaceDetail(_ space: Space) -> some View {
        NavigationStack {
            let filtered = cardsVM.cards.filter { space.matches($0) }
            MasonryGridView(items: filtered) { card in
                CardView(card: card)
            }
            .navigationTitle(space.name)
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: Spacing.xl) {
            Image(systemName: "folder")
                .font(.system(size: 48))
                .foregroundStyle(.tertiary)
            Text("No spaces yet")
                .font(.system(size: TypographyScale.title, weight: .medium))
                .foregroundStyle(.secondary)
            Text("Spaces let you organize cards with smart filters")
                .font(.system(size: TypographyScale.caption))
                .foregroundStyle(.tertiary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Helpers

    private func loadSpaces() async {
        isLoading = true
        spaces = (try? await SupabaseService.shared.fetchSpaces()) ?? []
        isLoading = false
    }

    private func cardCount(for space: Space) -> Int {
        cardsVM.cards.filter { space.matches($0) }.count
    }
}
