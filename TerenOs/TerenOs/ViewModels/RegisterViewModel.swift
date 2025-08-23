import Foundation
import SwiftUI

@MainActor
final class RegisterViewModel: ObservableObject {
    @Published var username = ""
    @Published var email = ""
    @Published var password = ""
    @Published var confirm = ""
    @Published var isLoading = false
    @Published var error: String?

    func register() async {
        error = nil
        guard !username.isEmpty, !email.isEmpty, !password.isEmpty else {
            error = "Fill all fields."
            return
        }
        guard password == confirm else {
            error = "Passwords do not match."
            return
        }

        isLoading = true
        defer { isLoading = false }

        do {
            let body = RegisterRequest(fullName: nil, username: username, email: email, password: password)
            let resp: AuthResponse = try await APIClient.shared.post("auth/register", body: body, authorized: false)
            AuthStore.shared.set(token: resp.token, role: resp.role)
        } catch let apiError as APIError {
            if case .badStatus(let code) = apiError {
                error = "Register failed (HTTP \(code))."
            } else {
                error = "Something went wrong, try again!"
            }
        } catch let genericError {
            error = "Something went wrong, try again! (\(genericError.localizedDescription))"
        }
    }
}
