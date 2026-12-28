import SwiftUI
import Combine

/// Single source of truth for navigation. ViewModels call it; views only render its state.
@MainActor
final class Router: ObservableObject {
    @Published private(set) var root: RootRoute = .launch
    @Published var selectedTab: AppTab = .home
    @Published var paths: [AppTab: [Route]] = Dictionary(uniqueKeysWithValues: AppTab.allCases.map { ($0, []) })
    @Published var sheet: SheetRoute?
    @Published var fullScreen: FullScreenRoute?
    @Published var alert: AlertItem?

    // MARK: Root
    func setRoot(_ root: RootRoute) {
        if root == .auth { resetAll() }
        self.root = root
    }

    // MARK: Stack
    func push(_ route: Route, on tab: AppTab? = nil) {
        let target = tab ?? selectedTab
        if let tab { selectedTab = tab }
        paths[target, default: []].append(route)
    }
    func pop(on tab: AppTab? = nil) {
        let target = tab ?? selectedTab
        guard !(paths[target] ?? []).isEmpty else { return }
        paths[target]?.removeLast()
    }
    func popToRoot(on tab: AppTab? = nil) { paths[tab ?? selectedTab] = [] }

    func binding(for tab: AppTab) -> Binding<[Route]> {
        Binding(get: { self.paths[tab] ?? [] }, set: { self.paths[tab] = $0 })
    }

    // MARK: Tabs
    func select(_ tab: AppTab) {
        if tab == selectedTab { popToRoot(on: tab) }   // re-tap resets stack
        selectedTab = tab
    }

    // MARK: Modal
    func present(_ sheet: SheetRoute) { self.sheet = sheet }
    func present(_ fullScreen: FullScreenRoute) { self.fullScreen = fullScreen }
    func dismissModal() { sheet = nil; fullScreen = nil }
    func show(error: Error) {
        alert = AlertItem(title: "Something went wrong", message: (error as? LocalizedError)?.errorDescription ?? error.localizedDescription)
    }

    // MARK: External
    /// Starts a phone call. iOS shows its own "Call …?" confirmation.
    /// Fails on devices without telephony (Simulator, Wi-Fi iPad): then an alert tells the user to dial manually.
    func call(number: String = AppConfig.emergencyNumber, dialURI: String? = nil) {
        let dialable = number.filter { $0.isNumber || $0 == "+" }
        // Only accept a server-provided tel: URI; anything else falls back to the number.
        let url = dialURI.flatMap { $0.hasPrefix("tel:") ? URL(string: $0) : nil } ?? URL(string: "tel:\(dialable)")
        guard let url else { return }
        UIApplication.shared.open(url) { [weak self] success in
            guard !success else { return }
            Task { @MainActor in
                self?.alert = AlertItem(title: "Can't place the call",
                                        message: "This device can't make phone calls. Dial \(dialable) from a phone.")
            }
        }
    }

    /// After a successful booking: leave the booking flow and show the new consultation.
    func showConsultation(_ id: String) {
        popToRoot(on: selectedTab)
        paths[.consultations] = [.consultation(id: id)]
        selectedTab = .consultations
    }

    func resetAll() {
        for tab in AppTab.allCases { paths[tab] = [] }
        selectedTab = .home
        sheet = nil; fullScreen = nil
    }
}
