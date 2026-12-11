import FirebaseCore
import GoogleMobileAds
import SwiftUI

@main
struct SRTestApp: App {
    @State private var catalog = CatalogStore()
    @State private var session = SessionStore()
    @State private var favorites = FavoritesStore()

    init() {
        FirebaseApp.configure()
        MobileAds.shared.start(completionHandler: nil)
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(catalog)
                .environment(session)
                .environment(favorites)
                .preferredColorScheme(.dark)
        }
    }
}
