import SwiftUI

@main
struct TerenOsApp: App {
    @StateObject var auth = AuthStore.shared

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(auth)
        }
    }
}

private struct RootView: View {
    @EnvironmentObject var auth: AuthStore

    var body: some View {
        if auth.isAuthenticated {
            CourtsView()
        } else {
            LoginView()
        }
    }
}
