import SwiftUI
import UIKit
import Combine

/// Owns tokens and the login/signup/logout calls.
@MainActor
final class SessionManager: ObservableObject {
    private let api: any APIClientProtocol
    private let tokenStore: TokenStore
    init(api: any APIClientProtocol, tokenStore: TokenStore) { self.api = api; self.tokenStore = tokenStore }

    private var deviceID: String { UIDevice.current.identifierForVendor?.uuidString ?? "unknown" }
    private var deviceName: String { UIDevice.current.name }

    func login(phone: String, password: String) async throws {
        let r = try await api.send(API.Auth.login(phone: phone, password: password, deviceID: deviceID, deviceName: deviceName), as: AuthResponse.self)
        store(r)
    }

    func signup(phone: String, password: String, fullName: String, acceptedTerms: Bool) async throws {
        let r = try await api.send(API.Auth.signup(phone: phone, password: password, fullName: fullName, acceptedTerms: acceptedTerms), as: AuthResponse.self)
        store(r)
    }

    func logout() async {
        try? await api.run(API.Auth.logout)
        expire()
    }

    func expire() { tokenStore.clear() }

    private func store(_ r: AuthResponse) {
        tokenStore.accessToken = r.access
        tokenStore.refreshToken = r.refresh      // the old refresh token stops working after a refresh: always keep both
    }
}

@MainActor
final class AuthViewModel: ObservableObject {
    @Published var phone = "+7 "
    @Published var password = ""
    @Published var fullName = ""
    @Published var isSignup = false
    @Published var acceptedTerms = false
    @Published private(set) var isLoading = false
    @Published var errorMessage: String?

    private let session: SessionManager
    private let router: Router
    init(session: SessionManager, router: Router) { self.session = session; self.router = router }

    var canSubmit: Bool { phone.count > 6 && password.count > 3 && (!isSignup || (!fullName.isEmpty && acceptedTerms)) }

    func submit() async {
        isLoading = true; errorMessage = nil
        defer { isLoading = false }
        do {
            if isSignup { try await session.signup(phone: phone, password: password, fullName: fullName, acceptedTerms: acceptedTerms) }
            else { try await session.login(phone: phone, password: password) }
            router.setRoot(.main)
        } catch {
            if (error as? APIError)?.code == "authentication_failed" { errorMessage = "Invalid phone or password." }
            else { errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription }
        }
    }
}
