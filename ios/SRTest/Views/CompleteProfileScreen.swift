import SwiftUI

/// Estado parcial: la cuenta existe en Authentication pero falta su documento en Firestore.
struct CompleteProfileScreen: View {
    let uid: String
    let email: String

    @Environment(SessionStore.self) private var session

    @State private var name = ""
    @State private var errorMessage: String?
    @State private var isLoading = false

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                AuthHeader(
                    title: "Completa tu perfil",
                    subtitle: "Tu cuenta se creó, pero falta guardar tu perfil. Inténtalo de nuevo."
                )

                TextField("Nombre completo", text: $name)
                    .textContentType(.name)
                    .textInputAutocapitalization(.words)
                    .authFieldStyle()

                if let errorMessage {
                    FormError(message: errorMessage)
                        .padding(.top, 12)
                }

                PrimaryButton(
                    title: "Guardar perfil",
                    systemImage: "checkmark",
                    isFullWidth: true,
                    isLoading: isLoading,
                    action: save
                )
                .padding(.top, 20)

                Button {
                    session.signOut()
                } label: {
                    Text("Cerrar sesión")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Theme.textSecondary)
                        .frame(minHeight: 44)
                }
                .buttonStyle(.plain)
                .padding(.top, 8)
            }
            .padding(.horizontal, 22)
            .padding(.top, 56)
            .padding(.bottom, 32)
        }
        .scrollIndicators(.hidden)
        .background(AppBackground())
    }

    private func save() {
        guard !isLoading else { return }
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if let error = FormValidator.nameError(trimmed) {
            errorMessage = error
            return
        }
        errorMessage = nil
        isLoading = true
        Task {
            defer { isLoading = false }
            do {
                try await AuthService.createProfile(uid: uid, name: trimmed, email: email)
                await session.refreshProfile()
            } catch {
                errorMessage = "No se pudo guardar el perfil. Revisa tu conexión e inténtalo de nuevo."
            }
        }
    }
}
