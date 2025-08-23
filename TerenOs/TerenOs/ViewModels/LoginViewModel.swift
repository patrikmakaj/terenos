import Foundation

@MainActor
final class LoginViewModel: ObservableObject {
    @Published var email = ""
    @Published var password = ""
    @Published var loading = false
    @Published var error: String?

    func submit() async {
        error = nil
        guard !email.isEmpty, !password.isEmpty else {
            error = "Fill all fields."
            return
        }

        loading = true
        defer { loading = false }

        do {
            let body = LoginRequest(email: email, password: password)
            let resp: AuthResponse = try await APIClient.shared.post("auth/login", body: body, authorized: false)
            AuthStore.shared.set(token: resp.token, role: resp.role)
        } catch let api as APIError {
            switch api {
            case .badStatus(let code): error = "Login failed (HTTP \(code))."
            case .decoding:            error = "Response decode error."
            case .noToken:             error = "Missing token."
            }
        } catch {
            self.error = "Network error: \(error.localizedDescription)"
        }
    }
}
