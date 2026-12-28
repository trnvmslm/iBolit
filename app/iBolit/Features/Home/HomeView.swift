import SwiftUI

struct HomeView: View {
    @StateObject var viewModel: HomeViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                BrandHeader(showAvatar: true, initials: viewModel.state.value?.greeting?.firstName?.prefix(1).uppercased() ?? "")
                VStack(alignment: .leading, spacing: 4) {
                    Text(viewModel.dateLine).font(.caption1).foregroundStyle(Theme.textSecondary)
                    Text(viewModel.headline).font(.largeTitle1).foregroundStyle(Theme.textPrimary)
                    Text("A little care goes a long way.").foregroundStyle(Theme.textSecondary)
                }
                aiCard
                PrimaryButton(title: "Emergency \(viewModel.emergencyNumber)", systemImage: "phone.fill", fill: Theme.emergency, action: viewModel.emergency)
                quickActions
                StateView(state: viewModel.state, retry: { Task { await viewModel.load() } }) { content in
                    VStack(alignment: .leading, spacing: 20) {
                        if let next = content.nextAppointment { appointmentSection(next) }
                        if !content.doctors.isEmpty { doctorsSection(content.doctors) }
                    }
                }
            }
            .padding(.horizontal, 16).padding(.bottom, 24)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationBarHidden(true)
        .task { await viewModel.load() }
        .refreshable { await viewModel.load() }
    }

    private var aiCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("YOUR AI HEALTH ASSISTANT", systemImage: "sparkles").font(.caption1).foregroundStyle(Theme.primary)
                Spacer()
                Image(systemName: "heart.text.square").foregroundStyle(Theme.primary)
            }
            Text(viewModel.state.value?.aiTitle ?? "What's bothering you?").font(.largeTitle1).foregroundStyle(Theme.textPrimary)
            Text(viewModel.state.value?.aiHint ?? "Describe your symptoms and AI will help you find the right specialist.")
                .font(.bodySecondary).foregroundStyle(Theme.textSecondary)
            PrimaryButton(title: "Ask iBolit AI", systemImage: "sparkles", action: viewModel.askAI)
        }
        .padding(18)
        .background(LinearGradient(colors: [Theme.mint, Theme.mintStrong.opacity(0.7)], startPoint: .topLeading, endPoint: .bottomTrailing),
                    in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    /// Chat with a doctor and anonymous questions are out of scope (IOS_GUIDE §14–15), so only two actions remain.
    private var quickActions: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "How can we help?")
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible())], spacing: 12) {
                tile("Video Call", "video", viewModel.videoCall)
                tile("Book Consultation", "calendar.badge.plus", viewModel.bookConsultation)
            }
        }
    }

    private func tile(_ title: String, _ icon: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 16) {
                Image(systemName: icon).foregroundStyle(Theme.primary)
                Text(title).font(.system(size: 15, weight: .semibold)).foregroundStyle(Theme.textPrimary).multilineTextAlignment(.leading)
            }
            .frame(maxWidth: .infinity, minHeight: 84, alignment: .topLeading).padding(16).card()
        }.buttonStyle(.plain)
    }

    private func appointmentSection(_ c: ConsultationItem) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Next appointment")
            Button { viewModel.openAppointment(c) } label: { ConsultationCard(item: c) }.buttonStyle(.plain)
        }
    }

    private func doctorsSection(_ doctors: [DoctorCard]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Recommended doctors")
            ForEach(doctors) { d in
                Button { viewModel.openDoctor(d) } label: { DoctorRowView(doctor: d) }.buttonStyle(.plain)
            }
        }
    }
}
