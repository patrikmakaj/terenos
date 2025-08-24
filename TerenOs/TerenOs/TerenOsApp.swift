import SwiftUI

@main
struct TerenOsApp: App {
    @StateObject var auth = AuthStore.shared

    var body: some Scene {
        WindowGroup {
            if auth.isAuthenticated {
                CourtsView()
                    .environmentObject(auth)
            } else {
                LoginView()
                    .environmentObject(auth)
            }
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
