import SwiftUI

struct RegisterScreen: View {
    private enum Field {
        case name, email, password, confirmation
    }

    @Environment(SessionStore.self) private var session

    @State private var name = ""
    @State private var email = ""
    @State private var password = ""
    @State private var confirmation = ""
    @State private var errors: [Field: String] = [:]
    @State private var formError: String?
    @State private var isLoading = false
    @FocusState private var focusedField: Field?

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                AuthHeader(title: "Crea tu cuenta", subtitle: "Empieza hoy")

                VStack(spacing: 14) {
                    fieldGroup(error: errors[.name]) {
                        TextField("Nombre completo", text: $name)
                            .textContentType(.name)
                            .textInputAutocapitalization(.words)
                            .submitLabel(.next)
                            .focused($focusedField, equals: .name)
                            .onSubmit { focusedField = .email }
                            .authFieldStyle()
                    }
                    fieldGroup(error: errors[.email]) {
                        TextField("Correo electrónico", text: $email)
                            .textContentType(.emailAddress)
                            .keyboardType(.emailAddress)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .submitLabel(.next)
                            .focused($focusedField, equals: .email)
                            .onSubmit { focusedField = .password }
                            .authFieldStyle()
                    }
                    fieldGroup(error: errors[.password]) {
                        SecureField("Contraseña", text: $password)
                            .textContentType(.newPassword)
                            .submitLabel(.next)
                            .focused($focusedField, equals: .password)
                            .onSubmit { focusedField = .confirmation }
                            .authFieldStyle()
                    }
                    fieldGroup(error: errors[.confirmation]) {
                        SecureField("Confirmar contraseña", text: $confirmation)
                            .textContentType(.newPassword)
                            .submitLabel(.go)
                            .focused($focusedField, equals: .confirmation)
                            .onSubmit(submit)
                            .authFieldStyle()
                    }
                }

                if let formError {
                    FormError(message: formError)
                        .padding(.top, 12)
                }

                PrimaryButton(
                    title: "Crear cuenta",
                    systemImage: "person.badge.plus",
                    isFullWidth: true,
                    isLoading: isLoading,
                    action: submit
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
        .navigationTitle("Registro")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func fieldGroup<Content: View>(error: String?, @ViewBuilder content: () -> Content) -> some View {
        VStack(spacing: 6) {
            content()
            if let error { FormError(message: error) }
        }
    }

    private func submit() {
        guard !isLoading else { return }
        focusedField = nil

        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)

        var found: [Field: String] = [:]
        if let e = FormValidator.nameError(trimmedName) { found[.name] = e }
        if let e = FormValidator.emailError(trimmedEmail) { found[.email] = e }
        if let e = FormValidator.passwordError(password) { found[.password] = e }
        if let e = FormValidator.confirmationError(password, confirmation) { found[.confirmation] = e }
        errors = found
        formError = nil
        guard found.isEmpty else { return }

        isLoading = true
        Task {
            defer { isLoading = false }
            do {
                try await session.register(name: trimmedName, email: trimmedEmail, password: password)
            } catch {
                formError = AuthErrorMapper.message(for: error)
            }
        }
    }
}
