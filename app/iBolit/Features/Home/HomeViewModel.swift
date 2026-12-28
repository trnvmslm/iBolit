import SwiftUI
import Combine

@MainActor
final class HomeViewModel: ObservableObject {
    @Published private(set) var state: Loadable<HomeContent> = .idle
    private let service: HomeService
    private let router: Router

    init(service: HomeService, router: Router) { self.service = service; self.router = router }

    var emergencyNumber: String { state.value?.emergency?.number ?? AppConfig.emergencyNumber }

    var dateLine: String {
        if let label = state.value?.greeting?.dateLabel { return label.uppercased() }
        let f = DateFormatter(); f.locale = Locale(identifier: "en_US"); f.dateFormat = "EEEE, d MMMM"
        return f.string(from: Date()).uppercased()
    }
    var headline: String {
        if let text = state.value?.greeting?.text, !text.isEmpty { return text }
        let greeting: String
        switch Calendar.current.component(.hour, from: Date()) {
        case 5..<12: greeting = "Good morning"
        case 12..<18: greeting = "Good afternoon"
        default: greeting = "Good evening"
        }
        if let name = state.value?.greeting?.firstName, !name.isEmpty { return "\(greeting), \(name)" }
        return greeting
    }

    func load() async {
        if state.value == nil { state = .loading }
        do { state = .loaded(try await service.load()) }
        catch { state = .failed((error as? LocalizedError)?.errorDescription ?? error.localizedDescription) }
    }

    // MARK: Navigation intents
    func askAI() { router.push(.aiChat(conversationID: nil)) }
    /// Dials straight away; iOS itself asks the user to confirm the call.
    func emergency() { router.call(number: emergencyNumber, dialURI: state.value?.emergency?.dialUri) }
    func videoCall() { router.select(.consultations) }
    func bookConsultation() { router.push(.doctors(specialty: nil)) }
    func openAppointment(_ c: ConsultationItem) { router.push(.consultation(id: c.id)) }
    func openDoctor(_ d: DoctorCard) { router.push(.doctor(id: d.id)) }
}
