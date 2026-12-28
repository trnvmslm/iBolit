import Foundation

// IOS_GUIDE §8. The assistant's reply is in `answer`; `message` only echoes the patient's text.
struct AIAction: Decodable, Hashable { let type: String?; let label: String?; let number: String? }
struct AIRedFlag: Decodable, Hashable { let id: String?; let label: String? }
struct AIDoctorBrief: Decodable, Hashable, Identifiable { let id: String; let displayName: String; let rating: Double? }

struct AIResult: Decodable, Hashable {
    let headline: String?
    let recommendedSpecialty: SpecialtyRef?
    let suggestedDoctors: [AIDoctorBrief]?
    let urgency: String?
    let redFlagWarning: String?
    let suggestedActions: [AIAction]?
    let disclaimer: String?
    let providerMode: String?

    /// Decide the screen state from `urgency` only: `red_flag_warning` is always present.
    var isEmergency: Bool { urgency == "emergency" }
}

struct AIMessageDTO: Decodable {
    let id: String?
    let role: String?
    let text: String?
    let result: AIResult?
    let timeLabel: String?
}
struct AIReplyDTO: Decodable { let message: AIMessageDTO?; let answer: AIMessageDTO }
struct AIConversationDTO: Decodable { let messages: [AIMessageDTO] }
struct AIStartDTO: Decodable {
    let id: String
    let greeting: JSONValue?
    var greetingText: String? { greeting?.string ?? greeting?.str("text", "message") }
}

struct ChatMessage: Identifiable, Hashable {
    let id: String
    let isUser: Bool
    let text: String
    let timeLabel: String
    var result: AIResult? = nil

    var author: String { isUser ? "You" : "iBolit AI" }

    init(id: String = UUID().uuidString, isUser: Bool, text: String, timeLabel: String? = nil, result: AIResult? = nil) {
        self.id = id; self.isUser = isUser; self.text = text; self.result = result
        self.timeLabel = timeLabel ?? Self.now()
    }
    init?(_ dto: AIMessageDTO) {
        guard let text = dto.text else { return nil }
        self.init(id: dto.id ?? UUID().uuidString, isUser: dto.role == "user", text: text, timeLabel: dto.timeLabel, result: dto.result)
    }
    private static func now() -> String {
        let f = DateFormatter(); f.dateFormat = "HH:mm"; return f.string(from: Date())
    }
}
