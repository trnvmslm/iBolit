import Foundation

struct AIChatService {
    let api: any APIClientProtocol

    struct Started { let id: String; let messages: [ChatMessage] }

    /// POST ai/conversations (no body) → id + greeting, shown as the first assistant message.
    func start() async throws -> Started {
        let dto = try await api.send(API.AI.start, as: AIStartDTO.self)
        let messages = dto.greetingText.map { [ChatMessage(isUser: false, text: $0)] } ?? []
        return Started(id: dto.id, messages: messages)
    }

    func load(_ id: String) async throws -> [ChatMessage] {
        try await api.send(API.AI.conversation(id), as: AIConversationDTO.self).messages.compactMap(ChatMessage.init)
    }

    func send(_ text: String, in id: String) async throws -> ChatMessage {
        let dto = try await api.send(API.AI.send(conversationID: id, text: text), as: AIReplyDTO.self)
        guard let reply = ChatMessage(dto.answer) else { throw APIError.decoding(URLError(.cannotParseResponse)) }
        return reply
    }
}
