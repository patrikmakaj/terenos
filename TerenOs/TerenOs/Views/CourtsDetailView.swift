// CourtDetailView.swift
import SwiftUI

struct CourtDetailView: View {
    let court: Court
    @StateObject private var vm: CourtDetailViewModel

    init(court: Court) {
        self.court = court
        _vm = StateObject(
            wrappedValue: CourtDetailViewModel(
                courtId: court.id,
                tokenProvider: { AuthStore.shared.token }
            )
        )
    }

    var body: some View {
        VStack(spacing: 12) {
            DatePicker("Date", selection: $vm.date, displayedComponents: .date)
                .datePickerStyle(.compact)
                .onChange(of: vm.date) { _ in Task { await vm.load() } }
                .padding(.horizontal)

            if vm.timeslots.isEmpty && !vm.loading {
                ContentUnavailableView("No timeslots", systemImage: "calendar.badge.exclamationmark", description: Text("Try another date."))
            } else {
                List(vm.timeslots) { t in
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(timeRange(t))
                                .font(.headline)
                            Text(t.active ? "Available" : "Inactive")
                                .font(.caption)
                                .foregroundStyle(t.active ? .green : .secondary)
                        }
                        Spacer()
                        Button("Reserve") {
                            Task { _ = await vm.reserve(timeslotId: t.id) }
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(!t.active || vm.loading)
                    }
                }
                .toolbar {
                    if AuthStore.shared.isAdmin {
                        NavigationLink("Day", destination: AdminDayView(court: court))
                    }
                }
                .overlay {
                    if vm.loading { ProgressView().scaleEffect(1.2) }
                }
                .refreshable { await vm.load() }
            }

            if let err = vm.error {
                Text(err)
                    .foregroundStyle(.red)
                    .padding(.horizontal)
                    .multilineTextAlignment(.center)
            }
        }
        .navigationTitle(court.name)
        .task { await vm.load() }
    }

    private func timeRange(_ t: Timeslot) -> String {
        let f = DateFormatter()
        f.locale = .init(identifier: "en_US_POSIX")
        f.timeZone = .current // prikaži lokalno
        f.dateFormat = "HH:mm"
        return "\(f.string(from: t.start))–\(f.string(from: t.end))"
    }
}
