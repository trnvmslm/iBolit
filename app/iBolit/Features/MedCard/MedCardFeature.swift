import SwiftUI
import Combine

// IOS_GUIDE §12. Each section is decoded independently so one unexpected shape doesn't blank the whole card.
struct Allergy: Decodable, Hashable { let substance: String?; let severity: String? }
struct Medication: Decodable, Hashable { let title: String?; let instructions: String? }
struct LabResultItem: Decodable, Hashable, Identifiable { let id: String?; let title: String?; let labName: String?
    var stableID: String { id ?? title ?? UUID().uuidString } }
struct Vaccination: Decodable, Hashable { let display: String? }
struct ChronicInfo: Decodable, Hashable { let display: String?; let items: [LenientText]? }
struct DocumentsInfo: Decodable, Hashable { let count: Int?; let display: String? }
struct PatientInfo: Decodable, Hashable { let fullName: String?; let display: String? }
struct Visit: Decodable, Hashable { let kind: String?; let dateLabel: String?; let title: String?; let subtitle: String?; let clinician: String? }

struct MedCardData: Decodable {
    var patient: PatientInfo?
    var bloodType: LenientText?
    var allergies: [Allergy] = []
    var chronicConditions: ChronicInfo?
    var currentMedications: [Medication] = []
    var diagnoses: [LenientText] = []
    var labResults: [LabResultItem] = []
    var vaccinations: [Vaccination] = []
    var documents: DocumentsInfo?

    private enum CodingKeys: String, CodingKey {
        case patient, bloodType, allergies, chronicConditions, currentMedications, diagnoses, labResults, vaccinations, documents
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        patient = try? c.decodeIfPresent(PatientInfo.self, forKey: .patient)
        bloodType = try? c.decodeIfPresent(LenientText.self, forKey: .bloodType)
        allergies = (try? c.decodeIfPresent([Allergy].self, forKey: .allergies)) ?? []
        chronicConditions = try? c.decodeIfPresent(ChronicInfo.self, forKey: .chronicConditions)
        currentMedications = (try? c.decodeIfPresent([Medication].self, forKey: .currentMedications)) ?? []
        diagnoses = (try? c.decodeIfPresent([LenientText].self, forKey: .diagnoses)) ?? []
        labResults = (try? c.decodeIfPresent([LabResultItem].self, forKey: .labResults)) ?? []
        vaccinations = (try? c.decodeIfPresent([Vaccination].self, forKey: .vaccinations)) ?? []
        documents = try? c.decodeIfPresent(DocumentsInfo.self, forKey: .documents)
    }
}

struct MedCardContent { let card: MedCardData; let visits: [Visit] }

@MainActor
final class MedCardViewModel: ObservableObject {
    @Published private(set) var state: Loadable<MedCardContent> = .idle
    private let api: any APIClientProtocol
    private let router: Router
    init(api: any APIClientProtocol, router: Router) { self.api = api; self.router = router }

    func load() async {
        if state.value == nil { state = .loading }
        do {
            let card = try await api.send(API.MedCard.overview, as: MedCardData.self)
            let visits = (try? await api.send(API.MedCard.visits, as: Page<Visit>.self).items) ?? []
            state = .loaded(MedCardContent(card: card, visits: visits))
        } catch { state = .failed((error as? LocalizedError)?.errorDescription ?? error.localizedDescription) }
    }
    func open(_ lab: LabResultItem) {
        guard let id = lab.id else { return }
        router.push(.labResult(id: id, title: lab.title ?? "Lab result"))
    }
}

struct MedCardView: View {
    @StateObject var viewModel: MedCardViewModel
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Medical Card").font(.largeTitle1)
                StateView(state: viewModel.state, retry: { Task { await viewModel.load() } }) { content in
                    let c = content.card
                    VStack(alignment: .leading, spacing: 14) {
                        if let p = c.patient { section("Patient", [p.fullName, p.display].compactMap { $0 }) }
                        if let b = c.bloodType?.value { section("Blood type", [b]) }
                        section("Allergies", c.allergies.map { [$0.substance, $0.severity].compactMap { $0 }.joined(separator: " · ") })
                        section("Chronic conditions", ([c.chronicConditions?.display].compactMap { $0 }) + (c.chronicConditions?.items ?? []).compactMap { $0.value })
                        section("Medications", c.currentMedications.map { [$0.title, $0.instructions].compactMap { $0 }.joined(separator: " — ") })
                        section("Diagnoses", c.diagnoses.compactMap { $0.value })
                        labSection(c.labResults)
                        section("Vaccinations", c.vaccinations.compactMap { $0.display })
                        if let d = c.documents?.display ?? c.documents?.count.map({ "\($0) documents" }) { section("Documents", [d]) }
                        section("Past visits", content.visits.map { [$0.dateLabel, $0.title, $0.clinician].compactMap { $0 }.joined(separator: " · ") })
                    }
                }
            }.padding(16)
        }
        .background(Theme.background.ignoresSafeArea()).navigationBarHidden(true)
        .onAppear { Task { await viewModel.load() } }
        .refreshable { await viewModel.load() }
    }

    @ViewBuilder
    private func section(_ title: String, _ lines: [String]) -> some View {
        if !lines.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                Text(title).font(.cardTitle)
                ForEach(Array(lines.enumerated()), id: \.offset) { _, l in Text(l).font(.bodySecondary).foregroundStyle(Theme.textSecondary) }
            }.frame(maxWidth: .infinity, alignment: .leading).padding(16).card()
        }
    }

    @ViewBuilder
    private func labSection(_ labs: [LabResultItem]) -> some View {
        if !labs.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text("Lab results").font(.cardTitle)
                ForEach(labs, id: \.stableID) { lab in
                    Button { viewModel.open(lab) } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(lab.title ?? "Lab result").font(.system(size: 15, weight: .semibold)).foregroundStyle(Theme.textPrimary)
                                if let n = lab.labName { Text(n).font(.caption1).foregroundStyle(Theme.textSecondary) }
                            }
                            Spacer()
                            if lab.id != nil { Image(systemName: "chevron.right").foregroundStyle(Theme.textSecondary) }
                        }
                    }.buttonStyle(.plain)
                }
            }.frame(maxWidth: .infinity, alignment: .leading).padding(16).card()
        }
    }
}

// MARK: - Lab result values: GET medcard/lab-results/{id} → values

struct LabValue: Decodable, Hashable {
    let analyte: String?
    let value: LenientText?
    let unit: String?
    let refLow: LenientText?
    let refHigh: LenientText?
    let flag: String?
}
struct LabDetail: Decodable { let values: [LabValue]? }

@MainActor
final class LabResultViewModel: ObservableObject {
    @Published private(set) var state: Loadable<[LabValue]> = .idle
    let title: String
    private let api: any APIClientProtocol, id: String
    init(api: any APIClientProtocol, id: String, title: String) { self.api = api; self.id = id; self.title = title }
    func load() async {
        state = .loading
        do { state = .loaded(try await api.send(API.MedCard.labResult(id), as: LabDetail.self).values ?? []) }
        catch { state = .failed((error as? LocalizedError)?.errorDescription ?? error.localizedDescription) }
    }
}

struct LabResultView: View {
    @StateObject var viewModel: LabResultViewModel
    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                StateView(state: viewModel.state, retry: { Task { await viewModel.load() } }) { values in
                    ForEach(values, id: \.self) { v in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(v.analyte ?? "").font(.cardTitle)
                                if let lo = v.refLow?.value, let hi = v.refHigh?.value {
                                    Text("Reference \(lo)–\(hi) \(v.unit ?? "")").font(.caption1).foregroundStyle(Theme.textSecondary)
                                }
                            }
                            Spacer()
                            Text("\(v.value?.value ?? "") \(v.unit ?? "")").font(.system(size: 16, weight: .bold))
                                .foregroundStyle(v.flag == nil || v.flag == "normal" ? Theme.textPrimary : Theme.emergency)
                        }.padding(16).card()
                    }
                }
            }.padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle(viewModel.title).navigationBarTitleDisplayMode(.inline)
        .task { await viewModel.load() }
    }
}
