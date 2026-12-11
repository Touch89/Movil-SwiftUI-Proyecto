import Foundation

/// No se llama `Category` porque ese nombre ya existe en el módulo ObjectiveC.
struct GameCategory: Identifiable, Hashable, Decodable {
    let id: String
    let name: String
    let type: String?
    let weblink: String?
    let miscellaneous: Bool?

    var isMiscellaneous: Bool { miscellaneous ?? false }
    /// Solo las categorías "per-game" tienen ranking directo; las "per-level" dependen de cada nivel.
    var hasLeaderboard: Bool { type == nil || type == "per-game" }
    var webURL: URL? { weblink.flatMap { URL(string: $0) } }
}
