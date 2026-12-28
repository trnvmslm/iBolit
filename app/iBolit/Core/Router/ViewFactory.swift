import SwiftUI
import Combine

/// Maps routes to concrete screens and wires their ViewModels. The only place that knows both.
@MainActor
struct ViewFactory {
    let container: AppContainer

    @ViewBuilder
    func rootView(for tab: AppTab) -> some View {
        switch tab {
        case .home: HomeView(viewModel: container.makeHomeViewModel())
        case .services: ServicesView(viewModel: container.makeServicesViewModel(), isRoot: true)
        case .consultations: ConsultationsView(viewModel: container.makeConsultationsViewModel())
        case .medCard: MedCardView(viewModel: container.makeMedCardViewModel())
        case .profile: ProfileView(viewModel: container.makeProfileViewModel())
        }
    }

    @ViewBuilder
    func view(for route: Route) -> some View {
        switch route {
        case .aiChat(let id): AIChatView(viewModel: container.makeAIChatViewModel(conversationID: id))
        case .services(let category): ServicesView(viewModel: container.makeServicesViewModel(category: category), isRoot: false)
        case .doctors(let specialty): DoctorsView(viewModel: container.makeDoctorsViewModel(specialty: specialty))
        case .doctor(let id): DoctorDetailView(viewModel: container.makeDoctorDetailViewModel(id: id))
        case .booking(let doctorID, let name, let offering):
            BookingView(viewModel: container.makeBookingViewModel(doctorID: doctorID, doctorName: name, offering: offering))
        case .consultation(let id): ConsultationDetailView(viewModel: container.makeConsultationDetailViewModel(id: id))
        case .labResult(let id, let title): LabResultView(viewModel: container.makeLabResultViewModel(id: id, title: title))
        }
    }

    @ViewBuilder
    func view(for sheet: SheetRoute) -> some View {
        switch sheet {
        case .emergency: EmergencySheet(viewModel: container.makeEmergencyViewModel())
        }
    }

    @ViewBuilder
    func view(for route: FullScreenRoute) -> some View {
        switch route {
        case .videoCall(let id): VideoCallPlaceholderView(consultationID: id, router: container.router)
        }
    }
}
