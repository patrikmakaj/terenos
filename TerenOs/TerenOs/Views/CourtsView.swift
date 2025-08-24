import SwiftUI

struct CourtsView: View {
    @EnvironmentObject var auth: AuthStore
    @StateObject var vm = CourtsViewModel()
    @State private var showAdd = false

    var body: some View {
        NavigationStack {
            List {
                ForEach(vm.courts) { court in
                    NavigationLink {
                        CourtDetailView(court: court)
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(court.name).font(.headline)
                            Text(court.location).font(.subheadline).foregroundStyle(.secondary)
                            if !court.description.isEmpty {
                                Text(court.description).font(.footnote).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                .onDelete { idx in
                    guard auth.isAdmin else { return }
                    Task { await vm.deleteCourt(at: idx) }
                }
            }
            .task { await vm.load() }
            .navigationTitle("Courts")
            .toolbar {
                if auth.role == "Admin" {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        NavigationLink {
                            CreateCourtView()
                        } label: {
                            Image(systemName: "plus")
                        }
                    }
                } else {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        NavigationLink {
                            MyReservationsView()
                        } label: {
                            Image(systemName: "calendar")
                        }
                    }
                }

                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Log out") { auth.clear() }
                }
            }

            .sheet(isPresented: $showAdd) {
                AddCourtSheet { name, loc, desc, active in
                    Task {
                        let ok = await vm.addCourt(name: name, location: loc, description: desc, active: active)
                        if ok { showAdd = false }
                    }
                }
            }
            .overlay {
                if let e = vm.error {
                    Text(e).foregroundColor(.red).padding(.bottom, 12)
                        .frame(maxHeight: .infinity, alignment: .bottom)
                }
            }
        }
    }
}

private struct AddCourtSheet: View {
    var onSave: (String, String, String, Bool) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var location = ""
    @State private var description = ""
    @State private var active = true

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Name", text: $name)
                    TextField("Location", text: $location)
                    TextField("Description", text: $description)
                    Toggle("Active", isOn: $active)
                }
            }
            .navigationTitle("New Court")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        onSave(name, location, description, active)
                    }
                    .disabled(name.isEmpty || location.isEmpty)
                }
            }
        }
    }
}
