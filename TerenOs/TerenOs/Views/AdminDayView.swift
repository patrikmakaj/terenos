import SwiftUI
struct AdminDayView: View {
    let court: Court
    @StateObject var vm: AdminDayViewModel

    init(court: Court) {
        self.court = court
        _vm = StateObject(wrappedValue: AdminDayViewModel(courtId: court.id))
    }

    var body: some View {
        VStack {
            DatePicker("", selection: $vm.date, displayedComponents: .date)
                .labelsHidden()
                .onChange(of: vm.date) { _ in Task { await vm.load() } }

            List(vm.slots) { s in
                HStack {
                    Text("\(s.start.formatted(date: .omitted, time: .shortened))–\(s.end.formatted(date: .omitted, time: .shortened))")
                        .font(.headline)
                    Spacer()
                    if s.isReserved {
                        VStack(alignment: .trailing) {
                            Text(s.username ?? "Reserved").bold()
                            if let e = s.email { Text(e).font(.footnote).foregroundStyle(.secondary) }
                        }
                    } else {
                        Text("Free").foregroundStyle(.green)
                    }
                }
            }
            .overlay { if vm.loading { ProgressView() } }
        }
        .navigationTitle("\(court.name) – Day")
        .task { await vm.load() }
    }
}
