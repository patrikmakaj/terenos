import Foundation
@MainActor
final class AdminDayViewModel: ObservableObject {
    @Published var slots: [AdminSlot] = []
    @Published var date: Date = .now
    @Published var loading = false
    @Published var error: String?
    let courtId: Int

    init(courtId: Int) { self.courtId = courtId }

    func load() async {
        loading = true; error = nil
        defer { loading = false }

        let df = DateFormatter()
        df.calendar = .init(identifier: .gregorian)
        df.locale   = .init(identifier: "en_US_POSIX")
        df.timeZone = .gmt
        df.dateFormat = "MM-dd-yyyy"     // ⟵ kao u tvom cURL-u

        let ymd = df.string(from: date)

        do {
            slots = try await APIClient.shared.adminDay(courtId: courtId, dateISO: ymd)
        } catch let APIError.badStatus(code) {
            error = "HTTP \(code)"
        } catch {
            self.error = "Failed to load."
        }
    }
}
