import Foundation

enum FormValidator {
    static func nameError(_ name: String) -> String? {
        name.trimmingCharacters(in: .whitespacesAndNewlines).count >= 2
            ? nil : "Escribe tu nombre completo."
    }

    static func emailError(_ email: String) -> String? {
        let value = email.trimmingCharacters(in: .whitespacesAndNewlines)
        let pattern = #"^[A-Z0-9a-z._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}$"#
        return value.range(of: pattern, options: .regularExpression) != nil
            ? nil : "El correo no tiene un formato válido."
    }

    static func passwordError(_ password: String) -> String? {
        password.count >= 6 ? nil : "La contraseña debe tener al menos 6 caracteres."
    }

    static func confirmationError(_ password: String, _ confirmation: String) -> String? {
        password == confirmation ? nil : "Las contraseñas no coinciden."
    }
}
