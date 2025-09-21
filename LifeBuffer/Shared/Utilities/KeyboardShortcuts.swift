import SwiftUI

struct KeyboardShortcuts: ViewModifier {
    @EnvironmentObject var appState: AppState

    func body(content: Content) -> some View {
        content
            .onKeyPress(.leftArrow) {
                appState.navigateToPreviousDay()
                return .handled
            }
            .onKeyPress(.rightArrow) {
                appState.navigateToNextDay()
                return .handled
            }
            .onKeyPress(.space) {
                // Handle space key for context-dependent actions
                return .handled
            }
    }
}

extension View {
    func keyboardShortcuts() -> some View {
        modifier(KeyboardShortcuts())
    }
}