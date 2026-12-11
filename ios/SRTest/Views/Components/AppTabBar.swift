import SwiftUI

enum MainTab: Hashable {
    case home
    case games
    case profile
}

/// Barra propia y no un `TabView`: debe aparecer solo en las pantallas raíz y no en las que se apilan.
struct AppTabBar: View {
    @Binding var selection: MainTab

    var body: some View {
        HStack(spacing: 0) {
            TabBarItem(title: "Inicio", systemImage: "house", id: "tab-home", isActive: selection == .home) {
                selection = .home
            }
            TabBarItem(title: "Juegos", systemImage: "gamecontroller", id: "tab-games", isActive: selection == .games) {
                selection = .games
            }
            TabBarItem(title: "Perfil", systemImage: "person", id: "tab-profile", isActive: selection == .profile) {
                selection = .profile
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 9)
        .padding(.bottom, 4)
        .background {
            Color(hex: 0x0B0E13, opacity: 0.9)
                .background(.ultraThinMaterial)
                .ignoresSafeArea(edges: .bottom)
        }
        .overlay(alignment: .top) {
            Rectangle()
                .fill(Theme.hairline)
                .frame(height: 1)
        }
    }
}

private struct TabBarItem: View {
    let title: LocalizedStringKey
    let systemImage: String
    let id: String
    let isActive: Bool
    let action: () -> Void

    private var color: Color {
        isActive ? Color(hex: 0x5BC5FF) : Color(hex: 0x626B76)
    }

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: systemImage)
                    .font(.system(size: 19))
                    .frame(height: 24)
                Text(title)
                    .font(.system(size: 10, weight: .semibold))
                Capsule()
                    .fill(isActive ? Color(hex: 0x55C3FF) : .clear)
                    .frame(width: 22, height: 2)
                    .shadow(color: isActive ? Color(hex: 0x55C3FF) : .clear, radius: 4)
            }
            .foregroundStyle(color)
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityIdentifier(id)
        .accessibilityAddTraits(isActive ? .isSelected : [])
    }
}
