import SwiftUI

extension View {
    func authFieldStyle() -> some View {
        let shape = RoundedRectangle(cornerRadius: 13)

        return self
            .font(.system(size: 15, weight: .medium))
            .foregroundStyle(Theme.textPrimary)
            .padding(.horizontal, 15)
            .frame(minHeight: 50)
            .background(Color(hex: 0x13181F, opacity: 0.85), in: shape)
            .overlay {
                shape.strokeBorder(Color(hex: 0x7E9BB6, opacity: 0.18), lineWidth: 1)
            }
    }
}

/// Mensaje de error bajo un campo o un formulario.
struct FormError: View {
    let message: String

    var body: some View {
        Text(message)
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(Color(hex: 0xFF8A7A))
            .frame(maxWidth: .infinity, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isStaticText)
    }
}

/// Cabecera común de las pantallas de acceso.
struct AuthHeader: View {
    let title: LocalizedStringKey
    let subtitle: LocalizedStringKey

    var body: some View {
        VStack(spacing: 0) {
            AppLogo(size: 72)
                .padding(.bottom, 20)
            Text(title)
                .font(.system(size: 28, weight: .bold))
                .tracking(-1)
                .foregroundStyle(Theme.textPrimary)
            Text(subtitle)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.top, 8)
                .padding(.bottom, 26)
        }
    }
}

struct TextLinkLabel: View {
    let text: LocalizedStringKey

    var body: some View {
        Text(text)
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(Theme.blue)
            .frame(minHeight: 44)
    }
}
