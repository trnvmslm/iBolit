import Foundation

// Shapes follow the example responses in IOS_GUIDE.md. Decoded with `convertFromSnakeCase` (APIClient.send).

/// Text that the server may send as a plain string or as an object with a display field.
struct LenientText: Decodable, Hashable {
    let value: String?
    init(from decoder: Decoder) throws {
        let v = try decoder.singleValueContainer().decode(JSONValue.self)
        if let s = v.string { value = s; return }
        let keys = ["display", "displayName", "display_name", "short", "name", "title", "label", "text", "policy"]
        value = keys.lazy.compactMap { v[$0]?.string }.first
    }
}

/// `{"amount_minor": 1200000, "currency": "KZT", "display": "12,000 ₸"}` — show `display`.
struct Money: Decodable, Hashable {
    let display: String
    init(from decoder: Decoder) throws { display = try LenientText(from: decoder).value ?? "" }
}

struct Page<T: Decodable>: Decodable {
    let items: [T]
    let nextCursor: String?
}

struct UserProfile: Decodable, Hashable {
    let id: String?
    let role: String?
    let fullName: String?
    let firstName: String?
    let phone: String?
    let language: String?
    let timezone: String?
}

struct AuthResponse: Decodable {
    let access: String
    let refresh: String
    let user: UserProfile?
}

struct SpecialtyRef: Decodable, Hashable {
    let slug: String
    let name: String
    let blurb: String?
}

struct NextAvailable: Decodable, Hashable {
    let startsAt: String?
    let label: String?
    let offeringId: String?
    let mode: String?
}

struct DoctorCard: Decodable, Identifiable, Hashable {
    let id: String
    let displayName: String
    let specialty: SpecialtyRef?
    let rating: Double?
    let ratingDisplay: String?
    let fromPrice: Money?
    let nextAvailable: NextAvailable?
    let reviewCount: Int?
}

struct Offering: Decodable, Identifiable, Hashable {
    let id: String
    let mode: String?
    let label: String?
    let price: Money?
    let durationMinutes: Int?
}

struct DoctorDetail: Decodable {
    let id: String
    let displayName: String
    let specialty: SpecialtyRef?
    let ratingDisplay: String?
    let bio: String?
    let education: JSONValue?
    let clinic: JSONValue?
    let offerings: [Offering]?

    /// education may be a string, a list of strings or a list of objects: flatten to display lines.
    var educationLines: [String] {
        guard let e = education else { return [] }
        if let s = e.string { return [s] }
        return (e.array ?? []).compactMap { $0.string ?? $0.str("title", "degree", "name", "display") }
    }
    var clinicName: String? { clinic?.string ?? clinic?.str("name", "title", "display") }
}

struct WhenInfo: Decodable, Hashable {
    let date: String?
    let timeRange: String?
    let short: String?
    let relative: String?
}

struct JoinInfo: Decodable, Hashable {
    let available: Bool
    let opensAt: String?
    let closesAt: String?
    let hint: String?
}

struct ConsultationDoctor: Decodable, Hashable {
    let id: String?
    let displayName: String?
    let specialty: String?
}

struct ConsultationItem: Decodable, Identifiable, Hashable {
    let id: String
    let status: String?
    let bookingStatus: String?
    let service: String?
    let doctor: ConsultationDoctor?
    let mode: String?
    let subtitle: String?
    let startsAt: String?
    let when: WhenInfo?
    let join: JoinInfo?
    let threadId: String?
}

/// Home sections / emergency card. `GET /home` → sections.emergency, `GET /emergency` (public).
struct EmergencyInfo: Decodable, Hashable {
    let number: String?
    let dialUri: String?
    let title: String?
    let label: String?
    let callLabel: String?
    let banner: String?
    let body: String?
    let dialerNote: String?
}
