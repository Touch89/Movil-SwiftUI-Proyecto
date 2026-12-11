import FirebaseAuth
import Observation

@MainActor
@Observable
final class SessionStore {
    enum State: Equatable {
        case checking
        case signedOut
        case guest
        /// Cuenta creada en Authentication pero sin documento de perfil: estado parcial recuperable.
        case needsProfile(uid: String, email: String)
        case signedIn(UserProfile)
    }

    private(set) var state: State = .checking

    @ObservationIgnored private var listener: AuthStateDidChangeListenerHandle?
    /// Mientras se registra, el listener se ignora para no mostrar el estado parcial a medio crear el perfil.
    @ObservationIgnored private var isRegistering = false

    var uid: String? {
        if case .signedIn(let profile) = state { return profile.uid }
        return nil
    }

    var displayName: String {
        switch state {
        case .signedIn(let profile): return profile.name
        case .guest: return "Invitado"
        default: return ""
        }
    }

    var email: String? {
        if case .signedIn(let profile) = state { return profile.email }
        return nil
    }

    var isGuest: Bool { state == .guest }

    func start() {
        guard listener == nil else { return }
        listener = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            Task { @MainActor in await self?.handle(user) }
        }
    }

    func enterGuest() { state = .guest }

    func signOut() {
        if state == .guest {
            state = .signedOut
            return
        }
        try? AuthService.signOut()
    }

    func updateName(_ name: String) async throws {
        guard case .signedIn(var profile) = state else { return }
        try await AuthService.updateName(uid: profile.uid, name: name)
        profile.name = name
        state = .signedIn(profile)
    }

    var memberSince: Date? {
        if case .signedIn(let profile) = state { return profile.createdAt }
        return nil
    }

    /// Relee el perfil del usuario actual (tras registrarse o completar el perfil).
    func refreshProfile() async {
        await handle(Auth.auth().currentUser)
    }

    func register(name: String, email: String, password: String) async throws {
        isRegistering = true
        do {
            try await AuthService.register(name: name, email: email, password: password)
        } catch {
            isRegistering = false
            // Si la cuenta se creó pero el perfil falló, queda en estado parcial recuperable.
            await refreshProfile()
            throw error
        }
        isRegistering = false
        await refreshProfile()
    }

    private func handle(_ user: User?) async {
        if isRegistering { return }
        guard let user else {
            if state != .guest { state = .signedOut }
            return
        }
        do {
            if let profile = try await AuthService.fetchProfile(uid: user.uid) {
                state = .signedIn(profile)
            } else {
                state = .needsProfile(uid: user.uid, email: user.email ?? "")
            }
        } catch {
            // Sin red o sin permisos: no se puede confirmar el perfil, se permite reintentar.
            state = .needsProfile(uid: user.uid, email: user.email ?? "")
        }
    }
}
