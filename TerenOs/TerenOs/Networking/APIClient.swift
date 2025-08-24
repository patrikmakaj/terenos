// Networking/APIClient.swift
import Foundation

enum APIError: Error { case badStatus(Int), decoding, noToken }

final class APIClient {
    static let shared = APIClient()
    private init() {}

    // MARK: - Date formatters

    private static let iso8601Fractional: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()
    private static let iso8601NoFrac: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        return f
    }()

    // RFC3339 bez 'T' i bez 'Z', koje ponekad vrate backendovi
    private static let rfc3339Space: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = .gmt
        f.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return f
    }()

    // ISO8601 BEZ timezone-a (pretpostavi UTC). Više varijanti frakcija.
    private static let isoNoTZFormats: [DateFormatter] = {
        let patterns = [
            "yyyy-MM-dd'T'HH:mm:ss.SSSSSSSSS",
            "yyyy-MM-dd'T'HH:mm:ss.SSSSSS",
            "yyyy-MM-dd'T'HH:mm:ss.SSS",
            "yyyy-MM-dd'T'HH:mm:ss"
        ]
        return patterns.map { pattern in
            let f = DateFormatter()
            f.locale = Locale(identifier: "en_US_POSIX")
            f.timeZone = .gmt
            f.dateFormat = pattern
            return f
        }
    }()

    // MARK: - Coders

    private let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .custom { dec in
            let container = try dec.singleValueContainer()

            // dozvoli i epoch sekunde (Double) kao fallback
            if let secs = try? container.decode(Double.self) {
                return Date(timeIntervalSince1970: secs)
            }

            let s = try container.decode(String.self)

            // ISO8601 s/bez frakcija i s TZ
            if let dt = APIClient.iso8601Fractional.date(from: s) { return dt }
            if let dt = APIClient.iso8601NoFrac.date(from: s)      { return dt }

            // ISO8601 bez TZ (pretpostavi UTC)
            for f in APIClient.isoNoTZFormats {
                if let dt = f.date(from: s) { return dt }
            }

            // RFC3339 sa razmakom
            if let dt = APIClient.rfc3339Space.date(from: s) { return dt }

            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "Unsupported date format: \(s)"
            )
        }
        return d
    }()

    private let encoder: JSONEncoder = {
        let e = JSONEncoder()
        // šalji standardni ISO8601 s TZ
        e.dateEncodingStrategy = .iso8601
        return e
    }()

    // MARK: - Low-level request

    private func request(_ path: String,
                         method: String = "GET",
                         body: (any Encodable)? = nil,
                         authorized: Bool = false) throws -> URLRequest {
        let base = URL(string: "http://127.0.0.1:5230/api")!
        var req = URLRequest(url: base.appendingPathComponent(path))
        req.httpMethod = method
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        if let body {
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.httpBody = try encoder.encode(AnyEncodable(body))
        }
        if authorized {
            let token = AuthStore.shared.token  // String, ne optional
            guard !token.isEmpty else { throw APIError.noToken }
            req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        return req
    }

    private func ensureOK(_ resp: URLResponse, data: Data?) throws {
        let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
        if !(200..<300).contains(code) {
            #if DEBUG
            if let data, let s = String(data: data, encoding: .utf8) {
                print("❌ HTTP \(code): \(s)")
            }
            #endif
            if code == 401 {
                awaitMain { AuthStore.shared.clear() }
            }
            throw APIError.badStatus(code)
        }
    }
    private func awaitMain(_ block: @escaping () -> Void) {
        if Thread.isMainThread { block() } else { DispatchQueue.main.async { block() } }
    }

    
    private func logRequest(_ req: URLRequest) {
        print("➡️ \(req.httpMethod ?? "GET") \(req.url?.absoluteString ?? "")")
        if let headers = req.allHTTPHeaderFields {
            print("Headers: \(headers)")
        }
        if let body = req.httpBody,
           let s = String(data: body, encoding: .utf8) {
            print("Body: \(s)")
        }
    }

    private func logResponse(_ resp: URLResponse, data: Data?) {
        guard let http = resp as? HTTPURLResponse else { return }
        print("⬅️ HTTP \(http.statusCode) from \(http.url?.absoluteString ?? "")")
        if let data, let s = String(data: data, encoding: .utf8), !s.isEmpty {
            print("Response body: \(s)")
        }
    }


    // MARK: - Generic helpers

    func get<T: Decodable>(
        _ path: String,
        authorized: Bool = false,
        decoder: JSONDecoder? = nil
    ) async throws -> T {
        let req = try request(path, authorized: authorized)
        logRequest(req)
        let (data, resp) = try await URLSession.shared.data(for: req)
        logResponse(resp, data: data)
        try ensureOK(resp, data: data)
        let dec = decoder ?? self.decoder
        return try dec.decode(T.self, from: data)
    }

    func post<T: Decodable>(
        _ path: String,
        body: some Encodable,
        authorized: Bool = false,
        decoder: JSONDecoder? = nil
    ) async throws -> T {
        let req = try request(path, method: "POST", body: body, authorized: authorized)
        let (data, resp) = try await URLSession.shared.data(for: req)
        try ensureOK(resp, data: data)
        let dec = decoder ?? self.decoder
        return try dec.decode(T.self, from: data)
    }

    func delete<T: Decodable>(
        _ path: String,
        authorized: Bool = false,
        decoder: JSONDecoder? = nil
    ) async throws -> T {
        let req = try request(path, method: "DELETE", authorized: authorized)
        let (data, resp) = try await URLSession.shared.data(for: req)
        try ensureOK(resp, data: data)
        let dec = decoder ?? self.decoder
        // handle empty body
        let payload = data.isEmpty ? Data("{}".utf8) : data
        return try dec.decode(T.self, from: payload)
    }
}

// MARK: - Helpers

private struct AnyEncodable: Encodable {
    private let encodeFunc: (Encoder) throws -> Void
    init<T: Encodable>(_ wrapped: T) { encodeFunc = wrapped.encode }
    func encode(to encoder: Encoder) throws { try encodeFunc(encoder) }
}

extension JSONDecoder {
    static let iso8601Zulu: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }()
}

// MARK: - API surface

extension APIClient {
    func createCourt(_ body: CreateCourtRequest) async throws -> Court {
        try await post("courts", body: body, authorized: true)
    }

    func generateTimeslots(courtId: Int, _ body: GenerateTimeslotsRequest) async throws -> [Timeslot] {
        try await post("courts/\(courtId)/generate-timeslots", body: body, authorized: true)
    }

    // varijanta s ručnim URLComponents (ostavljeno ako ti treba)
    func getTimeslots(courtId: Int, dateISO: String, onlyFree: Bool = true) async throws -> [Timeslot] {
        var comps = URLComponents(string: "http://127.0.0.1:5230/api/courts/\(courtId)/timeslots")!
        comps.queryItems = [
            .init(name: "date", value: dateISO),
            .init(name: "onlyFree", value: onlyFree ? "true" : "false")
        ]
        var req = URLRequest(url: comps.url!)
        req.httpMethod = "GET"
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        let (data, resp) = try await URLSession.shared.data(for: req)
        try ensureOK(resp, data: data)
        return try decoder.decode([Timeslot].self, from: data)
    }

    // tip-safe varijanta kroz generic get
    func getTimeslots(courtId: Int, date: String, onlyFree: Bool = true) async throws -> [Timeslot] {
        try await get("courts/\(courtId)/timeslots?date=\(date)&onlyFree=\(onlyFree)",
                      authorized: true,
                      decoder: .iso8601Zulu)
    }

    func createReservation(_ body: CreateReservationRequest) async throws -> ReservationDTO {
        try await post("reservations", body: body, authorized: true, decoder: .iso8601Zulu)
    }

    func myReservations() async throws -> [MyReservation] {
        try await get("reservations/mine", authorized: true)
    }

    func adminDay(courtId: Int, dateISO: String) async throws -> [AdminSlot] {
        var comps = URLComponents(string: "http://127.0.0.1:5230/api/reservations/\(courtId)/day")!
        comps.queryItems = [URLQueryItem(name: "date", value: dateISO)]

        guard let url = comps.url else { throw URLError(.badURL) }

        var req = URLRequest(url: url)
        req.httpMethod = "GET"
        req.setValue("application/json", forHTTPHeaderField: "Accept")

        let token = AuthStore.shared.token
        guard !token.isEmpty else { throw APIError.noToken }
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        print("➡️ GET \(url.absoluteString)")
        print("Headers:", req.allHTTPHeaderFields ?? [:])

        let (data, resp) = try await URLSession.shared.data(for: req)
        try ensureOK(resp, data: data)

        // ⟵ OVDJE promijeni decoder:
        return try decoder.decode([AdminSlot].self, from: data)
    }

}

extension APIClient {
    func postNoContent(_ path: String, body: some Encodable = EmptyBody(),
                       authorized: Bool = false) async throws {
        var req = try request(path, method: "POST", body: body, authorized: authorized)
        let (_, resp) = try await URLSession.shared.data(for: req)
        try ensureOK(resp, data: nil)
    }
    private struct EmptyBody: Encodable {}
}

extension APIClient {
    func cancelReservation(id: Int) async throws {
        try await postNoContent("reservations/\(id)/cancel", authorized: true)
    }
}
