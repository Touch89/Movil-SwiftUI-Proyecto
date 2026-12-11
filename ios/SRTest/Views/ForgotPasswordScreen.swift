import SwiftUI

struct ForgotPasswordScreen: View {
    @State private var email = ""
    @State private var errorMessage: String?
    @State private var didSend = false
    @State private var isLoading = false
    @FocusState private var isFocused: Bool

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                AuthHeader(
                    title: "Recuperar acceso",
                    subtitle: "Ingresa tu correo para recibir un enlace."
                )

                TextField("Correo electrónico", text: $email)
                    .textContentType(.emailAddress)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.send)
                    .focused($isFocused)
                    .onSubmit(send)
                    .authFieldStyle()

                if let errorMessage {
                    FormError(message: errorMessage)
                        .padding(.top, 12)
                }

                if didSend {
                    // Mensaje neutral: no revela si el correo pertenece a una cuenta.
                    Text("Si el correo corresponde a una cuenta, revisa tu bandeja.")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color(hex: 0x7BE0A8))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.top, 12)
                }

                PrimaryButton(
                    title: "Enviar enlace",
                    systemImage: "paperplane",
                    isFullWidth: true,
                    isLoading: isLoading,
                    action: send
                )
                .padding(.top, 20)
            }
            .padding(.horizontal, 22)
            .padding(.top, 12)
            .padding(.bottom, 32)
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .background(AppBackground())
        .navigationTitle("Recuperar")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func send() {
        guard !isLoading else { return }
        isFocused = false
        let trimmed = email.trimmingCharacters(in: .whitespacesAndNewlines)

        didSend = false
        if let error = FormValidator.emailError(trimmed) {
            errorMessage = error
            return
        }
        errorMessage = nil
        isLoading = true
        Task {
            defer { isLoading = false }
            do {
                try await AuthService.sendPasswordReset(email: trimmed)
                didSend = true
            } catch {
                if AuthErrorMapper.isNetworkError(error) {
                    errorMessage = AuthErrorMapper.message(for: error)
                } else {
                    // Cualquier otro fallo (p. ej. cuenta inexistente) se informa igual que el éxito.
                    didSend = true
                }
            }
        }
    }
}
