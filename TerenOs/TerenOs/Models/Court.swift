struct Court: Codable, Identifiable {
    let id: Int
    let name: String
    let location: String
    let description: String
    let active: Bool
}
