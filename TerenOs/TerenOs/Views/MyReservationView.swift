import SwiftUI

struct MyReservationsView: View {
    @StateObject var vm = MyReservationsViewModel()

    var body: some View {
        Group {
            if vm.items.isEmpty, !vm.loading, vm.error == nil {
                ContentUnavailableView("No reservations", systemImage: "calendar.badge.exclamationmark", description: Text("You don't have any reservations yet."))
            } else {
                List(vm.items) { r in
                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(r.court.name) • \(r.court.location)").bold()
                        Text("\(r.timeslot.start.formatted(date: .abbreviated, time: .shortened)) – \(r.timeslot.end.formatted(date: .omitted, time: .shortened))")
                        Text(r.status).font(.footnote).foregroundStyle(.secondary)
                    }
                }
            }
        }
        .navigationTitle("My Reservations")
        .task { await vm.load() }
        .refreshable { await vm.load() }
        .overlay { if vm.loading { ProgressView() } }
        .safeAreaInset(edge: .bottom) {
            if let err = vm.error {
                Text(err).foregroundStyle(.red).padding(.vertical, 6)
            }
        }
    }
}
