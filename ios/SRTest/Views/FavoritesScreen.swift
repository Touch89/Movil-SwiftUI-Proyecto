import SwiftUI

/// Cuarta pantalla: juegos favoritos del usuario, guardados en Firestore.
struct FavoritesScreen: View {
    @Environment(SessionStore.self) private var session
    @Environment(CatalogStore.self) private var catalog
    @Environment(FavoritesStore.self) private var favorites

    @State private var query = ""

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                content
                    .padding(.horizontal, 14)
                    .padding(.top, 8)
                    .padding(.bottom, 20)

                AdSlot(placement: "favorites")
                    .padding(.horizontal, 14)
                    .padding(.bottom, 32)
            }
        }
        .scrollIndicators(.hidden)
        .background(AppBackground())
        .navigationTitle("Favoritos")
        .navigationBarTitleDisplayMode(.large)
        .searchable(text: $query, prompt: "Buscar en favoritos")
    }

    @ViewBuilder
    private var content: some View {
        if session.isGuest {
            StateCard(
                systemImage: "star",
                title: "Crea una cuenta",
                message: "Crea una cuenta para guardar tus juegos favoritos."
            )
        } else {
            switch favorites.favorites {
            case .loading:
                ProgressView()
                    .tint(Theme.blue)
                    .padding(.top, 64)
            case .failure(let message):
                StateCard(systemImage: "waveform.path.ecg", title: "Fuera de ruta", message: message)
            case .success(let items):
                list(items)
            }
        }
    }

    @ViewBuilder
    private func list(_ items: [FavoriteGame]) -> some View {
        let filtered = items.filter {
            query.isEmpty || $0.title.localizedCaseInsensitiveContains(query)
        }

        if items.isEmpty {
            StateCard(
                systemImage: "star",
                title: "Sin favoritos",
                message: "Abre un juego del catálogo y toca la estrella para guardarlo aquí."
            )
        } else if filtered.isEmpty {
            StateCard(
                systemImage: "magnifyingglass",
                title: "Sin resultados",
                message: "Ningún favorito coincide con “\(query)”."
            )
        } else {
            VStack(spacing: 9) {
                if let error = favorites.actionError {
                    FormError(message: error)
                }
                ForEach(filtered) { favorite in
                    row(favorite)
                }
            }
        }
    }

    private func row(_ favorite: FavoriteGame) -> some View {
        HStack(spacing: 0) {
            // Se abre el juego completo desde el catálogo; si aún no cargó, la fila no navega.
            if let game = catalog.games.value?.first(where: { $0.id == favorite.gameID }) {
                NavigationLink(value: game) {
                    FavoriteRowContent(favorite: favorite)
                }
                .buttonStyle(.plain)
            } else {
                FavoriteRowContent(favorite: favorite)
            }

            Button {
                Task { await favorites.remove(gameID: favorite.gameID) }
            } label: {
                Image(systemName: "star.fill")
                    .font(.system(size: 16))
                    .foregroundStyle(Theme.gold)
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Quitar \(favorite.title) de favoritos")
        }
        .gameCardStyle()
    }
}

private struct FavoriteRowContent: View {
    let favorite: FavoriteGame

    var body: some View {
        HStack(spacing: 0) {
            CoverImage(url: favorite.coverImageURL) {
                CoverFallback()
            }
            .frame(width: 57, height: 73)
            .background(Color(hex: 0x151921))
            .clipShape(RoundedRectangle(cornerRadius: 10))

            VStack(alignment: .leading, spacing: 9) {
                Text(favorite.title)
                    .font(.system(size: 15, weight: .semibold))
                    .lineLimit(2)
                    .foregroundStyle(Theme.textPrimary)
                Text(favorite.released.map { String($0) } ?? "Sin fecha")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Theme.textSecondary)
            }
            .padding(.leading, 14)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
