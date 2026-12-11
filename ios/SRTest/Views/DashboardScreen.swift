import SwiftUI

struct DashboardScreen: View {
    @Binding var tab: MainTab

    @Environment(SessionStore.self) private var session
    @Environment(CatalogStore.self) private var catalog
    @Environment(FavoritesStore.self) private var favorites

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                greeting

                HStack(spacing: 10) {
                    StatCard(
                        value: catalog.games.value.map { "\($0.count)" } ?? "–",
                        label: "Juegos en catálogo"
                    )
                    StatCard(value: favoritesCount, label: "Favoritos")
                }
                .padding(.horizontal, 14)
                .padding(.top, 18)

                Text("Accesos rápidos")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(Theme.textPrimary)
                    .padding(.horizontal, 22)
                    .padding(.top, 28)
                    .padding(.bottom, 12)

                VStack(spacing: 9) {
                    NavigationLink(value: HomeRoute.favorites) {
                        QuickAccessRow(title: "Mis favoritos", systemImage: "star")
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("quick-favorites")

                    Button {
                        tab = .games
                    } label: {
                        QuickAccessRow(title: "Explorar juegos", systemImage: "gamecontroller")
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 14)

                AdSlot(placement: "dashboard")
                    .padding(.horizontal, 14)
                    .padding(.top, 24)

                if let email = session.email {
                    Text(email)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Theme.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 28)
                }

                Button {
                    session.signOut()
                } label: {
                    Text(session.isGuest ? "Salir del modo invitado" : "Cerrar sesión")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color(hex: 0xFF8A7A))
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.plain)
                .padding(.top, session.email == nil ? 28 : 4)
                .padding(.bottom, 24)
            }
        }
        .scrollIndicators(.hidden)
        .background(AppBackground())
        .safeAreaInset(edge: .bottom, spacing: 0) {
            AppTabBar(selection: $tab)
        }
        .navigationTitle("Inicio")
        .toolbar(.hidden, for: .navigationBar)
    }

    private var favoritesCount: String {
        if session.isGuest { return "–" }
        return favorites.favorites.value.map { "\($0.count)" } ?? "–"
    }

    private var greeting: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 7) {
                Circle()
                    .fill(Theme.blue)
                    .frame(width: 6, height: 6)
                    .shadow(color: Theme.blue, radius: 6)
                Text(verbatim: "SPEEDRUN.COM")
                    .font(.system(size: 10, weight: .heavy))
                    .tracking(1.7)
                    .foregroundStyle(Theme.gold)
            }

            Text("Hola, \(session.displayName)")
                .font(.system(size: 32, weight: .bold))
                .tracking(-1.4)
                .foregroundStyle(Theme.textPrimary)
                .lineLimit(2)

            Text(session.isGuest ? "Estás explorando como invitado" : "Tu actividad en el catálogo")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Color(hex: 0x7F8793))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 22)
        .padding(.top, 26)
    }
}

private struct StatCard: View {
    let value: String
    let label: LocalizedStringKey

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(value)
                .font(.system(size: 28, weight: .bold))
                .foregroundStyle(Theme.blue)
            Text(label)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .gameCardStyle()
        .accessibilityElement(children: .combine)
    }
}

private struct QuickAccessRow: View {
    let title: LocalizedStringKey
    let systemImage: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: systemImage)
                .font(.system(size: 16))
                .foregroundStyle(Theme.blue)
                .frame(width: 32)
            Text(title)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Theme.textPrimary)
            Spacer()
            Image(systemName: "chevron.right")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Color(hex: 0x69737F))
        }
        .gameCardStyle()
    }
}
