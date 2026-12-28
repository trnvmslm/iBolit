import SwiftUI
import Combine

/// Composition root: owns long-lived dependencies and builds ViewModels.
@MainActor
final class AppContainer: ObservableObject {
    let router = Router()
    let tokenStore: TokenStore
    let session: SessionManager
    let api: any APIClientProtocol

    init() {
        let store = KeychainTokenStore()
        self.tokenStore = store
        let api: any APIClientProtocol = APIClient(baseURL: AppConfig.baseURL, tokenStore: store)
        self.api = api
        self.session = SessionManager(api: api, tokenStore: store)
        let router = self.router
        let session = self.session
        Task { await api.setOnSessionExpired { await MainActor.run { session.expire(); router.setRoot(.auth) } } }
        router.setRoot(store.accessToken == nil ? .auth : .main)
    }

    // MARK: ViewModel factories
    func makeAuthViewModel() -> AuthViewModel { AuthViewModel(session: session, router: router) }
    func makeHomeViewModel() -> HomeViewModel { HomeViewModel(service: HomeService(api: api), router: router) }
    func makeServicesViewModel(category: ServiceCategory? = nil) -> ServicesViewModel {
        ServicesViewModel(service: ServicesService(api: api), router: router, category: category)
    }
    func makeAIChatViewModel(conversationID: String?) -> AIChatViewModel {
        AIChatViewModel(service: AIChatService(api: api), router: router, conversationID: conversationID)
    }
    func makeConsultationsViewModel() -> ConsultationsViewModel { ConsultationsViewModel(api: api, router: router) }
    func makeConsultationDetailViewModel(id: String) -> ConsultationDetailViewModel { ConsultationDetailViewModel(api: api, router: router, id: id) }
    func makeDoctorsViewModel(specialty: SpecialtyRef?) -> DoctorsViewModel { DoctorsViewModel(api: api, router: router, specialty: specialty) }
    func makeDoctorDetailViewModel(id: String) -> DoctorDetailViewModel { DoctorDetailViewModel(api: api, router: router, id: id) }
    func makeBookingViewModel(doctorID: String, doctorName: String, offering: Offering) -> BookingViewModel {
        BookingViewModel(api: api, router: router, doctorID: doctorID, doctorName: doctorName, offering: offering)
    }
    func makeMedCardViewModel() -> MedCardViewModel { MedCardViewModel(api: api, router: router) }
    func makeLabResultViewModel(id: String, title: String) -> LabResultViewModel { LabResultViewModel(api: api, id: id, title: title) }
    func makeProfileViewModel() -> ProfileViewModel { ProfileViewModel(api: api, session: session, router: router) }
    func makeEmergencyViewModel() -> EmergencyViewModel { EmergencyViewModel(api: api, router: router) }
}

enum AppConfig {
    /// Emergency medical services number (Kazakhstan). Kept in the app so the button works without the server.
    static let emergencyNumber = "103"

    /// Read from Info.plist `API_BASE_URL`; defaults to the Simulator's host machine.
    static var baseURL: URL {
        let raw = Bundle.main.object(forInfoDictionaryKey: "API_BASE_URL") as? String ?? "http://localhost:8000"
        return URL(string: raw) ?? URL(string: "http://localhost:8000")!
    }
}
