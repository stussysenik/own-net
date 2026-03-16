import Foundation

// MARK: - Card Metadata
// AI-extracted metadata stored in the card's JSONB column.
// Populated asynchronously after card creation via the enrichment pipeline.
// ~50 optional fields matching the Supabase schema exactly.

struct CardMetadata: Codable, Equatable, Sendable {

    // MARK: - Core AI Fields

    /// AI-generated summary (max 100 tokens)
    var summary: String?
    /// Dominant colors extracted from images (hex values)
    var colors: [String]?
    /// Additional images (carousels/galleries)
    var images: [String]?
    /// Objects detected in images
    var objects: [String]?
    /// OCR text extracted from images
    var ocrText: String?
    /// Price for product cards
    var price: String?
    /// Author name for articles/books/tweets
    var author: String?
    /// Author display name (e.g. "Elon Musk")
    var authorName: String?
    /// Author handle without @ (e.g. "elonmusk")
    var authorHandle: String?
    /// Author's profile avatar URL
    var authorAvatar: String?
    /// Estimated reading time in minutes
    var readingTime: Int?
    /// Original publication date (ISO string)
    var publishedAt: String?

    // MARK: - Platform-Specific Fields

    /// Source platform (twitter, instagram, youtube, etc.)
    var platform: String?
    /// Video duration (e.g. "1:24:30")
    var duration: String?
    /// View count for videos
    var viewCount: String?
    /// Subreddit for Reddit posts (e.g. "r/programming")
    var subreddit: String?
    /// Upvote count for Reddit
    var upvotes: String?
    /// Comment count
    var comments: String?
    /// Rating (e.g. "8.5" for IMDB)
    var rating: String?
    /// Release year for films
    var year: String?
    /// Director for films
    var director: String?

    // MARK: - Enrichment State

    /// Whether the card is currently being processed by AI
    var processing: Bool?
    /// Error message if enrichment failed
    var enrichmentError: String?
    /// Timestamp when enrichment failed
    var enrichmentFailedAt: String?
    /// Timestamp when enrichment completed
    var enrichedAt: String?
    /// Current enrichment pipeline stage
    var enrichmentStage: EnrichmentStage?

    // MARK: - User Edits

    /// User notes/thought (from detail view)
    var note: String?
    /// Timestamp when user last edited note
    var noteUpdatedAt: String?
    /// Timestamp when user last manually edited title (prevents AI overwrite)
    var titleEditedAt: String?
    /// Timestamp when user last manually edited summary (prevents AI overwrite)
    var summaryEditedAt: String?

    // MARK: - Carousel Fields (Instagram, etc.)

    /// Whether this is a carousel/multi-image post
    var isCarousel: Bool?
    /// Number of slides in carousel
    var slideCount: Int?
    /// Whether background carousel extraction is pending
    var carouselPending: Bool?
    /// Whether carousel extraction completed
    var carouselExtracted: Bool?
    /// Timestamp when carousel was extracted
    var carouselExtractedAt: String?
    /// Whether carousel extraction failed
    var carouselExtractionFailed: Bool?
    /// Error if extraction failed
    var carouselExtractionError: String?

    // MARK: - Social Engagement Metrics

    /// Engagement metrics for social posts
    var engagement: Engagement?

    // MARK: - Media Persistence (Instagram storage)

    /// Type of each media item in carousel order
    var mediaTypes: [MediaType]?
    /// Indices of video positions in carousel
    var videoPositions: [Int]?
    /// Whether media has been persisted to permanent storage
    var mediaPersisted: Bool?
    /// Original CDN URLs before persistence (debugging)
    var originalCdnUrls: [String]?

    // MARK: - Enrichment Timing

    /// Timing data for real-time ETA display
    var enrichmentTiming: EnrichmentTiming?

    // MARK: - Coding Keys (snake_case mapping for Supabase JSONB)

    enum CodingKeys: String, CodingKey {
        case summary, colors, images, objects, price, author, duration, platform
        case comments, rating, year, director, processing, engagement, note

        case ocrText = "ocr_text"
        case authorName = "author_name"
        case authorHandle = "author_handle"
        case authorAvatar = "author_avatar"
        case readingTime = "reading_time"
        case publishedAt = "published_at"
        case viewCount = "view_count"
        case subreddit, upvotes
        case enrichmentError = "enrichment_error"
        case enrichmentFailedAt = "enrichment_failed_at"
        case enrichedAt = "enriched_at"
        case enrichmentStage = "enrichment_stage"
        case noteUpdatedAt = "note_updated_at"
        case titleEditedAt = "title_edited_at"
        case summaryEditedAt = "summary_edited_at"
        case isCarousel = "is_carousel"
        case slideCount = "slide_count"
        case carouselPending = "carousel_pending"
        case carouselExtracted = "carousel_extracted"
        case carouselExtractedAt = "carousel_extracted_at"
        case carouselExtractionFailed = "carousel_extraction_failed"
        case carouselExtractionError = "carousel_extraction_error"
        case mediaTypes = "media_types"
        case videoPositions = "video_positions"
        case mediaPersisted = "media_persisted"
        case originalCdnUrls = "original_cdn_urls"
        case enrichmentTiming = "enrichment_timing"
    }
}

// MARK: - Enrichment Stage

enum EnrichmentStage: String, Codable, Sendable {
    case queued
    case fetching
    case analyzing
    case extracting
    case finalizing

    var displayName: String {
        switch self {
        case .queued: "Queued"
        case .fetching: "Fetching"
        case .analyzing: "Analyzing"
        case .extracting: "Extracting"
        case .finalizing: "Finalizing"
        }
    }
}

// MARK: - Engagement Metrics

struct Engagement: Codable, Equatable, Sendable {
    var likes: FlexibleCount?
    var retweets: FlexibleCount?
    var views: FlexibleCount?
    var comments: FlexibleCount?
    var replies: FlexibleCount?
}

/// Handles the TypeScript `number | string` union for engagement counts.
/// Supabase sometimes returns counts as strings, sometimes as numbers.
enum FlexibleCount: Codable, Equatable, Sendable {
    case int(Int)
    case string(String)

    var displayValue: String {
        switch self {
        case .int(let n): formatCount(n)
        case .string(let s): s
        }
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let n = try? container.decode(Int.self) {
            self = .int(n)
        } else if let s = try? container.decode(String.self) {
            self = .string(s)
        } else {
            throw DecodingError.typeMismatch(
                FlexibleCount.self,
                .init(codingPath: decoder.codingPath, debugDescription: "Expected Int or String")
            )
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .int(let n): try container.encode(n)
        case .string(let s): try container.encode(s)
        }
    }

    /// Formats large numbers with K/M suffixes (e.g. 1200 → "1.2K")
    private func formatCount(_ n: Int) -> String {
        if n >= 1_000_000 { return String(format: "%.1fM", Double(n) / 1_000_000) }
        if n >= 1_000 { return String(format: "%.1fK", Double(n) / 1_000) }
        return "\(n)"
    }
}

// MARK: - Media Type

enum MediaType: String, Codable, Sendable {
    case image
    case video
}

// MARK: - Enrichment Timing

struct EnrichmentTiming: Codable, Equatable, Sendable {
    /// Timestamp when enrichment started (ms since epoch)
    var startedAt: Int?
    /// Estimated total processing time in ms
    var estimatedTotalMs: Int?
    /// Platform being processed
    var platform: String?
    /// Time spent on scraping (ms)
    var scrapeMs: Int?
    /// Time spent on classification (ms)
    var classifyMs: Int?
    /// Total actual time (ms)
    var totalMs: Int?
    /// Timestamp when enrichment completed
    var completedAt: Int?
    /// Timestamp when the current stage was set (ms since epoch)
    var stageUpdatedAt: Int?

    enum CodingKeys: String, CodingKey {
        case platform
        case startedAt = "started_at"
        case estimatedTotalMs = "estimated_total_ms"
        case scrapeMs = "scrape_ms"
        case classifyMs = "classify_ms"
        case totalMs = "total_ms"
        case completedAt = "completed_at"
        case stageUpdatedAt = "stage_updated_at"
    }
}
