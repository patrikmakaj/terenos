import SwiftUI

@MainActor
final class LoginViewModel: ObservableObject {
    @Published var email = ""
    @Published var password = ""
    @Published var loading = false
    @Published var error: String?

    func submit() async {
        loading = true; defer { loading = false }
        do { try await AuthService.login(email: email, password: password) }
        catch { self.error = "\(error)" }
    }
}
