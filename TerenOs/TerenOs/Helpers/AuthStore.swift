import SwiftUI

final class AuthStore: ObservableObject {
    static let shared = AuthStore()

    @AppStorage("accessToken") var token: String?   // ← opcionalno
    @AppStorage("userRole")    var role:  String?

    var isAuthenticated: Bool { !(token ?? "").isEmpty }

    func set(token: String, role: String) {
        self.token = token
        self.role  = role
        objectWillChange.send()
    }

    func clear() {
        token = nil
        role  = nil
        objectWillChange.send()
    }
}
