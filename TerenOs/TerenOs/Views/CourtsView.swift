import SwiftUI

struct CourtsView: View {
    @EnvironmentObject var auth: AuthStore
    @StateObject var vm = CourtsViewModel()

    var body: some View {
        NavigationStack {
            List(vm.courts) { court in
                VStack(alignment: .leading, spacing: 4) {
                    Text(court.name).font(.headline)
                    Text(court.location).font(.subheadline).foregroundStyle(.secondary)
                }
            }
            .task { await vm.load() }
            .navigationTitle("Courts")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Log out") { auth.clear() }
                }
            }
        }
    }
}
