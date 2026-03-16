import SwiftUI
import AuthenticationServices

// MARK: - Auth ViewModel
// Manages Apple Sign In → Supabase token exchange → Keychain storage.
// Supports auto-refresh on 401 and session persistence across launches.

@MainActor
final class AuthViewModel: ObservableObject {

    // MARK: - Published State

    @Published var isAuthenticated = false
    @Published var isLoading = false
    @Published var error: String?
    @Published var userEmail: String?

    // MARK: - Private

    private let keychain = KeychainService.shared
    private let supabase = SupabaseService.shared

    // MARK: - Lifecycle

    /// Check for existing session on app launch
    func checkExistingSession() async {
        isLoading = true

        // Try to restore session from Keychain
        if let token = await keychain.getToken() {
            do {
                // Validate the token is still valid
                try await supabase.restoreSession(
                    accessToken: token,
                    refreshToken: "" // TODO: Store refresh token separately
                )
                isAuthenticated = true
                userEmail = try? await supabase.client.auth.session.user.email
            } catch {
                // Token expired — need fresh login
                await keychain.clearToken()
                isAuthenticated = false
            }
        }

        isLoading = false
    }

    // MARK: - Apple Sign In

    /// Handle the Apple Sign In authorization result.
    /// Exchanges the Apple ID credential with Supabase for a session.
    func handleAppleSignIn(_ result: Result<ASAuthorization, Error>) async {
        isLoading = true
        error = nil

        switch result {
        case .success(let authorization):
            guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential,
                  let identityToken = credential.identityToken,
                  let tokenString = String(data: identityToken, encoding: .utf8) else {
                error = "Invalid Apple Sign In credential"
                isLoading = false
                return
            }

            do {
                // Exchange Apple ID token with Supabase
                try await supabase.client.auth.signInWithIdToken(
                    credentials: .init(
                        provider: .apple,
                        idToken: tokenString
                    )
                )

                // Store the session token in shared Keychain
                let session = try await supabase.client.auth.session
                try await keychain.setToken(session.accessToken)

                isAuthenticated = true
                userEmail = session.user.email

            } catch {
                self.error = error.localizedDescription
            }

        case .failure(let error):
            // Don't show error if user cancelled
            if (error as? ASAuthorizationError)?.code != .canceled {
                self.error = error.localizedDescription
            }
        }

        isLoading = false
    }

    // MARK: - Sign Out

    func signOut() async {
        do {
            try await supabase.client.auth.signOut()
        } catch {
            // Sign out locally even if network fails
        }

        await keychain.clearToken()
        isAuthenticated = false
        userEmail = nil
    }
}
