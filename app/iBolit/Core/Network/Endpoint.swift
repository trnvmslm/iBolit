import Foundation

enum HTTPMethod: String { case get = "GET", post = "POST", put = "PUT", patch = "PATCH", delete = "DELETE" }

struct Endpoint {
    var path: String
    var method: HTTPMethod = .get
    var query: [URLQueryItem] = []
    var body: (any Encodable)? = nil
    var requiresAuth: Bool = true
    var headers: [String: String] = [:]

    init(_ path: String, method: HTTPMethod = .get, query: [String: String?] = [:], body: (any Encodable)? = nil,
         requiresAuth: Bool = true, headers: [String: String] = [:]) {
        self.path = path
        self.method = method
        self.query = query.compactMap { k, v in v.map { URLQueryItem(name: k, value: $0) } }.sorted { $0.name < $1.name }
        self.body = body
        self.requiresAuth = requiresAuth
        self.headers = headers
    }
}

/// Typed catalogue of the endpoints the app uses. Paths and bodies follow IOS_GUIDE.md and the OpenAPI spec.
enum API {
    private static let v1 = "/api/v1"

    enum Auth {
        /// device_id / device_name are optional on login.
        static func login(phone: String, password: String, deviceID: String, deviceName: String) -> Endpoint {
            Endpoint("\(v1)/auth/login", method: .post,
                     body: ["phone": phone, "password": password, "device_id": deviceID, "device_name": deviceName],
                     requiresAuth: false)
        }
        /// Unknown fields are a 422, so exactly these four.
        static func signup(phone: String, password: String, fullName: String, acceptedTerms: Bool) -> Endpoint {
            struct Body: Encodable { let phone, password, full_name: String; let accepted_terms: Bool }
            return Endpoint("\(v1)/auth/signup", method: .post,
                            body: Body(phone: phone, password: password, full_name: fullName, accepted_terms: acceptedTerms),
                            requiresAuth: false)
        }
        static func refresh(_ token: String) -> Endpoint {
            Endpoint("\(v1)/auth/token/refresh", method: .post, body: ["refresh": token], requiresAuth: false)
        }
        static let logout = Endpoint("\(v1)/auth/logout", method: .post)
    }

    static let home = Endpoint("\(v1)/home")
    static let me = Endpoint("\(v1)/me")
    static let emergency = Endpoint("\(v1)/emergency", requiresAuth: false)

    enum MedCard {
        static let overview = Endpoint("\(v1)/medcard")
        static let visits = Endpoint("\(v1)/medcard/timeline", query: ["kind": "visits"])
        static func labResult(_ id: String) -> Endpoint { Endpoint("\(v1)/medcard/lab-results/\(id)") }
    }

    enum Services {
        static let categories = Endpoint("\(v1)/services/categories")
        static func list(query: String?, category: String?) -> Endpoint {
            Endpoint("\(v1)/services", query: ["q": query?.nilIfEmpty, "category": category])
        }
    }

    enum AI {
        static let start = Endpoint("\(v1)/ai/conversations", method: .post)
        static func conversation(_ id: String) -> Endpoint { Endpoint("\(v1)/ai/conversations/\(id)") }
        static func send(conversationID: String, text: String) -> Endpoint {
            Endpoint("\(v1)/ai/conversations/\(conversationID)/messages", method: .post, body: ["text": text])
        }
    }

    enum Consultations {
        static func list(tab: String, cursor: String? = nil) -> Endpoint {
            Endpoint("\(v1)/consultations", query: ["tab": tab, "limit": "20", "cursor": cursor])
        }
        static func detail(_ id: String) -> Endpoint { Endpoint("\(v1)/consultations/\(id)") }
    }

    enum Doctors {
        static func list(specialty: String?, cursor: String? = nil) -> Endpoint {
            Endpoint("\(v1)/doctors", query: ["specialty": specialty, "limit": "20", "cursor": cursor])
        }
        static func detail(_ id: String) -> Endpoint { Endpoint("\(v1)/doctors/\(id)") }
    }

    enum Booking {
        static func days(providerID: String, offeringID: String) -> Endpoint {
            Endpoint("\(v1)/providers/\(providerID)/availability/days", query: ["offering": offeringID])
        }
        static func slots(providerID: String, offeringID: String, date: String) -> Endpoint {
            Endpoint("\(v1)/providers/\(providerID)/availability/slots", query: ["offering": offeringID, "date": date])
        }
        static func hold(offeringID: String, startsAt: String) -> Endpoint {
            Endpoint("\(v1)/bookings/hold", method: .post, body: ["offering_id": offeringID, "starts_at": startsAt])
        }
        /// Reuse the same Idempotency-Key when retrying after a dropped connection.
        static func confirm(id: String, idempotencyKey: String, paymentToken: String = "demo") -> Endpoint {
            Endpoint("\(v1)/bookings/\(id)/confirm", method: .post, body: ["payment_token": paymentToken],
                     headers: ["Idempotency-Key": idempotencyKey])
        }
    }
}

extension String {
    var nilIfEmpty: String? { trimmingCharacters(in: .whitespaces).isEmpty ? nil : self }
}
