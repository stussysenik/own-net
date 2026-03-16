import SwiftUI

// MARK: - Platform
// Detects the source platform from a URL and provides brand-accurate styling.
// Ported from platforms.ts — 19 platforms with detection, colors, and icons.

enum Platform: String, Codable, CaseIterable, Sendable {
    case twitter
    case mastodon
    case instagram
    case youtube
    case reddit
    case letterboxd
    case imdb
    case goodreads
    case amazon
    case storygraph
    case spotify
    case github
    case tiktok
    case linkedin
    case pinterest
    case medium
    case substack
    case perplexity
    case unknown

    // MARK: - Display Properties

    var displayName: String {
        switch self {
        case .twitter: "X"
        case .mastodon: "Mastodon"
        case .instagram: "Instagram"
        case .youtube: "YouTube"
        case .reddit: "Reddit"
        case .letterboxd: "Letterboxd"
        case .imdb: "IMDb"
        case .goodreads: "Goodreads"
        case .amazon: "Amazon"
        case .storygraph: "StoryGraph"
        case .spotify: "Spotify"
        case .github: "GitHub"
        case .tiktok: "TikTok"
        case .linkedin: "LinkedIn"
        case .pinterest: "Pinterest"
        case .medium: "Medium"
        case .substack: "Substack"
        case .perplexity: "Perplexity"
        case .unknown: "Web"
        }
    }

    /// Brand-accurate accent color (hex from design tokens)
    var accentColor: Color {
        Color(hex: accentHex)
    }

    /// Hex value for the accent color
    var accentHex: String {
        switch self {
        case .twitter: "#000000"
        case .mastodon: "#6364FF"
        case .instagram: "#E4405F"
        case .youtube: "#FF0000"
        case .reddit: "#FF4500"
        case .letterboxd: "#00E054"
        case .imdb: "#F5C518"
        case .goodreads: "#553B08"
        case .amazon: "#FF9900"
        case .storygraph: "#9B7EBD"
        case .spotify: "#1DB954"
        case .github: "#24292E"
        case .tiktok: "#000000"
        case .linkedin: "#0A66C2"
        case .pinterest: "#E60023"
        case .medium: "#000000"
        case .substack: "#FF6719"
        case .perplexity: "#20808D"
        case .unknown: "#6B7280"
        }
    }

    /// Background color with opacity for badges/chips
    var backgroundColor: Color {
        accentColor.opacity(0.08)
    }

    /// SF Symbol name for the platform
    var systemImage: String {
        switch self {
        case .twitter: "bird"
        case .mastodon: "at"
        case .instagram: "camera"
        case .youtube: "play.rectangle.fill"
        case .reddit: "bubble.left.fill"
        case .letterboxd: "film"
        case .imdb: "film"
        case .goodreads: "book"
        case .amazon: "shippingbox"
        case .storygraph: "bookmark"
        case .spotify: "music.note"
        case .github: "chevron.left.forwardslash.chevron.right"
        case .tiktok: "video"
        case .linkedin: "person.2"
        case .pinterest: "pin"
        case .medium: "doc.text"
        case .substack: "envelope"
        case .perplexity: "sparkles"
        case .unknown: "globe"
        }
    }

    /// Whether this is a video platform
    var isVideo: Bool {
        switch self {
        case .youtube, .tiktok: true
        default: false
        }
    }

    /// Whether this is a social media platform
    var isSocial: Bool {
        switch self {
        case .twitter, .mastodon, .instagram, .reddit, .tiktok, .linkedin: true
        default: false
        }
    }

    // MARK: - Detection

    /// Detects platform from a URL string. Matches patterns from platforms.ts.
    static func detect(from url: String?) -> Platform {
        guard let url, !url.isEmpty else { return .unknown }
        let lower = url.lowercased()

        // Twitter/X
        if lower.contains("twitter.com") || lower.contains("x.com") { return .twitter }

        // Mastodon instances
        if lower.contains("mastodon") || lower.contains("mathstodon") ||
           lower.contains("fosstodon") || lower.contains("hachyderm.io") ||
           lower.contains("mas.to") || lower.contains("mstdn.social") ||
           lower.contains("mstdn.jp") || lower.contains("infosec.exchange") ||
           lower.contains("sigmoid.social") { return .mastodon }

        if lower.contains("instagram.com") { return .instagram }
        if lower.contains("youtube.com") || lower.contains("youtu.be") { return .youtube }
        if lower.contains("reddit.com") { return .reddit }
        if lower.contains("letterboxd.com") { return .letterboxd }
        if lower.contains("imdb.com") { return .imdb }
        if lower.contains("spotify.com") || lower.contains("open.spotify.com") { return .spotify }
        if lower.contains("github.com") { return .github }
        if lower.contains("tiktok.com") { return .tiktok }
        if lower.contains("linkedin.com") { return .linkedin }
        if lower.contains("pinterest.com") || lower.contains("pin.it") { return .pinterest }
        if lower.contains("medium.com") { return .medium }
        if lower.contains("substack.com") { return .substack }
        if lower.contains("goodreads.com") { return .goodreads }
        if lower.contains("amazon.com") || lower.contains("amazon.co") || lower.contains("amzn.") { return .amazon }
        if lower.contains("thestorygraph.com") || lower.contains("storygraph.com") { return .storygraph }
        if lower.contains("perplexity.ai") { return .perplexity }

        return .unknown
    }

    /// Extracts a clean domain from a URL (strips www.)
    static func extractDomain(from url: String?) -> String? {
        guard let url, let components = URLComponents(string: url) else { return nil }
        return components.host?.replacingOccurrences(of: "www.", with: "")
    }

    // MARK: - YouTube Utilities

    /// Extracts YouTube video ID from various URL formats
    static func youTubeVideoID(from url: String) -> String? {
        // youtube.com/watch?v=VIDEO_ID
        if let range = url.range(of: #"youtube\.com/watch\?v=([^&]+)"#, options: .regularExpression) {
            let match = url[range]
            if let eqIdx = match.range(of: "v=") {
                return String(match[eqIdx.upperBound...])
            }
        }
        // youtu.be/VIDEO_ID
        if let range = url.range(of: #"youtu\.be/([^?]+)"#, options: .regularExpression) {
            let path = url[range]
            if let slashIdx = path.range(of: "/") {
                return String(path[slashIdx.upperBound...])
            }
        }
        // youtube.com/shorts/VIDEO_ID
        if let range = url.range(of: #"youtube\.com/shorts/([^?]+)"#, options: .regularExpression) {
            let path = url[range]
            if let lastSlash = path.lastIndex(of: "/") {
                return String(path[path.index(after: lastSlash)...])
            }
        }
        return nil
    }

    /// Checks if a URL is a playable video URL
    static func isVideoURL(_ url: String?) -> Bool {
        guard let url else { return false }
        let lower = url.lowercased()
        return lower.contains("youtube.com/watch") ||
               lower.contains("youtu.be/") ||
               lower.contains("youtube.com/shorts") ||
               lower.contains("vimeo.com/") ||
               lower.contains("twitch.tv/")
    }
}

// MARK: - Color Extension for Hex Support

extension Color {
    /// Initialize a Color from a hex string (e.g. "#FF6B4A")
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        let scanner = Scanner(string: hex)
        var rgb: UInt64 = 0
        scanner.scanHexInt64(&rgb)

        let r = Double((rgb >> 16) & 0xFF) / 255
        let g = Double((rgb >> 8) & 0xFF) / 255
        let b = Double(rgb & 0xFF) / 255

        self.init(red: r, green: g, blue: b)
    }
}
