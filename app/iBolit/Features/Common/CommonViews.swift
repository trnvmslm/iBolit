import SwiftUI
import Combine

struct ComingSoonView: View {
    let title: String
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: "hammer").font(.largeTitle).foregroundStyle(Theme.primary)
            Text(title).font(.cardTitle)
            Text("This screen has no design yet.").font(.bodySecondary).foregroundStyle(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity).background(Theme.background)
        .navigationTitle(title).navigationBarTitleDisplayMode(.inline)
    }
}

/// Video calls need a WebRTC library (IOS_GUIDE §11); until it is added this screen is a stub.
struct VideoCallPlaceholderView: View {
    let consultationID: String
    let router: Router
    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: "video.slash").font(.system(size: 40)).foregroundStyle(Theme.primary)
            Text("Video call isn't connected yet").font(.cardTitle)
            Text("Add the WebRTC package to enable calls.").font(.bodySecondary).foregroundStyle(Theme.textSecondary)
            Button("Close") { router.dismissModal() }.buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity).background(Theme.background)
    }
}

// MARK: Emergency 103 — GET /emergency (public, localized); the call itself never depends on the server.

@MainActor
final class EmergencyViewModel: ObservableObject {
    @Published private(set) var info: EmergencyInfo?
    private let api: any APIClientProtocol
    private let router: Router
    init(api: any APIClientProtocol, router: Router) { self.api = api; self.router = router }

    var number: String { info?.number ?? AppConfig.emergencyNumber }
    var title: String { info?.title ?? "Need an ambulance?" }
    var callLabel: String { info?.callLabel ?? "Call \(number)" }

    func load() async { info = try? await api.send(API.emergency, as: EmergencyInfo.self) }
    func call() { router.call(number: number, dialURI: info?.dialUri) }
    func close() { router.dismissModal() }
}

struct EmergencySheet: View {
    @StateObject var viewModel: EmergencyViewModel
    var body: some View {
        VStack(spacing: 18) {
            Image(systemName: "phone.arrow.up.right.fill").font(.system(size: 40)).foregroundStyle(Theme.emergency)
            Text(viewModel.title).font(.largeTitle1).multilineTextAlignment(.center)
            if let body = viewModel.info?.body {
                Text(body).multilineTextAlignment(.center).foregroundStyle(Theme.textSecondary)
            }
            PrimaryButton(title: viewModel.callLabel, systemImage: "phone.fill", fill: Theme.emergency, action: viewModel.call)
            if let note = viewModel.info?.dialerNote { Text(note).font(.caption1).foregroundStyle(Theme.textSecondary).multilineTextAlignment(.center) }
            Button("Close", action: viewModel.close)
        }
        .padding(24).presentationDetents([.medium])
        .task { await viewModel.load() }
    }
}
