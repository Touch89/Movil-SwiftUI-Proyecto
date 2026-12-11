import Foundation

/// Destino de navegación hacia el ranking de una categoría.
struct LeaderboardTarget: Hashable {
    let game: Game
    let category: GameCategory
}

struct LeaderboardEntry: Identifiable, Hashable {
    let place: Int
    let runID: String
    let playerName: String
    let seconds: Double
    let date: String?
    let weblink: URL?

    var id: String { runID }
    var timeText: String { Self.format(seconds) }

    /// `1:35:14`, `4:02.350`… (sin milisegundos cuando son cero).
    static func format(_ seconds: Double) -> String {
        let totalMs = Int((seconds * 1000).rounded())
        let ms = totalMs % 1000
        let total = totalMs / 1000
        let h = total / 3600
        let m = (total % 3600) / 60
        let s = total % 60
        let base = h > 0
            ? String(format: "%d:%02d:%02d", h, m, s)
            : String(format: "%d:%02d", m, s)
        return ms > 0 ? base + String(format: ".%03d", ms) : base
    }
}

/// Respuesta de `/leaderboards/{juego}/category/{categoría}?embed=players`.
struct LeaderboardPayload: Decodable {
    struct Place: Decodable {
        struct Run: Decodable {
            struct PlayerRef: Decodable {
                let id: String?
                let name: String?
            }
            struct Times: Decodable {
                let primaryT: Double
                enum CodingKeys: String, CodingKey { case primaryT = "primary_t" }
            }
            let id: String
            let weblink: String?
            let date: String?
            let players: [PlayerRef]
            let times: Times
        }
        let place: Int
        let run: Run
    }

    struct Player: Decodable {
        struct Names: Decodable { let international: String }
        let id: String?
        let name: String?
        let names: Names?

        var displayName: String { names?.international ?? name ?? "Jugador" }
    }

    struct EmbeddedPlayers: Decodable { let data: [Player] }

    let runs: [Place]
    let players: EmbeddedPlayers?

    var entries: [LeaderboardEntry] {
        let byID = Dictionary(
            (players?.data ?? []).compactMap { player in player.id.map { ($0, player.displayName) } },
            uniquingKeysWith: { first, _ in first }
        )
        return runs.map { place in
            let ref = place.run.players.first
            let name = ref?.id.flatMap { byID[$0] } ?? ref?.name ?? "Jugador"
            return LeaderboardEntry(
                place: place.place,
                runID: place.run.id,
                playerName: name,
                seconds: place.run.times.primaryT,
                date: place.run.date,
                weblink: place.run.weblink.flatMap { URL(string: $0) }
            )
        }
    }
}
