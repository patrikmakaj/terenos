import SwiftUI

struct TimeslotsView: View {
    let court: Court
    @State private var date = Date()
    @StateObject private var vm = TimeslotsViewModel()

    // Formatter za "yyyy-MM-dd" u UTC (backend to očekuje)
    private let ymd: DateFormatter = {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(secondsFromGMT: 0)
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    var body: some View {
        List(vm.slots) { s in
            HStack {
                VStack(alignment: .leading) {
                    // razbijeno radi bržeg type-checkinga
                    let startStr = s.start.formatted(date: .omitted, time: .shortened)
                    let endStr   = s.end.formatted(date: .omitted, time: .shortened)
                    Text("\(startStr) – \(endStr)")
                        .font(.headline)
                }
                Spacer()
                Button("Rezerviraj") {
                    Task {
                        if await vm.reserve(timeslotId: s.id) {
                            await vm.load(courtId: court.id,
                                          dateISO: ymd.string(from: date))
                        }
                    }
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .navigationTitle("Termini")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                DatePicker("", selection: $date, displayedComponents: .date)
                    .labelsHidden()
                    .onChange(of: date) { newValue in
                        Task { await vm.load(courtId: court.id,
                                             dateISO: ymd.string(from: newValue)) }
                    }
            }
        }
        .task {
            await vm.load(courtId: court.id, dateISO: ymd.string(from: date))
        }
        .overlay {
            if let e = vm.error {
                Text(e).foregroundColor(.red).padding()
            }
        }
    }
}
