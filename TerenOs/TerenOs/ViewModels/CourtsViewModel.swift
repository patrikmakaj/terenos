import SwiftUI

@MainActor
final class CourtsViewModel: ObservableObject {
    @Published var courts: [Court] = []
    @Published var loading = false
    @Published var error: String?

    func load() async {
        loading = true; defer { loading = false }
        do {
            // ako su /api/courts public, stavi authorized: false
            self.courts = try await APIClient.shared.get("courts", authorized: true)
        } catch { self.error = "\(error)" }
    }
}
