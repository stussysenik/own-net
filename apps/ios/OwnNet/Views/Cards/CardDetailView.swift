import SwiftUI

// MARK: - Card Detail View
// Full-screen detail view for a card.
// Shows image carousel, summary, notes editor, tag chips, and action bar.
// Ported from CardDetailModal.tsx (1,425 lines).

struct CardDetailView: View {
    @Binding var card: Card
    let onDismiss: () -> Void

    @State private var noteText: String = ""
    @State private var isEditingNote = false
    @State private var currentImageIndex = 0
    @State private var showDeleteConfirmation = false

    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var cardsVM: CardsViewModel

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.section) {
                    // Image carousel or single image
                    imageSection

                    // Content
                    VStack(alignment: .leading, spacing: Spacing.xl) {
                        titleSection
                        summarySection
                        noteSection
                        tagsSection
                        metadataSection
                    }
                    .padding(.horizontal, Spacing.xl)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Close") { onDismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    actionMenu
                }
            }
        }
    }

    // MARK: - Image Section

    @ViewBuilder
    private var imageSection: some View {
        if card.hasCarousel, let images = card.metadata.images, !images.isEmpty {
            // Carousel
            TabView(selection: $currentImageIndex) {
                ForEach(Array(images.enumerated()), id: \.offset) { index, url in
                    CachedAsyncImage(url: url) {
                        ProgressView()
                            .frame(maxWidth: .infinity, minHeight: 300)
                    }
                    .aspectRatio(contentMode: .fit)
                    .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .automatic))
            .frame(height: 400)

        } else if let imageUrl = card.imageUrl {
            // Single image
            CachedAsyncImage(url: imageUrl) {
                ProgressView()
                    .frame(maxWidth: .infinity, minHeight: 200)
            }
            .aspectRatio(contentMode: .fit)
            .clipShape(RoundedRectangle(cornerRadius: Radius.md))
        }
    }

    // MARK: - Title

    @ViewBuilder
    private var titleSection: some View {
        if let title = card.title, !title.isEmpty {
            Text(title)
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(.primary)
        }
    }

    // MARK: - Summary

    @ViewBuilder
    private var summarySection: some View {
        if let summary = card.metadata.summary, !summary.isEmpty {
            VStack(alignment: .leading, spacing: Spacing.xs) {
                Text("Summary")
                    .font(.system(size: TypographyScale.label, weight: .medium))
                    .foregroundStyle(.secondary)
                Text(summary)
                    .font(.system(size: TypographyScale.body))
                    .foregroundStyle(.primary)
            }
        }
    }

    // MARK: - Notes

    private var noteSection: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            HStack {
                Text("Notes")
                    .font(.system(size: TypographyScale.label, weight: .medium))
                    .foregroundStyle(.secondary)
                Spacer()
                Button(isEditingNote ? "Done" : "Edit") {
                    if isEditingNote {
                        saveNote()
                    }
                    isEditingNote.toggle()
                }
                .font(.system(size: TypographyScale.label))
            }

            if isEditingNote {
                TextEditor(text: $noteText)
                    .font(.system(size: TypographyScale.body))
                    .frame(minHeight: 100)
                    .scrollContentBackground(.hidden)
                    .padding(Spacing.md)
                    .background(Color.gray.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: Radius.md))
            } else {
                let note = card.metadata.note ?? noteText
                if !note.isEmpty {
                    Text(note)
                        .font(.system(size: TypographyScale.body))
                        .foregroundStyle(.primary)
                } else {
                    Text("Add a note...")
                        .font(.system(size: TypographyScale.body))
                        .foregroundStyle(.tertiary)
                        .onTapGesture {
                            isEditingNote = true
                        }
                }
            }
        }
        .onAppear {
            noteText = card.metadata.note ?? ""
        }
    }

    // MARK: - Tags

    @ViewBuilder
    private var tagsSection: some View {
        if !card.tags.isEmpty {
            VStack(alignment: .leading, spacing: Spacing.md) {
                Text("Tags")
                    .font(.system(size: TypographyScale.label, weight: .medium))
                    .foregroundStyle(.secondary)

                FlowLayout(spacing: Spacing.md) {
                    ForEach(card.tags, id: \.self) { tag in
                        Text("#\(tag)")
                            .font(.system(size: TypographyScale.body))
                            .padding(.horizontal, Spacing.lg)
                            .padding(.vertical, Spacing.sm)
                            .background(Color.accentColor.opacity(0.08))
                            .clipShape(Capsule())
                    }
                }
            }
        }
    }

    // MARK: - Metadata

    private var metadataSection: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            if let url = card.url {
                Link(destination: URL(string: url)!) {
                    HStack(spacing: Spacing.xs) {
                        Image(systemName: "link")
                        Text(card.domain ?? url)
                            .lineLimit(1)
                    }
                    .font(.system(size: TypographyScale.label))
                }
            }

            if let author = card.metadata.authorName ?? card.metadata.author {
                Label(author, systemImage: "person")
                    .font(.system(size: TypographyScale.label))
                    .foregroundStyle(.secondary)
            }

            if let platform = card.metadata.platform {
                Label(platform.capitalized, systemImage: card.platform.systemImage)
                    .font(.system(size: TypographyScale.label))
                    .foregroundStyle(card.platform.accentColor)
            }
        }
    }

    // MARK: - Actions

    private var actionMenu: some View {
        Menu {
            if let url = card.url, let link = URL(string: url) {
                ShareLink(item: link)
                Link("Open in Browser", destination: link)
            }

            Divider()

            Button(role: .none) {
                Task { await cardsVM.archiveCard(card) }
                onDismiss()
            } label: {
                Label("Archive", systemImage: "archivebox")
            }

            Button(role: .destructive) {
                showDeleteConfirmation = true
            } label: {
                Label("Delete", systemImage: "trash")
            }
        } label: {
            Image(systemName: "ellipsis.circle")
        }
        .confirmationDialog("Delete this card?", isPresented: $showDeleteConfirmation) {
            Button("Delete", role: .destructive) {
                Task { await cardsVM.deleteCard(card) }
                onDismiss()
            }
        }
    }

    // MARK: - Helpers

    private func saveNote() {
        Task {
            try? await SupabaseService.shared.updateNote(card.id, note: noteText)
            card.metadata.note = noteText
        }
    }
}

// MARK: - Flow Layout (Tag Wrapping)

struct FlowLayout: Layout {
    let spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = layout(in: proposal.width ?? 0, subviews: subviews)
        return result.size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = layout(in: bounds.width, subviews: subviews)
        for (index, position) in result.positions.enumerated() {
            subviews[index].place(
                at: CGPoint(x: bounds.minX + position.x, y: bounds.minY + position.y),
                proposal: .unspecified
            )
        }
    }

    private func layout(in width: CGFloat, subviews: Subviews) -> (size: CGSize, positions: [CGPoint]) {
        var positions: [CGPoint] = []
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var maxWidth: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > width, x > 0 {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            positions.append(CGPoint(x: x, y: y))
            rowHeight = max(rowHeight, size.height)
            x += size.width + spacing
            maxWidth = max(maxWidth, x)
        }

        return (CGSize(width: maxWidth, height: y + rowHeight), positions)
    }
}
