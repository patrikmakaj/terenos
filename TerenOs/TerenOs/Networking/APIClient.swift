// Networking/APIClient.swift
import Foundation

enum APIError: Error { case badStatus(Int), decoding, noToken }

final class APIClient {
    static let shared = APIClient()
    private init() {}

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
    private static let rfc3339: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(secondsFromGMT: 0)
        // primjer: 2025-08-15 15:23:56 (bez 'T' i bez 'Z')
        f.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return f
    }()

    private let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .custom { dec in
            let container = try dec.singleValueContainer()
            if let secs = try? container.decode(Double.self) {
                // fallback ako backend vrati epoch sekunde
                return Date(timeIntervalSince1970: secs)
            }
            let s = try container.decode(String.self)

            if let dt = APIClient.iso8601Fractional.date(from: s) { return dt }
            if let dt = APIClient.iso8601NoFrac.date(from: s)      { return dt }
            if let dt = APIClient.rfc3339.date(from: s)            { return dt }

            throw DecodingError.dataCorruptedError(in: container,
                debugDescription: "Unsupported date format: \(s)")
        }
        return d
    }()

    private let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        return e
    }()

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
            let token = AuthStore.shared.token ?? ""
            guard !token.isEmpty else { throw APIError.noToken }
            req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        return req
    }

    private func ensureOK(_ resp: URLResponse) throws {
        let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
        if !(200..<300).contains(code) { throw APIError.badStatus(code) }
    }

    func get<T: Decodable>(
        _ path: String,
        authorized: Bool = false,
        decoder: JSONDecoder? = nil
    ) async throws -> T {
        let req = try request(path, authorized: authorized)
        let (data, resp) = try await URLSession.shared.data(for: req)
        try ensureOK(resp)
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
        try ensureOK(resp)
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
        try ensureOK(resp)
        let dec = decoder ?? self.decoder
        // handle empty body
        let payload = data.isEmpty ? Data("{}".utf8) : data
        return try dec.decode(T.self, from: payload)
    }

}

private struct AnyEncodable: Encodable {
    private let encodeFunc: (Encoder) throws -> Void
    init<T: Encodable>(_ wrapped: T) { encodeFunc = wrapped.encode }
    func encode(to encoder: Encoder) throws { try encodeFunc(encoder) }
}

private func ensureOK(_ resp: URLResponse, data: Data? = nil) throws {
    let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
    if !(200..<300).contains(code) {
        if let data, let s = String(data: data, encoding: .utf8) {
            print("❌ HTTP \(code): \(s)")
        }
        throw APIError.badStatus(code)
    }
}

extension APIClient {
    func createCourt(_ body: CreateCourtRequest) async throws -> Court {
        try await post("courts", body: body, authorized: true)
    }
    func generateTimeslots(courtId: Int, _ body: GenerateTimeslotsRequest) async throws -> [Timeslot] {
        try await post("courts/\(courtId)/generate-timeslots", body: body, authorized: true)
    }
    func getTimeslots(courtId: Int, dateISO: String, onlyFree: Bool = true) async throws -> [Timeslot] {
        var comps = URLComponents(string: "http://127.0.0.1:5230/api/Courts/\(courtId)/timeslots")!
        comps.queryItems = [
            .init(name: "date", value: dateISO),
            .init(name: "onlyFree", value: onlyFree ? "true" : "false")
        ]
        var req = URLRequest(url: comps.url!)
        req.httpMethod = "GET"
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        let (data, resp) = try await URLSession.shared.data(for: req)
        try ensureOK(resp)
        return try decoder.decode([Timeslot].self, from: data)
    }
}

extension JSONDecoder {
    static let iso8601Zulu: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }()
}

extension APIClient {
    func getTimeslots(courtId: Int, date: String, onlyFree: Bool = true) async throws -> [Timeslot] {
        try await get("courts/\(courtId)/timeslots?date=\(date)&onlyFree=\(onlyFree)", authorized: true,
                      decoder: .iso8601Zulu)
    }

    func createReservation(_ body: CreateReservationRequest) async throws -> ReservationDTO {
        try await post("reservations", body: body, authorized: true, decoder: .iso8601Zulu)
    }
}
