import SwiftUI
import Combine

enum AppTheme: String, CaseIterable {
    case auto = "auto"
    case light = "light"
    case dark = "dark"

    var displayName: String {
        switch self {
        case .auto: return "Auto"
        case .light: return "Light"
        case .dark: return "Dark"
        }
    }

    var icon: String {
        switch self {
        case .auto: return "circle.lefthalf.filled"
        case .light: return "sun.max"
        case .dark: return "moon"
        }
    }
}

class ThemeManager: ObservableObject {
    static let shared = ThemeManager()

    @Published var selectedTheme: AppTheme = .auto
    @Published var currentColorScheme: ColorScheme = .light

    private var cancellables = Set<AnyCancellable>()

    init() {
        loadSavedTheme()
        updateColorScheme()

        // Listen for theme changes
        $selectedTheme
            .sink { [weak self] _ in
                self?.saveTheme()
                self?.updateColorScheme()
            }
            .store(in: &cancellables)
    }

    private func loadSavedTheme() {
        if let savedTheme = UserDefaults.standard.string(forKey: "selectedTheme"),
           let theme = AppTheme(rawValue: savedTheme) {
            selectedTheme = theme
        }
    }

    private func saveTheme() {
        UserDefaults.standard.set(selectedTheme.rawValue, forKey: "selectedTheme")
    }

    private func updateColorScheme() {
        switch selectedTheme {
        case .auto:
            // Will be handled by the app's environment
            currentColorScheme = UITraitCollection.current.userInterfaceStyle == .dark ? .dark : .light
        case .light:
            currentColorScheme = .light
        case .dark:
            currentColorScheme = .dark
        }
    }

    func setTheme(_ theme: AppTheme) {
        selectedTheme = theme
    }

    // Listen to system appearance changes when in auto mode
    func systemAppearanceChanged(to colorScheme: ColorScheme) {
        if selectedTheme == .auto {
            currentColorScheme = colorScheme
        }
    }
}

// MARK: - Custom Colors
extension Color {
    // Custom Accent Color
    static let customAccent = Color(hexString: "#FF893F")  // Custom orange accent color

    // Custom Dark Mode Colors - Lighter Dark Blue Theme
    static let customDarkPrimary = Color(hexString: "#1A1B26")      // Primary dark background (darker navy)
    static let customDarkSecondary = Color(hexString: "#24283B")   // Secondary dark background (lighter navy)
    static let customDarkTertiary = Color(hexString: "#292E42")    // Tertiary elements (medium navy)
    static let customDarkQuaternary = Color(hexString: "#3B4261")  // Cards/elevated surfaces (light navy)

    // Adaptive colors that change based on color scheme
    static func adaptiveBackground(_ colorScheme: ColorScheme) -> Color {
        colorScheme == .dark ? .customDarkPrimary : Color(.systemBackground)
    }

    static func adaptiveSecondaryBackground(_ colorScheme: ColorScheme) -> Color {
        colorScheme == .dark ? .customDarkSecondary : Color(.secondarySystemBackground)
    }

    static func adaptiveTertiaryBackground(_ colorScheme: ColorScheme) -> Color {
        colorScheme == .dark ? .customDarkTertiary : Color(.tertiarySystemBackground)
    }

    static func adaptiveQuaternaryBackground(_ colorScheme: ColorScheme) -> Color {
        colorScheme == .dark ? .customDarkQuaternary : Color(.quaternarySystemFill)
    }

    static func adaptiveBorder(_ colorScheme: ColorScheme) -> Color {
        colorScheme == .dark ? Color(hexString: "#4C5470") : Color(.separator)
    }

    static func adaptiveCardBackground(_ colorScheme: ColorScheme) -> Color {
        colorScheme == .dark ? .customDarkQuaternary : .white
    }

    // Helper for creating colors from hex
    init(hexString: String) {
        let hex = hexString.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (1, 1, 1, 0)
        }

        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue:  Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

// MARK: - Theme-aware Environment
struct ThemeEnvironment: ViewModifier {
    @StateObject private var themeManager = ThemeManager.shared
    @Environment(\.colorScheme) var systemColorScheme

    func body(content: Content) -> some View {
        content
            .environmentObject(themeManager)
            .preferredColorScheme(
                themeManager.selectedTheme == .auto ? nil :
                themeManager.selectedTheme == .dark ? .dark : .light
            )
            .onChange(of: systemColorScheme) { _, newColorScheme in
                themeManager.systemAppearanceChanged(to: newColorScheme)
            }
    }
}

extension View {
    func withThemeEnvironment() -> some View {
        modifier(ThemeEnvironment())
    }
}