import Foundation

@MainActor
final class TimeslotsViewModel: ObservableObject {
    @Published var slots: [Timeslot] = []
    @Published var loading = false
    @Published var error: String?

    func load(courtId: Int, dateISO: String) async {
        loading = true; defer { loading = false }
        error = nil
        do {
            // dohvaćamo samo slobodne slotove
            slots = try await APIClient.shared.getTimeslots(courtId: courtId, date: dateISO, onlyFree: true)
        } catch let APIError.badStatus(code) {
            error = "Load failed (HTTP \(code))."
        } catch {
            self.error = "Failed to load timeslots."
        }
    }

    func reserve(timeslotId: Int) async -> Bool {
        error = nil
        do {
            let _ = try await APIClient.shared.createReservation(.init(timeslotId: timeslotId))
            return true
        } catch let APIError.badStatus(code) {
            error = "Reservation failed (HTTP \(code))."
            return false
        } catch {
            self.error = "Reservation failed."
            return false
        }
    }
}
