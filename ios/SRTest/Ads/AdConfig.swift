import Foundation

/// Identificadores de anuncios en un solo lugar.
/// Son los IDs de PRUEBA públicos de Google: no generan ingresos ni requieren cuenta de AdMob.
/// El App ID (`GADApplicationIdentifier`) está en `ios/SRTest-Info.plist`.
enum AdConfig {
    static let bannerUnitID = "ca-app-pub-3940256099942544/2934735716"

    /// Los previews de Xcode no deben pedir anuncios.
    static var isRunningForPreviews: Bool {
        ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"
    }
}
