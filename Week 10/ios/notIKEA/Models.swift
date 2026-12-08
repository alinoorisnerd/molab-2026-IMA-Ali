import Foundation
import CoreLocation

struct User: Codable {
    let id: Int
    var name: String
    let email: String
    let role: String
    var housing: String
    let lat: Double?
    let lng: Double?
    var eligibleForDonations: Bool
}

struct AuthResponse: Codable {
    let token: String
    let user: User
}

struct Quote: Codable, Hashable {
    let id: Int
    let repairPrice: Double
    let grade: String
    let notes: String
    let days: Int
    let carpenterName: String
    let workshop: String
    let distanceKm: Double
}

struct Listing: Codable, Identifiable, Hashable {
    let id: Int
    let title: String
    let description: String
    let category: String
    let condition: String
    let price: Double
    let isFree: Bool
    let photo: String?
    let model: String?
    var status: String
    let lat: Double
    let lng: Double
    let sellerName: String
    let isMine: Bool
    let assignedWorkshop: String?
    var quote: Quote?
}

struct Point: Codable, Hashable {
    let lat: Double
    let lng: Double

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: lat, longitude: lng)
    }
}

struct Order: Codable, Identifiable, Hashable {
    let id: Int
    let listingId: Int
    let title: String
    let photo: String?
    let option: String
    let itemPrice: Double
    let repairPrice: Double
    let total: Double
    let status: String
    let role: String
    let sellerName: String
    let buyerName: String
    let workshop: String?
    let pickup: Point
    let workshopPoint: Point?
    let home: Point
    let courier: Point?
}

struct OKResponse: Codable {
    let ok: Bool
}

struct AssistantResponse: Codable {
    let reply: String
    let listings: [Listing]
}
