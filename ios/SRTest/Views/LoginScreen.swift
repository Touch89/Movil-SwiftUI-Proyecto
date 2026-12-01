import SwiftUI

enum AuthRoute: Hashable {
    case register
    case forgotPassword
}

struct LoginScreen: View {
    private enum Field {
        case email
        case password
    }

    @Environment(SessionStore.self) private var session

    @State private var email = ""
    @State private var password = ""
    @State private var errorMessage: String?
    @State private var isLoading = false
    @FocusState private var focusedField: Field?

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                AuthHeader(title: "Inicia sesión", subtitle: "Entra para explorar el catálogo")

                VStack(spacing: 10) {
                    TextField("Correo electrónico", text: $email)
                        .textContentType(.username)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .submitLabel(.next)
                        .focused($focusedField, equals: .email)
                        .onSubmit { focusedField = .password }
                        .authFieldStyle()

                    SecureField("Contraseña", text: $password)
                        .textContentType(.password)
                        .submitLabel(.go)
                        .focused($focusedField, equals: .password)
                        .onSubmit(logIn)
                        .authFieldStyle()
                }

                if let errorMessage {
                    FormError(message: errorMessage)
                        .padding(.top, 12)
                }

                PrimaryButton(
                    title: "Entrar",
                    systemImage: "arrow.right",
                    isFullWidth: true,
                    isLoading: isLoading,
                    action: logIn
                )
                .padding(.top, 20)

                NavigationLink(value: AuthRoute.forgotPassword) {
                    TextLinkLabel(text: "¿Olvidaste tu contraseña?")
                }
                .padding(.top, 8)

                NavigationLink(value: AuthRoute.register) {
                    TextLinkLabel(text: "Crear cuenta")
                }

                Button {
                    session.enterGuest()
                } label: {
                    Text("Entrar como invitado")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Theme.textSecondary)
                        .frame(minHeight: 44)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 22)
            .padding(.top, 56)
            .padding(.bottom, 32)
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .background(AppBackground())
        .toolbar(.hidden, for: .navigationBar)
    }

    private func logIn() {
        guard !isLoading else { return }
        focusedField = nil

        // Acceso de demostración: no pasa por Firebase.
        if AuthService.isGuestCredentials(email, password) {
            session.enterGuest()
            return
        }

        let trimmed = email.trimmingCharacters(in: .whitespacesAndNewlines)
        if let error = FormValidator.emailError(trimmed) {
            errorMessage = error
            return
        }
        if password.isEmpty {
            errorMessage = "Escribe tu contraseña."
            return
        }

        errorMessage = nil
        isLoading = true
        Task {
            defer { isLoading = false }
            do {
                try await AuthService.signIn(email: trimmed, password: password)
                // SessionStore reacciona al cambio de sesión y RootView navega solo.
            } catch {
                errorMessage = AuthErrorMapper.message(for: error)
            }
        }
    }
}
