import SwiftUI

@MainActor
final class CreateCourtViewModel: ObservableObject {
    @Published var name = ""
    @Published var location = ""
    @Published var description = ""
    @Published var workDate = Date()
    @Published var openFrom = Calendar.current.date(bySettingHour: 9,  minute: 0, second: 0, of: Date())!
    @Published var openTo   = Calendar.current.date(bySettingHour: 20, minute: 0, second: 0, of: Date())!
    @Published var slotMinutes = 60
    @Published var loading = false
    @Published var error: String?

    private func hhmm(_ d: Date) -> String {
        let f = DateFormatter()
        f.locale = .init(identifier: "en_US_POSIX")
        f.dateFormat = "HH:mm"
        return f.string(from: d)
    }
    private func ymd(_ d: Date) -> String {
        let f = DateFormatter()
        f.locale = .init(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: d)
    }

    func submit() async -> Court? {
        error = nil; loading = true
        defer { loading = false }

        do {
            let req = CreateCourtRequest(
                name: name,
                location: location,
                description: description,
                active: true,
                openFrom: hhmm(openFrom),
                openTo: hhmm(openTo),
                slotMinutes: slotMinutes,
                startDate: ymd(workDate),
                days: 14
            )

            // BACKEND u ovom koraku i kreira court i generira slotove
            let created: Court = try await APIClient.shared.post("courts", body: req, authorized: true)
            return created
        } catch let APIError.badStatus(code) {
            error = "Neuspješno (HTTP \(code))."
        } catch {
            self.error = "Greška pri spremanju."
        }
        return nil
    }
}
