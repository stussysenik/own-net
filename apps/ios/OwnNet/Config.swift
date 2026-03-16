import Foundation

// MARK: - App Configuration
// Centralized config for API endpoints, Supabase credentials, and feature flags.
// Values can be overridden via Info.plist or environment variables.

enum Config {

    // MARK: - Supabase

    /// Supabase project URL
    static var supabaseURL: String {
        infoValue(for: "SupabaseURL") ?? "https://YOUR_PROJECT.supabase.co"
    }

    /// Supabase anonymous key (safe to embed — RLS enforces access control)
    static var supabaseAnonKey: String {
        infoValue(for: "SupabaseAnonKey") ?? "YOUR_ANON_KEY"
    }

    // MARK: - API Endpoints

    /// POST endpoint for saving URLs (existing Vercel backend during Phase 1)
    static var apiSaveEndpoint: String {
        #if DEBUG
        return infoValue(for: "ApiEndpointDev") ?? apiSaveEndpointProd
        #else
        return apiSaveEndpointProd
        #endif
    }

    private static var apiSaveEndpointProd: String {
        infoValue(for: "ApiEndpoint") ?? "https://mymind.app/api/save"
    }

    // MARK: - App Group

    /// Shared App Group identifier for Keychain + UserDefaults sharing
    static let appGroup = "group.com.ownnet.app"

    // MARK: - Feature Flags

    /// Whether to use the Zig search engine (Phase 2)
    static var useZigSearch: Bool { false }

    /// Whether to use ElectricSQL sync (Phase 4)
    static var useElectricSync: Bool { false }

    // MARK: - Helpers

    private static func infoValue(for key: String) -> String? {
        Bundle.main.infoDictionary?[key] as? String
    }
}
