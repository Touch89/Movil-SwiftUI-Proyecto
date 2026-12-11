import FirebaseAuth
import FirebaseFirestore
import Foundation

/// Operaciones contra Firebase Authentication y el perfil en Firestore (`users/{uid}`).
/// Las contraseñas solo viajan a Authentication: no se guardan ni se registran.
enum AuthService {
    private static let guestUsername = "admin"
    private static let guestPassword = "123"

    /// Acceso de demostración sin Firebase: no es seguridad real.
    static func isGuestCredentials(_ username: String, _ password: String) -> Bool {
        username.trimmingCharacters(in: .whitespacesAndNewlines) == guestUsername
            && password == guestPassword
    }

    static func register(name: String, email: String, password: String) async throws {
        let result = try await Auth.auth().createUser(withEmail: email, password: password)
        try await createProfile(uid: result.user.uid, name: name, email: email)
    }

    static func signIn(email: String, password: String) async throws {
        try await Auth.auth().signIn(withEmail: email, password: password)
    }

    static func sendPasswordReset(email: String) async throws {
        try await Auth.auth().sendPasswordReset(withEmail: email)
    }

    static func signOut() throws {
        try Auth.auth().signOut()
    }

    static func createProfile(uid: String, name: String, email: String) async throws {
        try await Firestore.firestore().collection("users").document(uid).setData([
            "uid": uid,
            "name": name,
            "email": email,
            "createdAt": FieldValue.serverTimestamp()
        ])
    }

    static func updateName(uid: String, name: String) async throws {
        try await Firestore.firestore().collection("users").document(uid).updateData(["name": name])
    }

    /// Reautentica con la contraseña actual antes de cambiarla (Firebase lo exige para operaciones sensibles).
    static func changePassword(email: String, current: String, new: String) async throws {
        guard let user = Auth.auth().currentUser else { throw URLError(.userAuthenticationRequired) }
        let credential = EmailAuthProvider.credential(withEmail: email, password: current)
        try await user.reauthenticate(with: credential)
        try await user.updatePassword(to: new)
    }

    static func fetchProfile(uid: String) async throws -> UserProfile? {
        let snapshot = try await Firestore.firestore().collection("users").document(uid).getDocument()
        guard let data = snapshot.data(), let name = data["name"] as? String else { return nil }
        return UserProfile(
            uid: uid,
            name: name,
            email: data["email"] as? String ?? "",
            createdAt: (data["createdAt"] as? Timestamp)?.dateValue()
        )
    }
}
