import Foundation

@MainActor
final class TimeslotsViewModel: ObservableObject {
    @Published var slots: [Timeslot] = []
    @Published var error: String?

    private let ymd: DateFormatter = {
        let f = DateFormatter()
        f.calendar = .init(identifier: .gregorian)
        f.locale = .init(identifier: "en_US_POSIX")
        f.timeZone = .gmt
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    func load(courtId: Int, date: Date) async {
        error = nil
        do {
            let d = ymd.string(from: date)
            slots = try await APIClient.shared.getTimeslots(courtId: courtId, date: d, onlyFree: true)
        } catch let APIError.badStatus(code) {
            self.error = "Failed loading timeslots (HTTP \(code))."
        } catch {
            self.error = "Failed loading timeslots."
        }
    }

    func reserve(timeslotId: Int) async -> Bool {
        do {
            _ = try await APIClient.shared.createReservation(.init(timeslotId: timeslotId))
            return true
        } catch { self.error = "Reservation failed."; return false }
    }
}
