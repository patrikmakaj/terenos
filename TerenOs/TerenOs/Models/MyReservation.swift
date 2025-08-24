import Foundation

struct MyReservation: Identifiable, Decodable {
    let id: Int
    let status: String
    let createdAt: Date
    let court: CourtLite
    let timeslot: TimeslotLite
}

struct CourtLite: Decodable {
    let courtId: Int
    let name: String
    let location: String
}

struct TimeslotLite: Decodable {
    let timeslotId: Int
    let start: Date
    let end: Date
}


struct AdminSlot: Identifiable, Decodable {
    let id: Int
    let start: Date
    let end: Date
    let active: Bool
    let courtId: Int
    let isReserved: Bool
    let userId: Int?
    let username: String?
    let email: String?
}


