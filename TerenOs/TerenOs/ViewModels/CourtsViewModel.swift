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
            let body = CreateCourtRequest(name: name, location: location, description: description, active: active)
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
