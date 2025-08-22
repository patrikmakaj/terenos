import SwiftUI

@main
struct TerenOsApp: App {
    @ObservedObject var auth = AuthStore.shared

    var body: some Scene {
        WindowGroup {
            if auth.isAuthenticated {
                CourtsView()
            } else {
                LoginView()
            }
        }
    }
}
