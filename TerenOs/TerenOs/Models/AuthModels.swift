import Foundation

struct LoginRequest: Codable {
    let email: String
    let password: String
}

struct AuthResponse: Codable {
    let token: String
    let expiresAt: Date
    let role: String
    let userId: Int
    let fullName: String?
    let username: String
    let email: String
}

struct RegisterRequest: Encodable {
    let fullName: String?
    let username: String
    let email: String
    let password: String
}

