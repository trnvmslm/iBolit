import SwiftUI
import Combine

@MainActor
final class AIChatViewModel: ObservableObject {
    @Published private(set) var messages: [ChatMessage] = []
    @Published var input = ""
    @Published private(set) var isSending = false
    @Published private(set) var isStarting = false

    private let service: AIChatService
    private let router: Router
    private var conversationID: String?

    init(service: AIChatService, router: Router, conversationID: String?) {
        self.service = service; self.router = router; self.conversationID = conversationID
    }

    var canSend: Bool { !input.trimmingCharacters(in: .whitespaces).isEmpty && !isSending && conversationID != nil }

    /// Last red-flag text the server sent; shown as the static warning under the chat.
    var redFlagWarning: String {
        messages.last(where: { $0.result?.redFlagWarning != nil })?.result?.redFlagWarning
            ?? "Sudden severe headache, weakness or fainting? Call Emergency 103 now."
    }
    var disclaimer: String {
        messages.last(where: { $0.result?.disclaimer != nil })?.result?.disclaimer
            ?? "AI provides preliminary guidance and does not replace a medical professional."
    }

    func start() async {
        guard messages.isEmpty else { return }
        isStarting = true; defer { isStarting = false }
        do {
            if let id = conversationID { messages = try await service.load(id) }
            else {
                let started = try await service.start()
                conversationID = started.id; messages = started.messages
            }
        } catch { router.show(error: error) }
    }

    func send() async {
        guard canSend, let id = conversationID else { return }
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        input = ""; isSending = true; defer { isSending = false }
        messages.append(ChatMessage(isUser: true, text: text))
        do { messages.append(try await service.send(text, in: id)) }     // can take up to ~5 s
        catch { router.show(error: error) }
    }

    // MARK: Navigation intents
    func seeSpecialists(_ specialty: SpecialtyRef) { router.push(.doctors(specialty: specialty)) }
    func openDoctor(_ doctor: AIDoctorBrief) { router.push(.doctor(id: doctor.id)) }
    func callEmergency(_ action: AIAction? = nil) {
        router.call(number: action?.number ?? AppConfig.emergencyNumber)
    }
}
