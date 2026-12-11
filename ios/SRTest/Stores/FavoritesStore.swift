import FirebaseFirestore
import Observation

@MainActor
@Observable
final class FavoritesStore {
    private(set) var favorites: RequestState<[FavoriteGame]> = .loading
    private(set) var actionError: String?

    @ObservationIgnored private var registration: ListenerRegistration?
    @ObservationIgnored private var uid: String?

    func isFavorite(_ gameID: String) -> Bool {
        favorites.value?.contains { $0.gameID == gameID } ?? false
    }

    /// Se llama cuando cambia la sesión: abre el listener para el usuario o lo cierra y vacía.
    func bind(to uid: String?) {
        guard uid != self.uid else { return }
        registration?.remove()
        registration = nil
        self.uid = uid
        actionError = nil

        guard let uid else {
            favorites = .success([])
            return
        }
        favorites = .loading
        registration = collection(uid)
            .order(by: "addedAt", descending: true)
            .addSnapshotListener { [weak self] snapshot, error in
                Task { @MainActor in
                    guard let self else { return }
                    if let snapshot {
                        self.favorites = .success(snapshot.documents.map(Self.favorite(from:)))
                    } else if error != nil {
                        self.favorites = .failure(message: "No se pudieron cargar tus favoritos.")
                    }
                }
            }
    }

    func toggle(_ game: Game) async {
        if isFavorite(game.id) {
            await remove(gameID: game.id)
        } else {
            await add(game)
        }
    }

    func remove(gameID: String) async {
        guard let uid else { return }
        actionError = nil
        do {
            try await collection(uid).document(gameID).delete()
        } catch {
            actionError = "No se pudo quitar el favorito."
        }
    }

    private func add(_ game: Game) async {
        guard let uid else { return }
        actionError = nil
        var data: [String: Any] = [
            "gameId": game.id,
            "title": game.title,
            "addedAt": FieldValue.serverTimestamp()
        ]
        if let cover = game.listCoverURL?.absoluteString { data["coverURL"] = cover }
        if let released = game.released { data["released"] = released }
        do {
            try await collection(uid).document(game.id).setData(data)
        } catch {
            actionError = "No se pudo guardar el favorito."
        }
    }

    private func collection(_ uid: String) -> CollectionReference {
        Firestore.firestore().collection("users").document(uid).collection("favorites")
    }

    private static func favorite(from document: QueryDocumentSnapshot) -> FavoriteGame {
        let data = document.data()
        return FavoriteGame(
            gameID: document.documentID,
            title: data["title"] as? String ?? document.documentID,
            coverURL: data["coverURL"] as? String,
            released: data["released"] as? Int,
            addedAt: (data["addedAt"] as? Timestamp)?.dateValue()
        )
    }
}
