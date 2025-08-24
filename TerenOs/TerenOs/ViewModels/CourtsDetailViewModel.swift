// CourtsDetailViewModel.swift
import Foundation

@MainActor
final class CourtDetailViewModel: ObservableObject {
    @Published var timeslots: [Timeslot] = []
    @Published var loading = false
    @Published var error: String?
    @Published var date: Date = .now

    let courtId: Int
    private let tokenProvider: () -> String?

    init(courtId: Int, tokenProvider: @escaping () -> String? = { AuthStore.shared.token }) {
        self.courtId = courtId
        self.tokenProvider = tokenProvider
    }

    func load() async {
        loading = true; error = nil
        defer { loading = false }

        // yyyy-MM-dd (UTC) – backend očekuje DateOnly
        let df = DateFormatter()
        df.calendar = Calendar(identifier: .iso8601)
        df.locale = Locale(identifier: "en_US_POSIX")
        df.timeZone = TimeZone(secondsFromGMT: 0)
        df.dateFormat = "yyyy-MM-dd"
        let dateOnly = df.string(from: date)

        var comps = URLComponents()
        comps.scheme = "http"
        comps.host = "localhost"
        comps.port = 5230
        comps.path = "/api/Courts/\(courtId)/timeslots"
        comps.queryItems = [
            .init(name: "date", value: dateOnly),
            .init(name: "onlyFree", value: "true")
        ]

        guard let url = comps.url else { self.error = "Bad URL"; return }

        var req = URLRequest(url: url)
        // Prihvati i JSON i text/plain (ako poslužitelj šalje takav Content-Type)
        req.setValue("application/json, text/plain;q=0.9", forHTTPHeaderField: "Accept")

        if let token = tokenProvider(), !token.isEmpty {
            req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        do {
            let (data, resp) = try await URLSession.shared.data(for: req)
            guard let http = resp as? HTTPURLResponse else {
                self.error = "No HTTP response"; return
            }
            guard (200..<300).contains(http.statusCode) else {
                let body = String(data: data, encoding: .utf8) ?? ""
                self.error = "HTTP \(http.statusCode) while loading timeslots\n\(body)"
                return
            }

            let dec = JSONDecoder()
            // Tolerantan decoder: "2025-08-24T07:00:00Z", "2025-08-24T07:00:00",
            // opcionalno s milisekundama.
            dec.dateDecodingStrategy = .custom { decoder in
                let container = try decoder.singleValueContainer()
                let s = try container.decode(String.self)

                // 1) pokušaj ISO8601 s time zone (i/ili fractional seconds)
                let iso = ISO8601DateFormatter()
                iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
                if let d = iso.date(from: s) { return d }
                iso.formatOptions = [.withInternetDateTime]
                if let d = iso.date(from: s) { return d }

                // 2) pokušaj bez time zone -> tretiraj kao UTC
                let f = DateFormatter()
                f.calendar = Calendar(identifier: .iso8601)
                f.locale = Locale(identifier: "en_US_POSIX")
                f.timeZone = TimeZone(secondsFromGMT: 0)
                for fmt in ["yyyy-MM-dd'T'HH:mm:ss.SSS",
                            "yyyy-MM-dd'T'HH:mm:ss"] {
                    f.dateFormat = fmt
                    if let d = f.date(from: s) { return d }
                }

                throw DecodingError.dataCorruptedError(
                    in: container,
                    debugDescription: "Invalid date: \(s)"
                )
            }

            let slots = try dec.decode([Timeslot].self, from: data)
            self.timeslots = slots
        } catch {
            self.error = error.localizedDescription
        }
    }

    func reserve(timeslotId: Int) async -> Bool {
        loading = true; defer { loading = false }

        guard let token = tokenProvider(), !token.isEmpty else {
            self.error = "Not authenticated"; return false
        }

        guard let url = URL(string: "http://localhost:5230/api/Reservations") else {
            self.error = "Bad URL"; return false
        }

        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        struct Body: Encodable { let timeslotId: Int }
        req.httpBody = try? JSONEncoder().encode(Body(timeslotId: timeslotId))

        do {
            let (data, resp) = try await URLSession.shared.data(for: req)
            guard let http = resp as? HTTPURLResponse else {
                self.error = "No HTTP response"; return false
            }
            guard (200..<300).contains(http.statusCode) else {
                let body = String(data: data, encoding: .utf8) ?? ""
                self.error = "HTTP \(http.statusCode) while reserving\n\(body)"
                return false
            }
            await load()
            return true
        } catch {
            self.error = error.localizedDescription
            return false
        }
    }
}
