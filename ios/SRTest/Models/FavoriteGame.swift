import Foundation

struct FavoriteGame: Identifiable, Hashable {
    let gameID: String
    let title: String
    let coverURL: String?
    let released: Int?
    let addedAt: Date?

    var id: String { gameID }
    var coverImageURL: URL? { coverURL.flatMap { URL(string: $0) } }
}
