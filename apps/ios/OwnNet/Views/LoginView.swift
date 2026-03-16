import SwiftUI
import AuthenticationServices

// MARK: - Login View
// Apple Sign In flow → Supabase token exchange.

struct LoginView: View {
    @EnvironmentObject private var authVM: AuthViewModel

    var body: some View {
        VStack(spacing: Spacing.large) {
            Spacer()

            // Logo
            VStack(spacing: Spacing.xl) {
                Image(systemName: "brain")
                    .font(.system(size: 72))
                    .foregroundStyle(.accent)

                Text("OwnNet")
                    .font(.system(size: 28, weight: .bold))

                Text("Your mind, organized")
                    .font(.system(size: TypographyScale.body))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            // Sign In with Apple
            VStack(spacing: Spacing.xl) {
                SignInWithAppleButton(.signIn) { request in
                    request.requestedScopes = [.email, .fullName]
                } onCompletion: { result in
                    Task { await authVM.handleAppleSignIn(result) }
                }
                .signInWithAppleButtonStyle(.whiteOutline)
                .frame(height: Density.minTouchTarget)
                .clipShape(RoundedRectangle(cornerRadius: Radius.md))

                if let error = authVM.error {
                    Text(error)
                        .font(.system(size: TypographyScale.label))
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                }

                if authVM.isLoading {
                    ProgressView()
                }
            }
            .padding(.horizontal, Spacing.large)
            .padding(.bottom, Spacing.page)
        }
    }
}
