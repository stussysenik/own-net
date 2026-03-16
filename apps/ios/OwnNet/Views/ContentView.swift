import SwiftUI

// MARK: - Content View
// Root view with tab navigation.
// Shows auth flow when not authenticated, main feed when authenticated.

struct ContentView: View {
    @EnvironmentObject private var authVM: AuthViewModel
    @EnvironmentObject private var cardsVM: CardsViewModel

    @State private var showSearch = false
    @State private var showSettings = false
    @State private var showAdd = false
    @State private var selectedCard: Card?

    var body: some View {
        Group {
            if authVM.isLoading {
                loadingView
            } else if !authVM.isAuthenticated {
                LoginView()
            } else {
                mainView
            }
        }
    }

    // MARK: - Main View (Authenticated)

    private var mainView: some View {
        NavigationStack {
            ZStack {
                // Card feed
                ScrollView {
                    if cardsVM.isLoading {
                        ProgressView()
                            .padding(.top, Spacing.page)
                    } else if cardsVM.cards.isEmpty {
                        emptyFeedView
                    } else {
                        MasonryGridView(items: cardsVM.cards) { card in
                            CardView(card: card) {
                                selectedCard = card
                            }
                        }
                        .padding(.bottom, Spacing.page)

                        // Infinite scroll trigger
                        if cardsVM.hasMorePages {
                            ProgressView()
                                .task { await cardsVM.loadMore() }
                        }
                    }
                }
                .refreshable { await cardsVM.refresh() }
            }
            .navigationTitle("OwnNet")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { showSettings = true } label: {
                        Image(systemName: "gearshape")
                    }
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button { showSearch = true } label: {
                        Image(systemName: "magnifyingglass")
                    }
                    Button { showAdd = true } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .task { await cardsVM.loadInitial() }
            .sheet(item: $selectedCard) { card in
                if let binding = bindingForCard(card.id) {
                    CardDetailView(card: binding) {
                        selectedCard = nil
                    }
                }
            }
            .sheet(isPresented: $showSearch) {
                SearchView()
            }
            .sheet(isPresented: $showSettings) {
                SettingsView()
            }
            .sheet(isPresented: $showAdd) {
                AddView()
            }
        }
    }

    // MARK: - Loading

    private var loadingView: some View {
        VStack(spacing: Spacing.xl) {
            ProgressView()
            Text("Loading...")
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Empty Feed

    private var emptyFeedView: some View {
        VStack(spacing: Spacing.xl) {
            Spacer()
            Image(systemName: "brain")
                .font(.system(size: 64))
                .foregroundStyle(.tertiary)
            Text("Your mind is empty")
                .font(.system(size: TypographyScale.title, weight: .semibold))
            Text("Save your first link, image, or note")
                .font(.system(size: TypographyScale.caption))
                .foregroundStyle(.secondary)
            Button {
                showAdd = true
            } label: {
                Label("Add Something", systemImage: "plus.circle.fill")
                    .font(.system(size: TypographyScale.body, weight: .medium))
            }
            .buttonStyle(.borderedProminent)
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
