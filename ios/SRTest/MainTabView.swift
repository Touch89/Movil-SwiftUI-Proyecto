import SwiftUI

struct MainTabView: View {
    @Environment(CatalogStore.self) private var catalog

    @State private var tab: MainTab = .home

    var body: some View {
        // Ambas pilas viven a la vez para conservar su navegación al cambiar de pestaña.
        ZStack {
            HomeTab(tab: $tab)
                .opacity(tab == .home ? 1 : 0)
                .allowsHitTesting(tab == .home)
                .accessibilityHidden(tab != .home)

            ContentView(tab: $tab)
                .opacity(tab == .games ? 1 : 0)
                .allowsHitTesting(tab == .games)
                .accessibilityHidden(tab != .games)

            NavigationStack {
                ProfileScreen(tab: $tab)
            }
            .opacity(tab == .profile ? 1 : 0)
            .allowsHitTesting(tab == .profile)
            .accessibilityHidden(tab != .profile)
        }
        // Carga única aquí: el Dashboard y el catálogo comparten los datos.
        .task { await catalog.loadGames() }
    }
}

enum HomeRoute: Hashable {
    case favorites
}

private struct HomeTab: View {
    @Binding var tab: MainTab

    var body: some View {
        NavigationStack {
            DashboardScreen(tab: $tab)
                .navigationDestination(for: HomeRoute.self) { route in
                    switch route {
                    case .favorites: FavoritesScreen()
                    }
                }
                .navigationDestination(for: Game.self) { game in
                    CategoriesScreen(game: game)
                }
                .navigationDestination(for: LeaderboardTarget.self) { target in
                    LeaderboardScreen(target: target)
                }
        }
    }
}
