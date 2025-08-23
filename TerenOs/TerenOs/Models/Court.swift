struct Court: Identifiable, Codable, Equatable {
    let id: Int
    let name: String
    let location: String
    let description: String
    let active: Bool
}

struct CreateCourtRequest: Encodable {
    let name: String
    let location: String
    let description: String
    let active: Bool
}
