import SwiftUI

final class AuthStore: ObservableObject {
    static let shared = AuthStore()
    
    @AppStorage("accessToken") var token: String = ""
    @AppStorage("userRole")    var role: String = ""

    var isAuthenticated: Bool { !token.isEmpty }

    func set(token: String, role: String) {
        self.token = token
        self.role  = role
    }

    func clear() {
        token = ""
        role  = ""
    }
}
