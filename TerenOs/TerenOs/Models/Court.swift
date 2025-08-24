import Foundation
struct CreateCourtRequest: Encodable {
    let name: String
    let location: String
    let description: String
    let active: Bool
    let openFrom: String
    let openTo: String
    let slotMinutes: Int
    let startDate: String
    let days: Int
}

struct GenerateTimeslotsRequest: Encodable {
    let date: String
    let openFrom: String
    let openTo: String
    let slotMinutes: Int    
}

struct Court: Identifiable, Decodable {
    let id: Int
    let name: String
    let location: String
    let description: String
    let active: Bool
}

struct Timeslot: Identifiable, Decodable {
    let id: Int
    let courtId: Int
    let start: Date
    let end: Date
    let active: Bool
}

struct CreateReservationRequest: Encodable {
    let timeslotId: Int
}

struct ReservationDTO: Decodable {
    let id: Int
    let timeslotId: Int
    let courtId: Int
    let start: Date
    let end: Date
    let status: String
}
