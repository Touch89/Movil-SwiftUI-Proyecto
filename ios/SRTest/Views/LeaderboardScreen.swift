import SwiftUI

/// Ranking de una categoría: las mejores runs verificadas de speedrun.com.
struct LeaderboardScreen: View {
    let target: LeaderboardTarget

    @Environment(CatalogStore.self) private var store
    @State private var state: RequestState<[LeaderboardEntry]> = .loading
    @State private var retryCount = 0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                header
                content
                    .padding(.horizontal, 14)

                if let url = target.category.webURL {
                    Link(destination: url) {
                        Label("Ver ranking completo en speedrun.com", systemImage: "arrow.up.right.square")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Theme.blue)
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .padding(.top, 14)
                }
            }
            .padding(.bottom, 40)
        }
        .scrollIndicators(.hidden)
        .background(AppBackground())
        .navigationTitle("Ranking")
        .navigationBarTitleDisplayMode(.inline)
        .task(id: retryCount) {
            await load(ignoreCache: retryCount > 0)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(target.category.name)
                .font(.system(size: 30, weight: .bold))
                .tracking(-1.2)
                .foregroundStyle(Theme.textPrimary)
            Text(target.game.title)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 22)
        .padding(.top, 18)
        .padding(.bottom, 16)
    }

    @ViewBuilder
    private var content: some View {
        switch state {
        case .loading:
            LeaderboardLoadingList()
        case .failure(let message):
            StateCard.error(message: message) { retryCount += 1 }
        case .success(let entries) where entries.isEmpty:
            StateCard(
                systemImage: "stopwatch",
                title: "Sin runs verificadas",
                message: "Esta categoría todavía no tiene tiempos publicados.",
                topPadding: 20
            )
        case .success(let entries):
            VStack(spacing: 8) {
                ForEach(entries) { entry in
                    LeaderboardRow(entry: entry)
                }
            }
        }
    }

    private func load(ignoreCache: Bool) async {
        state = .loading
        do {
            state = .success(try await store.leaderboard(for: target, ignoreCache: ignoreCache))
        } catch {
            guard !Task.isCancelled else { return }
            state = .failure(message: SpeedrunAPI.message(for: error))
        }
    }
}

private struct LeaderboardRow: View {
    let entry: LeaderboardEntry

    private var placeColor: Color {
        switch entry.place {
        case 1: return Theme.gold
        case 2: return Color(hex: 0xC3CBD4)
        case 3: return Color(hex: 0xC98A5A)
        default: return Theme.textSecondary
        }
    }

    var body: some View {
        HStack(spacing: 0) {
            Text("#\(entry.place)")
                .font(.system(size: 15, weight: .bold))
                .monospacedDigit()
                .foregroundStyle(placeColor)
                .frame(width: 46, alignment: .leading)

            VStack(alignment: .leading, spacing: 4) {
                Text(entry.playerName)
                    .font(.system(size: 14, weight: .semibold))
                    .lineLimit(1)
                    .foregroundStyle(Theme.textPrimary)
                if let date = entry.date {
                    Text(date)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(Color(hex: 0x737D89))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Text(entry.timeText)
                .font(.system(size: 14, weight: .bold))
                .monospacedDigit()
                .foregroundStyle(Theme.blue)
        }
        .padding(.vertical, 13)
        .padding(.horizontal, 14)
        .frame(maxWidth: .infinity, minHeight: 62)
        .background(Color(hex: 0x12171E, opacity: 0.7), in: RoundedRectangle(cornerRadius: 15))
        .overlay {
            RoundedRectangle(cornerRadius: 15).strokeBorder(Theme.hairline, lineWidth: 1)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Puesto \(entry.place), \(entry.playerName), \(entry.timeText)")
    }
}

private struct LeaderboardLoadingList: View {
    var body: some View {
        VStack(spacing: 8) {
            ForEach(0..<5, id: \.self) { _ in
                HStack(spacing: 15) {
                    SkeletonBlock().frame(width: 28, height: 12)
                    SkeletonBlock().frame(width: 120, height: 13)
                    Spacer(minLength: 0)
                    SkeletonBlock().frame(width: 56, height: 13)
                }
                .padding(.horizontal, 14)
                .frame(maxWidth: .infinity, minHeight: 62)
                .background(Color(hex: 0x12171E, opacity: 0.7), in: RoundedRectangle(cornerRadius: 15))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Cargando ranking")
    }
}
