import SwiftUI

// MARK: - Settings View
// Theme customization: accent color, dark mode, font selection.
// Ported from SettingsModal.tsx.

struct SettingsView: View {
    @AppStorage("themeMode") private var themeMode: String = ThemeMode.system.rawValue
    @AppStorage("accentHex") private var accentHex: String = "#FF6B4A"

    @EnvironmentObject private var authVM: AuthViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                // MARK: - Appearance
                Section("Appearance") {
                    // Theme mode
                    Picker("Theme", selection: $themeMode) {
                        ForEach(ThemeMode.allCases) { mode in
                            Text(mode.displayName).tag(mode.rawValue)
                        }
                    }

                    // Accent color
                    VStack(alignment: .leading, spacing: Spacing.md) {
                        Text("Accent Color")
                            .font(.system(size: TypographyScale.body))

                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 44))], spacing: Spacing.md) {
                            ForEach(AccentPreset.presets) { preset in
                                Circle()
                                    .fill(preset.primary)
                                    .frame(width: 36, height: 36)
                                    .overlay(
                                        Circle()
                                            .strokeBorder(.white, lineWidth: accentHex == preset.primaryHex ? 3 : 0)
                                    )
                                    .shadow(color: preset.primary.opacity(0.4), radius: accentHex == preset.primaryHex ? 4 : 0)
                                    .onTapGesture {
                                        withAnimation(.easeInOut(duration: 0.2)) {
                                            accentHex = preset.primaryHex
                                        }
                                    }
                            }
                        }
                    }
                    .padding(.vertical, Spacing.xs)
                }

                // MARK: - Account
                Section("Account") {
                    if authVM.isAuthenticated {
                        if let email = authVM.userEmail {
                            HStack {
                                Label("Email", systemImage: "envelope")
                                Spacer()
                                Text(email)
                                    .foregroundStyle(.secondary)
                            }
                        }

                        Button("Sign Out", role: .destructive) {
                            Task { await authVM.signOut() }
                        }
                    } else {
                        Text("Not signed in")
                            .foregroundStyle(.secondary)
                    }
                }

                // MARK: - About
                Section("About") {
                    HStack {
                        Text("Version")
                        Spacer()
                        Text(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
