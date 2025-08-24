import Foundation

@MainActor
final class CourtsViewModel: ObservableObject {
    @Published var courts: [Court] = []
    @Published var loading = false
    @Published var error: String?

    func load() async {
        loading = true; defer { loading = false }
        do {
            let items: [Court] = try await APIClient.shared.get("courts", authorized: true)
            courts = items
        } catch {
            self.error = "Neuspješan dohvat terena."
        }
    }

    func addCourt(name: String, location: String, description: String, active: Bool) async -> Bool {
        do {
            let df = DateFormatter()
            df.calendar = Calendar(identifier: .gregorian)
            df.locale = Locale(identifier: "en_US_POSIX")
            df.dateFormat = "yyyy-MM-dd"
            let start = df.string(from: Date())

            let body = CreateCourtRequest(
                name: name,
                location: location,
                description: description,
                active: active,
                openFrom: "08:00",
                openTo: "22:00",
                slotMinutes: 60,
                startDate: start,
                days: 14
            )

            let created: Court = try await APIClient.shared.post("courts", body: body, authorized: true)
            courts.append(created)
            return true
        } catch {
            self.error = "Neuspješno kreiranje terena."
            return false
        }
    }



    func deleteCourt(at offsets: IndexSet) async {
        for index in offsets {
            let c = courts[index]
            do {
                _ = try await APIClient.shared.delete("courts/\(c.id)", authorized: true) as EmptyResponse
                courts.remove(at: index)
            } catch {
                self.error = "Brisanje nije uspjelo."
            }
        }
    }
}

struct EmptyResponse: Decodable {}
