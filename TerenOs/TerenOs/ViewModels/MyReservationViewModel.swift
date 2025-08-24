// MyReservationsViewModel.swift
import Foundation

@MainActor
final class MyReservationsViewModel: ObservableObject {
    @Published var items: [MyReservation] = []
    @Published var loading = false
    @Published var error: String?

    func load() async {
        loading = true
        error = nil
        defer { loading = false }
        do {
            items = try await APIClient.shared.myReservations()
        } catch let APIError.badStatus(code) {
            error = "HTTP \(code)"
            items = []
        } catch {
            self.error = "Failed to load."
            items = []
        }
    }
}
