import SwiftUI

struct RootView: View {
    @Environment(SessionStore.self) private var session
    @Environment(FavoritesStore.self) private var favorites

    @State private var splashFinished = false

    var body: some View {
        ZStack {
            if !splashFinished || session.state == .checking {
                SplashScreen { splashFinished = true }
                    .transition(.opacity)
            } else {
                switch session.state {
                case .checking:
                    EmptyView()
                case .signedOut:
                    AuthFlow()
                        .transition(.opacity)
                case .needsProfile(let uid, let email):
                    CompleteProfileScreen(uid: uid, email: email)
                        .transition(.opacity)
                case .guest, .signedIn:
                    MainTabView()
                        .transition(.opacity)
                }
            }
        }
        .animation(.easeInOut(duration: 0.35), value: splashFinished)
        .animation(.easeInOut(duration: 0.35), value: session.state)
        .task { session.start() }
        .onChange(of: session.uid, initial: true) {
            favorites.bind(to: session.uid)
        }
    }
}

private struct AuthFlow: View {
    var body: some View {
        NavigationStack {
            LoginScreen()
                .navigationDestination(for: AuthRoute.self) { route in
                    switch route {
                    case .register: RegisterScreen()
                    case .forgotPassword: ForgotPasswordScreen()
                    }
                }
        }
    }
}

#Preview {
    RootView()
        .environment(CatalogStore())
        .environment(SessionStore())
        .environment(FavoritesStore())
        .preferredColorScheme(.dark)
}
