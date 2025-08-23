import SwiftUI

final class AuthStore: ObservableObject {
    static let shared = AuthStore()

    @AppStorage("accessToken") var token: String = ""
    @AppStorage("userRole")    var role: String = ""

    @Published var isAuthenticated: Bool = false

    var isAdmin: Bool { role == "Admin" }

    init() {
        isAuthenticated = !token.isEmpty
    }

    func set(token: String, role: String) {
        self.token = token
        self.role  = role
        isAuthenticated = !token.isEmpty
    }

    func clear() {
        token = ""
        role  = ""
        isAuthenticated = false
    }
}
