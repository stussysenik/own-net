import SwiftUI

// MARK: - Image Cache
// Async image loading with in-memory + disk cache.
// Uses URLCache for disk persistence and NSCache for fast in-memory access.

actor ImageCache {
    static let shared = ImageCache()

    /// In-memory cache (auto-evicts under memory pressure)
    private let memoryCache = NSCache<NSString, UIImage>()

    /// Disk cache via URLSession configuration
    private let session: URLSession

    private init() {
        memoryCache.countLimit = 200
        memoryCache.totalCostLimit = 100 * 1024 * 1024 // 100 MB

        let config = URLSessionConfiguration.default
        config.urlCache = URLCache(
            memoryCapacity: 50 * 1024 * 1024,  // 50 MB memory
            diskCapacity: 200 * 1024 * 1024     // 200 MB disk
        )
        config.requestCachePolicy = .returnCacheDataElseLoad
        session = URLSession(configuration: config)
    }

    // MARK: - Load Image

    /// Load an image from URL with cache-first strategy.
    /// Returns nil if the URL is invalid or the image fails to decode.
    func load(from urlString: String) async -> UIImage? {
        let key = urlString as NSString

        // 1. Check memory cache
        if let cached = memoryCache.object(forKey: key) {
            return cached
        }

        // 2. Fetch from network (URLCache handles disk cache automatically)
        guard let url = URL(string: urlString) else { return nil }

        do {
            let (data, _) = try await session.data(from: url)
            guard let image = UIImage(data: data) else { return nil }

            // Store in memory cache
            memoryCache.setObject(image, forKey: key, cost: data.count)
            return image
        } catch {
            return nil
        }
    }

    /// Prefetch images for a list of URLs (fire-and-forget)
    func prefetch(urls: [String]) {
        for url in urls {
            Task { _ = await load(from: url) }
        }
    }

    /// Clear all caches
    func clearAll() {
        memoryCache.removeAllObjects()
        session.configuration.urlCache?.removeAllCachedResponses()
    }
}

// MARK: - Cached Async Image View

/// SwiftUI view that loads images through ImageCache.
/// Shows a placeholder while loading, fades in the image on load.
struct CachedAsyncImage<Placeholder: View>: View {
    let url: String?
    @ViewBuilder let placeholder: () -> Placeholder

    @State private var image: UIImage?
    @State private var isLoading = false

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .transition(.opacity.animation(.easeIn(duration: 0.2)))
            } else {
                placeholder()
            }
        }
        .task(id: url) {
            guard let url, !url.isEmpty, !isLoading else { return }
            isLoading = true
            image = await ImageCache.shared.load(from: url)
            isLoading = false
        }
    }
}
