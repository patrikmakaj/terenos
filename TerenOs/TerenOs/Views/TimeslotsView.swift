import SwiftUI

struct TimeslotsView: View {
    let court: Court
    @State private var date = Date()
    @StateObject private var vm = TimeslotsViewModel()

    var body: some View {
        List(vm.slots) { s in
            HStack {
                VStack(alignment: .leading) {
                    Text("\(s.start.formatted(date: .omitted, time: .shortened)) – \(s.end.formatted(date: .omitted, time: .shortened))")
                        .font(.headline)
                }
                Spacer()
                Button("Reserve") {
                    Task {
                        if await vm.reserve(timeslotId: s.id) {
                            await vm.load(courtId: court.id, date: date)
                        }
                    }
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .navigationTitle("Timeslots")
        .toolbar {
            DatePicker("", selection: $date, displayedComponents: .date)
                .labelsHidden()
                .onChange(of: date) { _, newDate in
                    Task { await vm.load(courtId: court.id, date: newDate) }
                }
        }
        .task { await vm.load(courtId: court.id, date: date) }
        .overlay {
            if let e = vm.error { Text(e).foregroundColor(.red).padding() }
        }
    }
}

