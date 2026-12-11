import SwiftUI

/// Pestaña "Juegos": catálogo y categorías.
struct ContentView: View {
    @Binding var tab: MainTab

    var body: some View {
        NavigationStack {
            GamesScreen(tab: $tab)
                .navigationDestination(for: Game.self) { game in
                    CategoriesScreen(game: game)
                }
                .navigationDestination(for: LeaderboardTarget.self) { target in
                    LeaderboardScreen(target: target)
                }
        }
    }
}
