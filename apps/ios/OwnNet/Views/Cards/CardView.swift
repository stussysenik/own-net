import SwiftUI

// MARK: - Card View
// Platform-aware card renderer for the masonry grid.
// Routes to platform-specific styles (Twitter dark, Instagram gradient, etc.)
// while maintaining a consistent card shell.

struct CardView: View {
    let card: Card
    var onTap: (() -> Void)?

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Button(action: { onTap?() }) {
            VStack(alignment: .leading, spacing: 0) {
                // Image section (if available)
                if let imageUrl = card.imageUrl {
                    imageSection(imageUrl)
                }

                // Content section
                contentSection
            }
            .background(cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: Radius.md))
            .overlay(
                RoundedRectangle(cornerRadius: Radius.md)
                    .inset(by: 0.5)
                    .stroke(borderColor, lineWidth: 0.5)
            )
            .cardShadow()
        }
        .buttonStyle(.plain)
    }

    // MARK: - Image Section

    @ViewBuilder
    private func imageSection(_ url: String) -> some View {
        ZStack(alignment: .topLeading) {
            CachedAsyncImage(url: url) {
                Rectangle()
                    .fill(Color.gray.opacity(0.1))
                    .aspectRatio(aspectRatio, contentMode: .fit)
            }
            .clipped()

            // Platform badge (top-left)
            if card.platform != .unknown {
                platformBadge
                    .padding(Spacing.md)
            }

            // Processing badge (top-right)
            if card.isProcessing {
                processingBadge
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .padding(Spacing.md)
            }
        }
    }

    // MARK: - Content Section

    private var contentSection: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            // Platform accent border
            if card.platform != .unknown {
                Rectangle()
                    .fill(card.platform.accentColor)
                    .frame(height: Density.cardBorderLeftWidth)
            }

            VStack(alignment: .leading, spacing: Spacing.xs) {
                // Title
                if let title = card.title, !title.isEmpty {
                    Text(title)
                        .font(.system(size: TypographyScale.body, weight: .medium))
                        .lineLimit(Truncation.cardTitle)
                        .foregroundStyle(.primary)
                }

                // Summary/description
                if let summary = card.metadata.summary, !summary.isEmpty {
                    Text(summary)
                        .font(.system(size: TypographyScale.caption))
                        .lineLimit(Truncation.cardSummary)
                        .foregroundStyle(.secondary)
                }

                // Note content (for note-type cards)
                if card.type == .note, let content = card.content, !content.isEmpty {
                    Text(content)
                        .font(.system(size: TypographyScale.caption))
                        .lineLimit(Truncation.notePreview)
                        .foregroundStyle(.primary)
                }

                // Author
                if let author = card.metadata.authorName ?? card.metadata.authorHandle {
                    HStack(spacing: Spacing.xs) {
                        Image(systemName: "person.circle.fill")
                            .font(.system(size: Density.badgeIconSize))
                        Text(author)
                            .font(.system(size: TypographyScale.label))
                    }
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: Density.authorNameMaxWidth, alignment: .leading)
                }

                // Tags
                if !card.tags.isEmpty {
                    tagsRow
                }

                // Domain + metadata row
                metadataRow
            }
            .padding(Spacing.lg)
        }
    }

    // MARK: - Tags

    private var tagsRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Spacing.xs) {
                ForEach(card.tags.prefix(4), id: \.self) { tag in
                    Text("#\(tag)")
                        .font(.system(size: TypographyScale.label))
                        .padding(.horizontal, Density.badgePaddingX)
                        .padding(.vertical, Density.badgePaddingY)
                        .background(Color.accentColor.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: Radius.sm))
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    // MARK: - Metadata Row

    private var metadataRow: some View {
        HStack(spacing: Spacing.md) {
            // Domain
            if let domain = card.domain {
                Text(domain)
                    .font(.system(size: TypographyScale.label))
                    .foregroundStyle(.tertiary)
                    .lineLimit(1)
                    .frame(maxWidth: Density.domainBadgeMaxWidth, alignment: .leading)
            }

            Spacer()

            // Platform-specific metadata
            platformMetadata
        }
    }

    // MARK: - Platform-Specific Metadata

    @ViewBuilder
    private var platformMetadata: some View {
        switch card.platform {
        case .youtube:
            if let duration = card.metadata.duration {
                metaBadge(icon: "clock", text: duration)
            }
        case .reddit:
            if let upvotes = card.metadata.upvotes {
                metaBadge(icon: "arrow.up", text: upvotes)
            }
        case .letterboxd, .imdb:
            if let rating = card.metadata.rating {
                metaBadge(icon: "star.fill", text: rating)
            }
        case .amazon:
            if let price = card.metadata.price {
                metaBadge(icon: "tag", text: price)
            }
        default:
            EmptyView()
        }
    }

    private func metaBadge(icon: String, text: String) -> some View {
        HStack(spacing: 2) {
            Image(systemName: icon)
                .font(.system(size: Density.badgeIconSize))
            Text(text)
                .font(.system(size: TypographyScale.label))
        }
        .foregroundStyle(.secondary)
    }

    // MARK: - Platform Badge

    private var platformBadge: some View {
        HStack(spacing: 4) {
            Image(systemName: card.platform.systemImage)
                .font(.system(size: Density.badgeIconSize))
            Text(card.platform.displayName)
                .font(.system(size: TypographyScale.label, weight: .medium))
        }
        .padding(.horizontal, Density.badgePaddingX)
        .padding(.vertical, Density.badgePaddingY)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: Radius.sm))
    }

    // MARK: - Processing Badge

    private var processingBadge: some View {
        HStack(spacing: 4) {
            ProgressView()
                .scaleEffect(0.6)
            if let stage = card.metadata.enrichmentStage {
                Text(stage.displayName)
                    .font(.system(size: TypographyScale.micro))
            }
        }
        .padding(.horizontal, Density.badgePaddingX)
        .padding(.vertical, Density.badgePaddingY)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: Radius.sm))
    }

    // MARK: - Computed Styles

    private var cardBackground: Color {
        colorScheme == .dark ? ThemeColors.darkCard : ThemeColors.lightCard
    }

    private var borderColor: Color {
        colorScheme == .dark
            ? Color.white.opacity(0.06)
            : Color.black.opacity(0.06)
    }

    /// Aspect ratio based on card type / platform
    private var aspectRatio: CGFloat {
        switch card.platform {
        case .instagram: 1.0         // square
        case .youtube: 16.0 / 9.0   // widescreen
        case .letterboxd, .imdb: 2.0 / 3.0  // poster
        default:
            if card.type == .movie || card.type == .book {
                return 2.0 / 3.0
            }
            return 1.618 // golden ratio
        }
    }
}
