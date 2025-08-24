// MyReservationsViewModel.swift
import Foundation

@MainActor
final class MyReservationsViewModel: ObservableObject {
    @Published var items: [MyReservation] = []
    @Published var loading = false
    @Published var error: String?

    func load() async {
        guard !loading else { return }
        loading = true
        error = nil
        defer { loading = false }

        do {
            let data: [MyReservation] = try await APIClient.shared.myReservations()
            // sort po startu, najskorije prvo (ako želiš drukčije, promijeni sort)
            self.items = data.sorted { $0.timeslot.start < $1.timeslot.start }
        } catch let APIError.badStatus(code) {
            self.error = "HTTP \(code)"
        } catch {
            self.error = "Ne mogu učitati rezervacije."
        }
    }

    func cancel(_ id: Int) async {
        guard let idx = items.firstIndex(where: { $0.id == id }) else { return }
        let removed = items.remove(at: idx)

        do {
            struct CancelResp: Decodable { let ok: Bool? } // fleksibilno
            _ = try await APIClient.shared.delete("reservations/\(id)", authorized: true) as CancelResp
        } catch let APIError.badStatus(code) {
            // vrati stavku i pokaži grešku
            items.insert(removed, at: idx)
            error = "Ne mogu otkazati (HTTP \(code))."
        } catch {
            items.insert(removed, at: idx)
            self.error = "Otkazivanje nije uspjelo."
        }
    }
}
