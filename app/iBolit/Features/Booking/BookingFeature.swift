import SwiftUI
import Combine

// MARK: Models (IOS_GUIDE §9)
struct AvailabilityDay: Decodable, Identifiable, Hashable {
    let date: String
    let weekday: String?
    let day: Int?
    let hasAvailability: Bool
    let availableCount: Int?
    var id: String { date }
}
struct AvailabilityDays: Decodable { let monthLabel: String?; let days: [AvailabilityDay] }

struct Slot: Decodable, Identifiable, Hashable {
    let startsAt: String
    let endsAt: String?
    let label: String
    var id: String { startsAt }
}
struct DayPart: Decodable, Identifiable, Hashable { let key: String; let label: String; let slots: [Slot]; var id: String { key } }
struct SlotsResponse: Decodable { let dayParts: [DayPart] }

/// 201 from POST bookings/hold. doctor / when / total / cancellation are read leniently (string or object).
struct HoldResponse: Decodable {
    let id: String
    let status: String?
    let doctor: LenientText?
    let when: LenientText?
    let total: LenientText?
    let holdExpiresAt: String?
    let cancellation: LenientText?
}
struct ConfirmResponse: Decodable { let status: String?; let consultationId: String? }

// MARK: ViewModel
@MainActor
final class BookingViewModel: ObservableObject {
    enum Phase { case choose, confirm }

    @Published private(set) var days: Loadable<AvailabilityDays> = .idle
    @Published private(set) var dayParts: Loadable<[DayPart]> = .idle
    @Published private(set) var selectedDate: String?
    @Published var selectedSlot: Slot?
    @Published private(set) var hold: HoldResponse?
    @Published private(set) var phase: Phase = .choose
    @Published private(set) var isWorking = false

    let doctorName: String
    let offering: Offering
    private let doctorID: String
    private let api: any APIClientProtocol
    private let router: Router
    /// One key per confirm attempt; reused when retrying after a network failure so the payment isn't charged twice.
    private var idempotencyKey = UUID().uuidString

    init(api: any APIClientProtocol, router: Router, doctorID: String, doctorName: String, offering: Offering) {
        self.api = api; self.router = router; self.doctorID = doctorID; self.doctorName = doctorName; self.offering = offering
    }

    func loadDays() async {
        days = .loading
        do {
            let result = try await api.send(API.Booking.days(providerID: doctorID, offeringID: offering.id), as: AvailabilityDays.self)
            days = .loaded(result)
            if let first = result.days.first(where: { $0.hasAvailability }) { await select(date: first.date) }
        } catch { days = .failed((error as? LocalizedError)?.errorDescription ?? error.localizedDescription) }
    }

    func select(date: String) async {
        selectedDate = date; selectedSlot = nil
        dayParts = .loading
        do {
            let r = try await api.send(API.Booking.slots(providerID: doctorID, offeringID: offering.id, date: date), as: SlotsResponse.self)
            dayParts = .loaded(r.dayParts)
        } catch { dayParts = .failed((error as? LocalizedError)?.errorDescription ?? error.localizedDescription) }
    }

    /// Step 3: reserve the slot for 10 minutes.
    func holdSelectedSlot() async {
        guard let slot = selectedSlot else { return }
        isWorking = true; defer { isWorking = false }
        do {
            hold = try await api.send(API.Booking.hold(offeringID: offering.id, startsAt: slot.startsAt), as: HoldResponse.self)
            idempotencyKey = UUID().uuidString
            phase = .confirm
        } catch { await handle(error) }
    }

    /// Step 4: confirm and "pay" (fake payment, token "demo").
    func confirm() async {
        guard let hold else { return }
        isWorking = true; defer { isWorking = false }
        do {
            let r = try await api.send(API.Booking.confirm(id: hold.id, idempotencyKey: idempotencyKey), as: ConfirmResponse.self)
            if let id = r.consultationId { router.showConsultation(id) } else { router.popToRoot() }
        } catch { await handle(error) }
    }

    func backToChoose() { phase = .choose; hold = nil }

    private func handle(_ error: Error) async {
        switch (error as? APIError)?.code {
        case "slot_unavailable", "hold_expired":
            phase = .choose; hold = nil; selectedSlot = nil
            router.show(error: error)
            if let d = selectedDate { await select(date: d) }       // refresh the list of times
        case "patient_overlap":
            phase = .choose; hold = nil
            router.show(error: error)
        case "payment_declined":
            idempotencyKey = UUID().uuidString                      // a declined attempt must not be replayed
            router.show(error: error)
        default:
            router.show(error: error)
        }
    }
}

// MARK: View
struct BookingView: View {
    @StateObject var viewModel: BookingViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(viewModel.doctorName).font(.largeTitle1)
                    Text("\(viewModel.offering.label ?? "Visit") · \(viewModel.offering.price?.display ?? "")").foregroundStyle(Theme.textSecondary)
                }
                switch viewModel.phase {
                case .choose: chooseSection
                case .confirm: confirmSection
                }
            }.padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .task { await viewModel.loadDays() }
    }

    private var chooseSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            StateView(state: viewModel.days, retry: { Task { await viewModel.loadDays() } }) { result in
                VStack(alignment: .leading, spacing: 12) {
                    if let m = result.monthLabel { SectionHeader(title: m) }
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(result.days) { d in
                                Button { Task { await viewModel.select(date: d.date) } } label: {
                                    VStack(spacing: 4) {
                                        Text(d.weekday ?? "").font(.caption1)
                                        Text(d.day.map(String.init) ?? "").font(.system(size: 18, weight: .bold))
                                    }
                                    .frame(width: 54, height: 64)
                                    .foregroundStyle(viewModel.selectedDate == d.date ? .white : (d.hasAvailability ? Theme.textPrimary : Theme.textSecondary.opacity(0.5)))
                                    .background(viewModel.selectedDate == d.date ? Theme.primary : .white, in: RoundedRectangle(cornerRadius: 14))
                                }
                                .disabled(!d.hasAvailability)
                            }
                        }
                    }
                }
            }
            if viewModel.selectedDate != nil {
                StateView(state: viewModel.dayParts, retry: { if let d = viewModel.selectedDate { Task { await viewModel.select(date: d) } } }) { parts in
                    VStack(alignment: .leading, spacing: 14) {
                        if parts.isEmpty { Text("No times for this day").foregroundStyle(Theme.textSecondary) }
                        ForEach(parts) { part in
                            VStack(alignment: .leading, spacing: 8) {
                                Text(part.label).font(.cardTitle)
                                LazyVGrid(columns: [GridItem(.adaptive(minimum: 76), spacing: 8)], spacing: 8) {
                                    ForEach(part.slots) { slot in
                                        let selected = viewModel.selectedSlot == slot
                                        Button { viewModel.selectedSlot = slot } label: {
                                            Text(slot.label).font(.system(size: 15, weight: .semibold))
                                                .frame(maxWidth: .infinity, minHeight: 40)
                                                .foregroundStyle(selected ? .white : Theme.textPrimary)
                                                .background(selected ? Theme.primary : .white, in: RoundedRectangle(cornerRadius: 12))
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
            PrimaryButton(title: "Continue", isLoading: viewModel.isWorking) { Task { await viewModel.holdSelectedSlot() } }
                .disabled(viewModel.selectedSlot == nil)
        }
    }

    private var confirmSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let h = viewModel.hold {
                VStack(alignment: .leading, spacing: 8) {
                    row("Doctor", h.doctor?.value ?? viewModel.doctorName)
                    row("When", h.when?.value ?? viewModel.selectedSlot?.label ?? "")
                    row("Total", h.total?.value ?? viewModel.offering.price?.display ?? "")
                    if let p = h.cancellation?.value { Text(p).font(.caption1).foregroundStyle(Theme.textSecondary) }
                    Text("This time is reserved for 10 minutes.").font(.caption1).foregroundStyle(Theme.textSecondary)
                }
                .padding(16).frame(maxWidth: .infinity, alignment: .leading).card()
            }
            PrimaryButton(title: "Confirm and pay", isLoading: viewModel.isWorking) { Task { await viewModel.confirm() } }
            Button("Choose another time") { viewModel.backToChoose() }.frame(maxWidth: .infinity)
        }
    }

    private func row(_ title: String, _ value: String) -> some View {
        HStack(alignment: .top) {
            Text(title).foregroundStyle(Theme.textSecondary)
            Spacer()
            Text(value).font(.system(size: 15, weight: .semibold)).multilineTextAlignment(.trailing)
        }
    }
}
