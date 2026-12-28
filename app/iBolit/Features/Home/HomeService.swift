import Foundation

// GET /home → {"sections": {"<name>": {"status": "ok", "data": …}}}. Show only sections with status == "ok".
struct HomeSection<T: Decodable>: Decodable {
    let status: String
    let data: T?
    private enum CodingKeys: String, CodingKey { case status, data }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        status = (try? c.decode(String.self, forKey: .status)) ?? "error"
        data = try? c.decodeIfPresent(T.self, forKey: .data)   // one broken section must not break the screen
    }
    var okData: T? { status == "ok" ? data : nil }
}

struct Greeting: Decodable, Hashable { let firstName: String?; let text: String?; let dateLabel: String? }

/// `recommended_doctors.data` is "doctor cards": accept either a bare array or {"items": [...]}.
struct DoctorList: Decodable {
    let items: [DoctorCard]
    init(from decoder: Decoder) throws {
        struct Wrapper: Decodable { let items: [DoctorCard] }
        let c = try decoder.singleValueContainer()
        if let a = try? c.decode([DoctorCard].self) { items = a } else { items = try c.decode(Wrapper.self).items }
    }
}

struct HomeResponse: Decodable {
    struct Sections: Decodable {
        let greeting: HomeSection<Greeting>?
        let emergency: HomeSection<EmergencyInfo>?
        let nextAppointment: HomeSection<ConsultationItem>?
        let recommendedDoctors: HomeSection<DoctorList>?
        let aiPrompt: HomeSection<JSONValue>?
    }
    let sections: Sections
}

struct HomeContent {
    var greeting: Greeting?
    var emergency: EmergencyInfo?
    var nextAppointment: ConsultationItem?
    var doctors: [DoctorCard]
    var aiTitle: String?
    var aiHint: String?
}

struct HomeService {
    let api: any APIClientProtocol

    func load() async throws -> HomeContent {
        let s = try await api.send(API.home, as: HomeResponse.self).sections
        return HomeContent(
            greeting: s.greeting?.okData,
            emergency: s.emergency?.okData,
            nextAppointment: s.nextAppointment?.okData,
            doctors: s.recommendedDoctors?.okData?.items ?? [],
            aiTitle: s.aiPrompt?.okData?.str("title", "headline"),
            aiHint: s.aiPrompt?.okData?.str("hint", "subtitle", "text", "placeholder"))
    }
}
