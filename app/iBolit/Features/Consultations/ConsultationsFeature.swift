import SwiftUI
import Combine

@MainActor
final class ConsultationsViewModel: ObservableObject {
    enum Tab: String { case upcoming, past }
    @Published var tab: Tab = .upcoming { didSet { if tab != oldValue { Task { await load() } } } }
    @Published private(set) var state: Loadable<[ConsultationItem]> = .idle
    private let api: any APIClientProtocol, router: Router
    init(api: any APIClientProtocol, router: Router) { self.api = api; self.router = router }

    func load() async {
        if state.value == nil { state = .loading }
        do { state = .loaded(try await api.send(API.Consultations.list(tab: tab.rawValue), as: Page<ConsultationItem>.self).items) }
        catch { state = .failed((error as? LocalizedError)?.errorDescription ?? error.localizedDescription) }
    }
    func open(_ item: ConsultationItem) { router.push(.consultation(id: item.id)) }
    func findDoctor() { router.push(.doctors(specialty: nil), on: .services) }
}

struct ConsultationCard: View {
    let item: ConsultationItem
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(item.service ?? "Consultation").font(.cardTitle).foregroundStyle(Theme.textPrimary)
            if let name = item.doctor?.displayName { Text(name).font(.bodySecondary).foregroundStyle(Theme.textSecondary) }
            if let when = item.when?.short ?? item.startsAt { Label(when, systemImage: "calendar").font(.caption1).foregroundStyle(Theme.primary) }
            if let sub = item.subtitle { Chip(text: sub) }
        }
        .frame(maxWidth: .infinity, alignment: .leading).padding(16).card()
    }
}

struct ConsultationsView: View {
    @StateObject var viewModel: ConsultationsViewModel
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Consultations").font(.largeTitle1)
                Picker("", selection: $viewModel.tab) {
                    Text("Upcoming").tag(ConsultationsViewModel.Tab.upcoming)
                    Text("Past").tag(ConsultationsViewModel.Tab.past)
                }.pickerStyle(.segmented)
                StateView(state: viewModel.state, retry: { Task { await viewModel.load() } }) { rows in
                    if rows.isEmpty { Text("Nothing here yet").foregroundStyle(Theme.textSecondary).frame(maxWidth: .infinity).padding() }
                    ForEach(rows) { row in
                        Button { viewModel.open(row) } label: { ConsultationCard(item: row) }.buttonStyle(.plain)
                    }
                }
            }.padding(16)
        }
        .background(Theme.background.ignoresSafeArea()).navigationBarHidden(true)
        .onAppear { Task { await viewModel.load() } }          // refresh after booking / tab switch
        .refreshable { await viewModel.load() }
    }
}

// MARK: - Detail (IOS_GUIDE §10)

@MainActor
final class ConsultationDetailViewModel: ObservableObject {
    @Published private(set) var state: Loadable<ConsultationItem> = .idle
    private let api: any APIClientProtocol, router: Router, id: String
    init(api: any APIClientProtocol, router: Router, id: String) { self.api = api; self.router = router; self.id = id }

    func load() async {
        if state.value == nil { state = .loading }
        do { state = .loaded(try await api.send(API.Consultations.detail(id), as: ConsultationItem.self)) }
        catch { state = .failed((error as? LocalizedError)?.errorDescription ?? error.localizedDescription) }
    }
    func joinCall() { router.present(.videoCall(consultationID: id)) }
}

struct ConsultationDetailView: View {
    @StateObject var viewModel: ConsultationDetailViewModel
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                StateView(state: viewModel.state, retry: { Task { await viewModel.load() } }) { c in
                    VStack(alignment: .leading, spacing: 14) {
                        Text(c.service ?? "Consultation").font(.largeTitle1)
                        if let sub = c.subtitle { Text(sub).foregroundStyle(Theme.textSecondary) }
                        VStack(alignment: .leading, spacing: 8) {
                            if let d = c.doctor?.displayName { Label(d, systemImage: "person") }
                            if let w = c.when { Label([w.date, w.timeRange].compactMap { $0 }.joined(separator: ", "), systemImage: "calendar") }
                            if let r = c.when?.relative { Label(r, systemImage: "clock") }
                            if let s = c.status { Label(s.replacingOccurrences(of: "_", with: " ").capitalized, systemImage: "info.circle") }
                        }
                        .font(.bodySecondary).frame(maxWidth: .infinity, alignment: .leading).padding(16).card()

                        if c.mode == "video" || c.join != nil {
                            // Enabled only while join.available == true; otherwise show the server's hint.
                            PrimaryButton(title: "Join call", systemImage: "video.fill", action: viewModel.joinCall)
                                .disabled(c.join?.available != true).opacity(c.join?.available == true ? 1 : 0.5)
                            if c.join?.available != true, let hint = c.join?.hint {
                                Text(hint).font(.bodySecondary).foregroundStyle(Theme.textSecondary)
                            }
                        }
                    }
                }
            }.padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .task { await viewModel.load() }
    }
}
