enum AuthService {
    static func login(email: String, password: String) async throws {
        let res: AuthResponse = try await APIClient.shared.post(
            "auth/login",
            body: LoginRequest(email: email, password: password)
        )
        AuthStore.shared.set(token: res.token, role: res.role)
    }
}
