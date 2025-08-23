import SwiftUI

struct CreateCourtView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var vm = CreateCourtViewModel()

    var body: some View {
        Form {
            Section("Osnovno") {
                TextField("Naziv", text: $vm.name)
                TextField("Lokacija", text: $vm.location)
                TextField("Opis", text: $vm.description)
            }
            Section("Radno vrijeme i termini") {
                DatePicker("Datum", selection: $vm.workDate, displayedComponents: .date)
                DatePicker("Od", selection: $vm.openFrom, displayedComponents: .hourAndMinute)
                DatePicker("Do", selection: $vm.openTo, displayedComponents: .hourAndMinute)
                Stepper("Trajanje slota: \(vm.slotMinutes) min",
                        value: $vm.slotMinutes, in: 30...180, step: 15)
            }
            if let e = vm.error { Text(e).foregroundStyle(.red) }
        }
        .navigationTitle("Novi teren")
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button(vm.loading ? "Spremam..." : "Spremi") {
                    Task {
                        if let _ = await vm.submit() {
                            dismiss()
                        }
                    }
                }
                .disabled(vm.loading || vm.name.isEmpty || vm.location.isEmpty)
            }
            ToolbarItem(placement: .cancellationAction) {
                Button("Odustani") { dismiss() }
            }
        }
    }
}
