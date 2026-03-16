import SwiftUI

// MARK: - Masonry Grid View
// WaterfallLayout using iOS 16+ Layout protocol.
// 2 columns on mobile, adaptive on larger screens.
// Based on the breakpoint system from design-tokens.ts.

struct MasonryGridView<Content: View>: View {
    let items: [Card]
    let content: (Card) -> Content

    @Environment(\.horizontalSizeClass) private var sizeClass

    var body: some View {
        GeometryReader { proxy in
            let columns = GridConfig.columns(for: proxy.size.width)
            let gap = GridConfig.gap
            let columnWidth = (proxy.size.width - gap * CGFloat(columns - 1)) / CGFloat(columns)

            ScrollView {
                WaterfallLayout(columns: columns, spacing: gap) {
                    ForEach(items) { item in
                        content(item)
                            .frame(width: columnWidth)
                    }
                }
                .padding(.horizontal, Spacing.xs)
            }
        }
    }
}

// MARK: - Waterfall Layout (iOS 16+ Layout Protocol)
// Distributes items into columns, always placing the next item
// in the shortest column. Produces a Pinterest-style masonry grid.

struct WaterfallLayout: Layout {
    let columns: Int
    let spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let columnWidth = columnWidth(for: proposal.width ?? 300)
        var heights = Array(repeating: CGFloat.zero, count: columns)

        for subview in subviews {
            let minCol = heights.enumerated().min(by: { $0.element < $1.element })!.offset
            let size = subview.sizeThatFits(.init(width: columnWidth, height: nil))
            heights[minCol] += size.height + spacing
        }

        let maxHeight = heights.max() ?? 0
        return CGSize(width: proposal.width ?? 300, height: max(maxHeight - spacing, 0))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let columnWidth = columnWidth(for: bounds.width)
        var heights = Array(repeating: CGFloat.zero, count: columns)

        for subview in subviews {
            let minCol = heights.enumerated().min(by: { $0.element < $1.element })!.offset
            let x = bounds.minX + CGFloat(minCol) * (columnWidth + spacing)
            let y = bounds.minY + heights[minCol]

            let size = subview.sizeThatFits(.init(width: columnWidth, height: nil))
            subview.place(at: CGPoint(x: x, y: y), anchor: .topLeading, proposal: .init(width: columnWidth, height: size.height))

            heights[minCol] += size.height + spacing
        }
    }

    private func columnWidth(for totalWidth: CGFloat) -> CGFloat {
        (totalWidth - spacing * CGFloat(columns - 1)) / CGFloat(columns)
    }
}
