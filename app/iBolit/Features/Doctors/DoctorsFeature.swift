import SwiftUI
import Combine

@MainActor
final class DoctorsViewModel: ObservableObject {
    @Published private(set) var state: Loadable<[DoctorCard]> = .idle
    @Published private(set) var isLoadingMore = false
    let specialty: SpecialtyRef?
    private let api: any APIClientProtocol
    private let router: Router
    private var nextCursor: String?

    init(api: any APIClientProtocol, router: Router, specialty: SpecialtyRef?) {
        self.api = api; self.router = router; self.specialty = specialty
    }

    func load() async {
        state = .loading
        do {
            // The AI gives a SpecialtyRef; its `slug` ("neurologist") is what ?specialty= expects.
            let page = try await api.send(API.Doctors.list(specialty: specialty?.slug), as: Page<DoctorCard>.self)
            nextCursor = page.nextCursor
            state = .loaded(page.items)
        } catch { state = .failed((error as? LocalizedError)?.errorDescription ?? error.localizedDescription) }
    }

    func loadMoreIfNeeded(after doctor: DoctorCard) async {
        guard let cursor = nextCursor, !isLoadingMore, let items = state.value, items.last == doctor else { return }
        isLoadingMore = true; defer { isLoadingMore = false }
        do {
            let page = try await api.send(API.Doctors.list(specialty: specialty?.slug, cursor: cursor), as: Page<DoctorCard>.self)
            nextCursor = page.nextCursor
            state = .loaded(items + page.items)
        } catch { router.show(error: error) }
    }

    func open(_ d: DoctorCard) { router.push(.doctor(id: d.id)) }
}

struct DoctorRowView: View {
    let doctor: DoctorCard
    var body: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text(doctor.displayName).font(.cardTitle).foregroundStyle(Theme.textPrimary)
                if let s = doctor.specialty?.name { Text(s).font(.bodySecondary).foregroundStyle(Theme.textSecondary) }
                if let r = doctor.ratingDisplay { Text(r).font(.caption1).foregroundStyle(Theme.textSecondary) }
                if let next = doctor.nextAvailable?.label {
                    Label(next, systemImage: "clock").font(.caption1).foregroundStyle(Theme.primary)
                }
            }
            Spacer()
            if let price = doctor.fromPrice?.display, !price.isEmpty {
                VStack(alignment: .trailing, spacing: 2) {
                    Text("from").font(.caption1).foregroundStyle(Theme.textSecondary)
                    Text(price).font(.system(size: 15, weight: .bold)).foregroundStyle(Theme.textPrimary)
                }
            }
        }
        .padding(16).frame(maxWidth: .infinity, alignment: .leading).card()
    }
}

struct DoctorsView: View {
    @StateObject var viewModel: DoctorsViewModel
    var body: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                StateView(state: viewModel.state, retry: { Task { await viewModel.load() } }) { rows in
                    if rows.isEmpty { Text("No doctors available").foregroundStyle(Theme.textSecondary).padding() }
                    ForEach(rows) { d in
                        Button { viewModel.open(d) } label: { DoctorRowView(doctor: d) }
                            .buttonStyle(.plain)
                            .task { await viewModel.loadMoreIfNeeded(after: d) }
                    }
                }
            }.padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle(viewModel.specialty?.name ?? "Specialists").navigationBarTitleDisplayMode(.inline)
        .task { await viewModel.load() }
    }
}

// MARK: - Doctor page (GET doctors/{id}) → choose an offering to start booking

@MainActor
final class DoctorDetailViewModel: ObservableObject {
    @Published private(set) var state: Loadable<DoctorDetail> = .idle
    private let api: any APIClientProtocol
    private let router: Router
    private let id: String
    init(api: any APIClientProtocol, router: Router, id: String) { self.api = api; self.router = router; self.id = id }

    func load() async {
        state = .loading
        do { state = .loaded(try await api.send(API.Doctors.detail(id), as: DoctorDetail.self)) }
        catch { state = .failed((error as? LocalizedError)?.errorDescription ?? error.localizedDescription) }
    }
    /// For a video visit pick the offering with mode == "video".
    func book(_ offering: Offering, doctor: DoctorDetail) {
        router.push(.booking(doctorID: doctor.id, doctorName: doctor.displayName, offering: offering))
    }
}

struct DoctorDetailView: View {
    @StateObject var viewModel: DoctorDetailViewModel
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                StateView(state: viewModel.state, retry: { Task { await viewModel.load() } }) { d in
                    VStack(alignment: .leading, spacing: 16) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(d.displayName).font(.largeTitle1)
                            if let s = d.specialty?.name { Text(s).foregroundStyle(Theme.textSecondary) }
                            if let r = d.ratingDisplay { Text(r).font(.bodySecondary).foregroundStyle(Theme.primary) }
                        }
                        if let bio = d.bio, !bio.isEmpty { Text(bio).font(.bodySecondary).foregroundStyle(Theme.textPrimary) }
                        if !d.educationLines.isEmpty {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Education").font(.cardTitle)
                                ForEach(d.educationLines, id: \.self) { Text($0).font(.bodySecondary).foregroundStyle(Theme.textSecondary) }
                            }
                        }
                        if let clinic = d.clinicName { Label(clinic, systemImage: "building.2").font(.bodySecondary) }
                        SectionHeader(title: "Choose a visit")
                        ForEach(d.offerings ?? []) { o in
                            Button { viewModel.book(o, doctor: d) } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(o.label ?? (o.mode == "video" ? "Video consultation" : "In-clinic visit")).font(.cardTitle).foregroundStyle(Theme.textPrimary)
                                        if let m = o.durationMinutes { Text("\(m) min").font(.caption1).foregroundStyle(Theme.textSecondary) }
                                    }
                                    Spacer()
                                    Text(o.price?.display ?? "").font(.system(size: 16, weight: .bold)).foregroundStyle(Theme.textPrimary)
                                    Image(systemName: "chevron.right").foregroundStyle(Theme.textSecondary)
                                }
                                .padding(16).card()
                            }.buttonStyle(.plain)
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
