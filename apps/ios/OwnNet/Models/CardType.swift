import Foundation

// MARK: - Card Type
// Maps to the 10 content types supported by the system.
// Each type determines rendering style in the masonry grid.

enum CardType: String, Codable, CaseIterable, Identifiable {
    case article
    case image
    case note
    case product
    case book
    case video
    case audio
    case social
    case movie
    case website

    var id: String { rawValue }

    /// Human-readable display name
    var displayName: String {
        switch self {
        case .article: "Article"
        case .image: "Image"
        case .note: "Note"
        case .product: "Product"
        case .book: "Book"
        case .video: "Video"
        case .audio: "Audio"
        case .social: "Social"
        case .movie: "Movie"
        case .website: "Website"
        }
    }

    /// SF Symbol name for the type
    var systemImage: String {
        switch self {
        case .article: "doc.text"
        case .image: "photo"
        case .note: "note.text"
        case .product: "bag"
        case .book: "book"
        case .video: "play.rectangle"
        case .audio: "waveform"
        case .social: "bubble.left"
        case .movie: "film"
        case .website: "globe"
        }
    }
}
