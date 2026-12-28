import Foundation

struct Problem: Decodable {
    struct FieldError: Decodable { let field: String?; let message: String?; let code: String? }
    let type: String?
    let title: String?
    let status: Int?
    let code: String?
    let detail: String?
    let errors: [FieldError]?
}

enum APIError: LocalizedError {
    case invalidURL
    case transport(Error)
    case unauthorized
    case problem(Problem, status: Int)
    case http(status: Int)
    case decoding(Error)

    /// Machine-readable `code` from the problem+json body (see IOS_GUIDE §6).
    var code: String? { if case .problem(let p, _) = self { return p.code } else { return nil } }

    var errorDescription: String? {
        switch self {
        case .invalidURL: return "Invalid URL."
        case .transport(let e): return e.localizedDescription
        case .unauthorized: return "Your session has expired. Please sign in again."
        case .http(let s): return "Server error (\(s))."
        case .decoding: return "Unexpected server response."
        case .problem(let p, _):
            switch p.code {
            case "payment_declined": return "Payment declined. Please try again."
            case "slot_unavailable": return "This time has just been taken. Please pick another."
            case "patient_overlap": return "You already have an appointment at this time."
            case "hold_expired": return "The reservation has expired. Please choose a time again."
            case "video_window_closed": return "The call isn't open yet or has already closed."
            case "rate_limited": return "Too many requests. Please wait a minute."
            default:
                if let fields = p.errors, !fields.isEmpty {
                    return fields.map { f in [f.field, f.message].compactMap { $0 }.joined(separator: ": ") }.joined(separator: "\n")
                }
                return p.title ?? p.detail ?? "Request failed."
            }
        }
    }
}
