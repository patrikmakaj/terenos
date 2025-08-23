import Foundation

@MainActor
final class CourtDetailViewModel: ObservableObject {
    let courtId: Int
    @Published var date = Date()
    @Published var timeslots: [Timeslot] = []
    @Published var loading = false
    @Published var error: String?

    init(courtId: Int) { self.courtId = courtId }

    private func ymd(_ d: Date) -> String {
        let f = DateFormatter()
        f.locale = .init(identifier: "en_US_POSIX")
        f.timeZone = .init(secondsFromGMT: 0)
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: d)
    }

    func load() async {
        error = nil; loading = true; defer { loading = false }
        do {
            timeslots = try await APIClient.shared.getTimeslots(
                courtId: courtId,
                date: ymd(date),
                onlyFree: true
            )
        } catch let APIError.badStatus(code) {
            error = "Failed to load timeslots (HTTP \(code))."
        } catch {
            self.error = "Failed to load timeslots."
        }
    }

    func reserve(timeslotId: Int) async -> Bool {
        error = nil; loading = true; defer { loading = false }
        do {
            _ = try await APIClient.shared.createReservation(.init(timeslotId: timeslotId))
            // nakon uspjeha osvježi listu da nestane zauzeti slot
            await load()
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
