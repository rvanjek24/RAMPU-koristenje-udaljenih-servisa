import Foundation

enum APIError: LocalizedError {
    case invalidURL
    case noConnection
    case badStatus(Int)
    case cityNotFound
    case invalidJSON

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            "Neispravna adresa servisa."
        case .noConnection:
            "Nema veze sa serverom. Provjeri internetsku vezu."
        case .badStatus(let code):
            "Servis je vratio grešku (HTTP status \(code))."
        case .cityNotFound:
            "Grad nije pronađen."
        case .invalidJSON:
            "Podaci sa servisa nisu u očekivanom obliku."
        }
    }
}
