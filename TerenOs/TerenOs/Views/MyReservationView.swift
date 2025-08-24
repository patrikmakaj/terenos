import SwiftUI

struct MyReservationsView: View {
    @StateObject private var vm = MyReservationsViewModel()
    @State private var showConfirm: MyReservation? = nil

    var body: some View {
        ZStack {
            if vm.items.isEmpty, !vm.loading, vm.error == nil {
                ContentUnavailableView(
                    "No reservations",
                    systemImage: "calendar.badge.exclamationmark",
                    description: Text("You don't have any reservations yet.")
                )
            } else {
                List {
                    Section {
                        ForEach(vm.items) { r in
                            VStack(alignment: .leading, spacing: 4) {
                                Text("\(r.court.name) • \(r.court.location)").bold()
                                Text("\(r.timeslot.start.formatted(date: .abbreviated, time: .shortened)) – \(r.timeslot.end.formatted(date: .omitted, time: .shortened))")
                                Text(r.status).font(.footnote).foregroundStyle(.secondary)
                            }
                            .contentShape(Rectangle())
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    showConfirm = r
                                } label: {
                                    Label("Cancel", systemImage: "xmark.circle")
                                }
                            }
                        }
                    }
                }
                .listStyle(.insetGrouped)
                .refreshable { await vm.load() }
            }

            if vm.loading {
                ProgressView().controlSize(.large)
            }
        }
        .navigationTitle("My Reservations")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) { EditButton() }
        }
        .task { await vm.load() }
        .alert("Cancel reservation?",
               isPresented: Binding(get: { showConfirm != nil },
                                   set: { if !$0 { showConfirm = nil } })) {
            Button("Keep", role: .cancel) { showConfirm = nil }
            if let r = showConfirm {
                Button("Cancel reservation", role: .destructive) {
                    Task { await vm.cancel(r.id); showConfirm = nil }
                }
            }
        } message: {
            if let r = showConfirm {
                Text("\(r.court.name)\n\(r.timeslot.start.formatted(date: .abbreviated, time: .shortened)) – \(r.timeslot.end.formatted(date: .omitted, time: .shortened))")
            } else {
                Text("")
            }
        }
        .safeAreaInset(edge: .bottom) {
            if let err = vm.error {
                Text(err)
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity)
                    .background(.ultraThinMaterial)
            }
        }
    }
}
