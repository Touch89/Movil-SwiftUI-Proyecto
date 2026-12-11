import SwiftUI

struct ProfileScreen: View {
    @Binding var tab: MainTab

    private enum Field {
        case name, current, new, confirmation
    }

    @Environment(SessionStore.self) private var session
    @Environment(FavoritesStore.self) private var favorites

    @State private var name = ""
    @State private var nameMessage: Feedback?
    @State private var isSavingName = false

    @State private var currentPassword = ""
    @State private var newPassword = ""
    @State private var confirmation = ""
    @State private var passwordMessage: Feedback?
    @State private var isSavingPassword = false

    @FocusState private var focusedField: Field?

    private struct Feedback {
        let text: String
        let isError: Bool
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                header
                if session.isGuest {
                    guestCard
                } else {
                    nameCard
                    passwordCard
                }
                signOutButton
            }
            .padding(.horizontal, 14)
            .padding(.top, 26)
            .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .background(AppBackground())
        .safeAreaInset(edge: .bottom, spacing: 0) {
            AppTabBar(selection: $tab)
        }
        .navigationTitle("Perfil")
        .toolbar(.hidden, for: .navigationBar)
        .onAppear { name = session.displayName }
    }

    // MARK: - Secciones

    private var header: some View {
        VStack(spacing: 10) {
            Text(String(session.displayName.first ?? "?").uppercased())
                .font(.system(size: 32, weight: .bold))
                .foregroundStyle(Theme.blue)
                .frame(width: 82, height: 82)
                .background(Color(hex: 0x46B0EB, opacity: 0.12), in: Circle())
                .overlay { Circle().strokeBorder(Color(hex: 0x52B0E8, opacity: 0.3), lineWidth: 1) }
                .accessibilityHidden(true)

            Text(session.displayName)
                .font(.system(size: 26, weight: .bold))
                .tracking(-0.9)
                .foregroundStyle(Theme.textPrimary)

            if let email = session.email {
                Text(email)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)
            }

            if let since = session.memberSince {
                Text("Miembro desde \(since.formatted(date: .abbreviated, time: .omitted))")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Color(hex: 0x737D89))
            }

            if !session.isGuest {
                Text("\(favorites.favorites.value?.count ?? 0) juegos favoritos")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Theme.gold)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.bottom, 8)
    }

    private var guestCard: some View {
        card(title: "Estás como invitado") {
            Text("Crea una cuenta para guardar tu perfil y tus juegos favoritos.")
                .font(.system(size: 13))
                .foregroundStyle(Theme.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)

            PrimaryButton(title: "Crear cuenta o iniciar sesión", systemImage: "person.badge.plus", isFullWidth: true) {
                session.signOut()
            }
        }
    }

    private var nameCard: some View {
        card(title: "Nombre") {
            TextField("Nombre completo", text: $name)
                .textContentType(.name)
                .textInputAutocapitalization(.words)
                .submitLabel(.done)
                .focused($focusedField, equals: .name)
                .onSubmit(saveName)
                .authFieldStyle()

            feedback(nameMessage)

            PrimaryButton(
                title: "Guardar nombre",
                systemImage: "checkmark",
                isFullWidth: true,
                isLoading: isSavingName,
                action: saveName
            )
        }
    }

    private var passwordCard: some View {
        card(title: "Cambiar contraseña") {
            SecureField("Contraseña actual", text: $currentPassword)
                .textContentType(.password)
                .focused($focusedField, equals: .current)
                .submitLabel(.next)
                .onSubmit { focusedField = .new }
                .authFieldStyle()
            SecureField("Nueva contraseña", text: $newPassword)
                .textContentType(.newPassword)
                .focused($focusedField, equals: .new)
                .submitLabel(.next)
                .onSubmit { focusedField = .confirmation }
                .authFieldStyle()
            SecureField("Confirmar nueva contraseña", text: $confirmation)
                .textContentType(.newPassword)
                .focused($focusedField, equals: .confirmation)
                .submitLabel(.go)
                .onSubmit(savePassword)
                .authFieldStyle()

            feedback(passwordMessage)

            PrimaryButton(
                title: "Actualizar contraseña",
                systemImage: "lock.rotation",
                isFullWidth: true,
                isLoading: isSavingPassword,
                action: savePassword
            )
        }
    }

    private var signOutButton: some View {
        Button {
            session.signOut()
        } label: {
            Text(session.isGuest ? "Salir del modo invitado" : "Cerrar sesión")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Color(hex: 0xFF8A7A))
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Componentes

    private func card<Content: View>(title: LocalizedStringKey, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(Theme.textPrimary)
            content()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(hex: 0x12171E, opacity: 0.7), in: RoundedRectangle(cornerRadius: 17))
        .overlay { RoundedRectangle(cornerRadius: 17).strokeBorder(Theme.hairline, lineWidth: 1) }
    }

    @ViewBuilder
    private func feedback(_ message: Feedback?) -> some View {
        if let message {
            if message.isError {
                FormError(message: message.text)
            } else {
                Text(message.text)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color(hex: 0x7BE0A8))
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    // MARK: - Acciones

    private func saveName() {
        guard !isSavingName else { return }
        focusedField = nil
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if let error = FormValidator.nameError(trimmed) {
            nameMessage = Feedback(text: error, isError: true)
            return
        }
        if trimmed == session.displayName {
            nameMessage = Feedback(text: "Ese ya es tu nombre.", isError: false)
            return
        }
        nameMessage = nil
        isSavingName = true
        Task {
            defer { isSavingName = false }
            do {
                try await session.updateName(trimmed)
                name = trimmed
                nameMessage = Feedback(text: "Nombre actualizado.", isError: false)
            } catch {
                nameMessage = Feedback(text: "No se pudo guardar. Revisa tu conexión e inténtalo de nuevo.", isError: true)
            }
        }
    }

    private func savePassword() {
        guard !isSavingPassword, let email = session.email else { return }
        focusedField = nil

        if currentPassword.isEmpty {
            passwordMessage = Feedback(text: "Escribe tu contraseña actual.", isError: true)
            return
        }
        if let error = FormValidator.passwordError(newPassword)
            ?? FormValidator.confirmationError(newPassword, confirmation) {
            passwordMessage = Feedback(text: error, isError: true)
            return
        }
        passwordMessage = nil
        isSavingPassword = true
        Task {
            defer { isSavingPassword = false }
            do {
                try await AuthService.changePassword(email: email, current: currentPassword, new: newPassword)
                currentPassword = ""
                newPassword = ""
                confirmation = ""
                passwordMessage = Feedback(text: "Contraseña actualizada.", isError: false)
            } catch {
                let text = AuthErrorMapper.isWrongCredential(error)
                    ? "La contraseña actual no es correcta."
                    : AuthErrorMapper.message(for: error)
                passwordMessage = Feedback(text: text, isError: true)
            }
        }
    }
}
