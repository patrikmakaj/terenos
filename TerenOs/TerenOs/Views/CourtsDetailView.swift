import SwiftUI

struct CourtDetailView: View {
    let court: Court
    @State private var date = Date()
    @State private var slots: [Timeslot] = []
    @State private var loading = false
    @State private var err: String?

    var body: some View {
        VStack {
            DatePicker("Datum", selection: $date, displayedComponents: .date)
                .onChange(of: date) { _ in Task { await load() } }

            if loading { ProgressView() }
            if let err { Text(err).foregroundStyle(.red) }

            List(slots) { s in
                VStack(alignment: .leading) {
                    Text("\(s.start.formatted(date: .omitted, time: .shortened)) – \(s.end.formatted(date: .omitted, time: .shortened))")
                    if !s.active { Text("Neaktivan").foregroundStyle(.secondary) }
                }
                .contentShape(Rectangle())
                .onTapGesture {
                    Task { await reserve(timeslotId: s.id) }
                }
            }
        }
        .navigationTitle(court.name)
        .task { await load() }
    }

    private func iso(_ d: Date) -> String {
        let f = DateFormatter()
        f.locale = .init(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: d)
    }

    private func load() async {
        loading = true; err = nil
        defer { loading = false }
        do {
            slots = try await APIClient.shared.getTimeslots(courtId: court.id, dateISO: iso(date))
        } catch {
            err = "Ne mogu učitati termine."
        }
    }

    private func reserve(timeslotId: Int) async {
        struct CreateReservationRequest: Encodable { let timeslotId: Int }
        struct Reservation: Decodable { let id: Int }
        do {
            let _: Reservation = try await APIClient.shared.post("reservations",
                                                                 body: CreateReservationRequest(timeslotId: timeslotId),
                                                                 authorized: true)
            await load()
        } catch {
            err = "Rezervacija nije uspjela."
        }
    }
}
