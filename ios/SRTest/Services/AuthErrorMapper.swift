import FirebaseAuth
import Foundation

/// Traduce errores de Firebase a mensajes legibles. Nunca revela si una cuenta existe al iniciar sesión.
enum AuthErrorMapper {
    static func message(for error: Error) -> String {
        let nsError = error as NSError
        guard nsError.domain == AuthErrorDomain, let code = AuthErrorCode(rawValue: nsError.code) else {
            return "Ocurrió un error inesperado. Inténtalo de nuevo."
        }
        switch code {
        case .emailAlreadyInUse:
            return "Ya existe una cuenta con ese correo."
        case .invalidEmail:
            return "El correo no tiene un formato válido."
        case .weakPassword:
            return "La contraseña debe tener al menos 6 caracteres."
        case .wrongPassword, .invalidCredential, .userNotFound, .userDisabled:
            return "Correo o contraseña incorrectos."
        case .networkError:
            return "Sin conexión. Revisa tu red e inténtalo de nuevo."
        case .tooManyRequests:
            return "Demasiados intentos. Espera un momento e inténtalo de nuevo."
        default:
            return "No se pudo completar la operación. Inténtalo de nuevo."
        }
    }

    static func isWrongCredential(_ error: Error) -> Bool {
        let nsError = error as NSError
        guard nsError.domain == AuthErrorDomain else { return false }
        return nsError.code == AuthErrorCode.wrongPassword.rawValue
            || nsError.code == AuthErrorCode.invalidCredential.rawValue
    }

    static func isNetworkError(_ error: Error) -> Bool {
        let nsError = error as NSError
        return nsError.domain == AuthErrorDomain && nsError.code == AuthErrorCode.networkError.rawValue
    }
}
