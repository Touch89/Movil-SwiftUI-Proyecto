import GoogleMobileAds
import SwiftUI

/// Espacio publicitario: etiqueta "Publicidad" + banner. Reserva su altura para no mover el contenido
/// y se colapsa si el anuncio no carga. Úsalo dentro del contenido, lejos de botones y campos.
struct AdSlot: View {
    /// Identifica la pantalla (para pruebas de interfaz).
    let placement: String

    @State private var status: AdStatus = .loading

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 17)

        VStack(spacing: 6) {
            Text("Publicidad")
                .font(.system(size: 10, weight: .bold))
                .tracking(0.8)
                .textCase(.uppercase)
                .foregroundStyle(Theme.textSecondary)

            AdBanner(status: $status)
                .frame(width: AdSizeBanner.size.width, height: AdSizeBanner.size.height)
        }
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity)
        .background(Color(hex: 0x12171E, opacity: 0.7), in: shape)
        .overlay {
            shape.strokeBorder(Theme.hairline, lineWidth: 1)
        }
        // Fallo: sin hueco visible, pero el elemento sigue existiendo para depurar y probar.
        .opacity(status == .failed ? 0 : 1)
        .frame(height: status == .failed ? 0 : nil)
        .clipped()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Publicidad")
        .accessibilityIdentifier("ad-\(placement)")
        .accessibilityValue(status.rawValue)
    }
}
