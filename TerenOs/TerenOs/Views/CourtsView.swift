import SwiftUI

struct CourtsView: View {
    @StateObject var vm = CourtsViewModel()
    var body: some View {
        NavigationStack {
            List(vm.courts) { c in
                VStack(alignment: .leading) {
                    Text(c.name).font(.headline)
                    Text("\(c.location) • \(c.description)").font(.subheadline)
                }
            }
            .navigationTitle("Courts")
            .task { await vm.load() }
            .overlay { if vm.loading { ProgressView() } }
        }
    }
}
