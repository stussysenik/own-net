import SwiftUI

// MARK: - OwnNet App Entry Point

@main
struct OwnNetApp: App {
    @StateObject private var cardsVM = CardsViewModel()
    @StateObject private var authVM = AuthViewModel()

    @AppStorage("themeMode") private var themeMode: String = ThemeMode.system.rawValue

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(cardsVM)
                .environmentObject(authVM)
                .preferredColorScheme(resolvedColorScheme)
                .tint(Color(hex: UserDefaults.standard.string(forKey: "accentHex") ?? "#FF6B4A"))
                .task {
                    await authVM.checkExistingSession()
                }
        }
    }

    private var resolvedColorScheme: ColorScheme? {
        ThemeMode(rawValue: themeMode)?.colorScheme
    }
}
