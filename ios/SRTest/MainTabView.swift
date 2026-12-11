import SwiftUI

struct MainTabView: View {
    @Environment(CatalogStore.self) private var catalog

    @State private var tab: MainTab = .home

    var body: some View {
        // TabView nativo: conserva la navegación de cada pestaña y solo expone la activa a VoiceOver.
        // Su barra se oculta porque la app dibuja la suya (`AppTabBar`) solo en las pantallas raíz.
        TabView(selection: $tab) {
            HomeTab(tab: $tab)
                .toolbar(.hidden, for: .tabBar)
                .tag(MainTab.home)

            ContentView(tab: $tab)
                .toolbar(.hidden, for: .tabBar)
                .tag(MainTab.games)

            NavigationStack {
                ProfileScreen(tab: $tab)
            }
            .toolbar(.hidden, for: .tabBar)
            .tag(MainTab.profile)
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
