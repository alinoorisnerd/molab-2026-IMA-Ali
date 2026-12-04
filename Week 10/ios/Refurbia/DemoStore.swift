import Foundation
import CoreLocation

struct DemoWorkshop {
    let name: String
    let carpenter: String
    let lat: Double
    let lng: Double
}

struct DemoOrder {
    let id: Int
    let listing: Listing
    let option: String
    let repairPrice: Double
    let workshop: DemoWorkshop?
    let role: String
    let buyerName: String
    let home: Point
    var handoverAt: Date?
}

@MainActor
final class DemoStore {
    static let shared = DemoStore()

    let workshops = [
        DemoWorkshop(name: "Red Hook Restoration", carpenter: "Rosa Alvarez", lat: 40.6775, lng: -74.0128),
        DemoWorkshop(name: "Greenpoint Woodworks", carpenter: "Sam Okafor", lat: 40.7302, lng: -73.9573),
        DemoWorkshop(name: "Lower East Side Upholstery", carpenter: "Lena Park", lat: 40.7187, lng: -73.9897)
    ]
    let home = Point(lat: 40.7295, lng: -73.9965)
    var user = User(id: 1, name: "Guest", email: "guest@refurbia.demo", role: "member", housing: "leaving_shelter", lat: 40.7295, lng: -73.9965, eligibleForDonations: true)
    var listings: [Listing] = []
    var orders: [DemoOrder] = []
    var quoteAt: [Int: Date] = [:]
    var buyAt: [Int: Date] = [:]
    var nextID = 100

    init() {
        add("Mid-century oak dresser", "Dresser", "Good", 180, "Six drawers, solid oak, small scratches on top.", 40.7265, -73.9815, 2, 95, "B", 4, "Refinish top, new drawer runners.")
        add("Grey three-seat sofa", "Sofa", "Worn", 250, "Comfy linen sofa, cushions a bit flat.", 40.6872, -73.9418, 0, 140, "C", 6, "Re-stuff cushions, steam clean, heat treat.")
        add("Pine dining table", "Table", "Good", 160, "Seats four, sturdy pine top.", 40.7081, -73.9571, 1, 60, "B", 3, "Re-glue joints, oil the top.")
        add("Walnut bookshelf", "Shelf", "Like new", 90, "Five shelves, 180 cm tall.", 40.7223, -73.9874, 2, 25, "A", 1, "Light polish only.")
        add("Standing desk", "Desk", "Good", 140, "Manual crank, 120 x 60 cm top.", 40.7178, -73.9443, 1, 35, "A", 2, "Tighten frame, clean crank.")
        add("Brass floor lamp", "Lighting", "Worn", 45, "Works well, shade has a small mark.", 40.6795, -73.9750, 0, 30, "B", 2, "New shade, rewire switch.")
        add("Green velvet armchair", "Chair", "Worn", 120, "Soft velvet, one arm is loose.", 40.6790, -74.0050, 0, 70, "B", 3, "Re-glue arm, steam clean.")
        add("Twin bed frame", "Bed", "Good", 0, "Sturdy wooden twin frame, slats included.", 40.6912, -73.9897, 0, 40, "B", 2, "Sand and seal, replace two slats.", free: true)
        add("Kitchen table for two", "Table", "Good", 0, "Small round table, good for a first apartment.", 40.7130, -73.9620, 1, 30, "B", 2, "Tighten legs, clean.", free: true)
    }

    private func add(_ title: String, _ category: String, _ condition: String, _ price: Double, _ text: String, _ lat: Double, _ lng: Double, _ shop: Int, _ repair: Double, _ grade: String, _ days: Int, _ notes: String, free: Bool = false) {
        let shopInfo = workshops[shop]
        let quote = Quote(id: nextID, repairPrice: repair, grade: grade, notes: notes, days: days, carpenterName: shopInfo.carpenter, workshop: shopInfo.name, distanceKm: distance(lat, lng, shopInfo.lat, shopInfo.lng))
        listings.append(Listing(id: nextID, title: title, description: text, category: category, condition: condition, price: price, isFree: free, photo: nil, model: "demo://model", status: "listed", lat: lat, lng: lng, sellerName: "Maya Chen", isMine: false, assignedWorkshop: shopInfo.name, quote: quote))
        nextID += 1
    }

    func distance(_ lat1: Double, _ lng1: Double, _ lat2: Double, _ lng2: Double) -> Double {
        let meters = CLLocation(latitude: lat1, longitude: lng1).distance(from: CLLocation(latitude: lat2, longitude: lng2))
        return (meters / 100).rounded() / 10
    }

    func nearest(_ lat: Double, _ lng: Double) -> DemoWorkshop {
        workshops.min { distance(lat, lng, $0.lat, $0.lng) < distance(lat, lng, $1.lat, $1.lng) } ?? workshops[0]
    }

    func workshop(named name: String?) -> DemoWorkshop? {
        workshops.first { $0.name == name }
    }

    func setStatus(_ id: Int, _ status: String) {
        if let index = listings.firstIndex(where: { $0.id == id }) {
            listings[index].status = status
        }
    }

    var visible: [Listing] {
        listings.filter { $0.status == "listed" && !$0.isMine && (!$0.isFree || user.eligibleForDonations) }
    }

    func refresh() {
        let now = Date()
        for (id, time) in quoteAt where now >= time {
            quoteAt[id] = nil
            guard let index = listings.firstIndex(where: { $0.id == id }) else { continue }
            let item = listings[index]
            let shopInfo = nearest(item.lat, item.lng)
            listings[index].quote = Quote(id: id, repairPrice: max(25, (item.price * 0.4).rounded()), grade: "B", notes: "Tighten the joints, clean and refinish.", days: 3, carpenterName: shopInfo.carpenter, workshop: shopInfo.name, distanceKm: distance(item.lat, item.lng, shopInfo.lat, shopInfo.lng))
            listings[index].status = "listed"
            buyAt[id] = now.addingTimeInterval(20)
        }
        for (id, time) in buyAt where now >= time {
            buyAt[id] = nil
            guard let item = listings.first(where: { $0.id == id && $0.status == "listed" }) else { continue }
            let restored = item.quote != nil
            orders.append(DemoOrder(
                id: nextID,
                listing: item,
                option: restored ? "restored" : "as_is",
                repairPrice: restored ? (item.quote?.repairPrice ?? 0) : 0,
                workshop: restored ? workshop(named: item.quote?.workshop) : nil,
                role: "seller",
                buyerName: item.isFree ? "A family leaving a shelter" : "Jordan Lee",
                home: Point(lat: 40.6930, lng: -73.9650),
                handoverAt: nil
            ))
            nextID += 1
            setStatus(id, "sold")
        }
    }

    func snapshot(_ order: DemoOrder) -> Order {
        let pickup = Point(lat: order.listing.lat, lng: order.listing.lng)
        let shopPoint = order.workshop.map { Point(lat: $0.lat, lng: $0.lng) }
        var status = "awaiting_pickup"
        var courier: Point?
        if let start = order.handoverAt, Date() >= start {
            let seconds = Date().timeIntervalSince(start)
            if let shopPoint {
                if seconds < 20 {
                    status = "to_workshop"
                    courier = mix(pickup, shopPoint, seconds / 20)
                } else if seconds < 28 {
                    status = "repairing"
                } else if seconds < 48 {
                    status = "out_for_delivery"
                    courier = mix(shopPoint, order.home, (seconds - 28) / 20)
                } else {
                    status = "delivered"
                }
            } else if seconds < 25 {
                status = "out_for_delivery"
                courier = mix(pickup, order.home, seconds / 25)
            } else {
                status = "delivered"
            }
        }
        return Order(
            id: order.id,
            listingId: order.listing.id,
            title: order.listing.title,
            photo: order.listing.photo,
            option: order.option,
            itemPrice: order.listing.price,
            repairPrice: order.repairPrice,
            total: order.listing.price + order.repairPrice,
            status: status,
            role: order.role,
            sellerName: order.listing.sellerName,
            buyerName: order.buyerName,
            workshop: order.workshop?.name,
            pickup: pickup,
            workshopPoint: shopPoint,
            home: order.home,
            courier: courier
        )
    }

    func mix(_ from: Point, _ to: Point, _ amount: Double) -> Point {
        Point(lat: from.lat + (to.lat - from.lat) * amount, lng: from.lng + (to.lng - from.lng) * amount)
    }

    func handle(_ path: String, method: String, body: [String: Any]?) throws -> Data {
        refresh()
        let encoder = JSONEncoder()
        let parts = path.split(separator: "/").map(String.init)
        if path == "/me" {
            if method == "PATCH", let housing = body?["housing"] as? String {
                user.housing = housing
                user.eligibleForDonations = housing != "none"
            }
            return try encoder.encode(user)
        }
        if path == "/listings" {
            return try encoder.encode(Array(visible.reversed()))
        }
        if path == "/listings/mine" {
            return try encoder.encode(Array(listings.filter { $0.isMine }.reversed()))
        }
        if parts.count == 2, parts[0] == "listings", method == "DELETE", let id = Int(parts[1]) {
            listings.removeAll { $0.id == id && $0.status != "sold" }
            return try encoder.encode(OKResponse(ok: true))
        }
        if path == "/orders" && method == "POST" {
            guard let id = body?["listingId"] as? Int, let item = visible.first(where: { $0.id == id }) else {
                throw APIError(message: "This piece is no longer available.")
            }
            let restored = (body?["option"] as? String) == "restored" && item.quote != nil
            let order = DemoOrder(
                id: nextID,
                listing: item,
                option: restored ? "restored" : "as_is",
                repairPrice: restored ? (item.quote?.repairPrice ?? 0) : 0,
                workshop: restored ? workshop(named: item.quote?.workshop) : nil,
                role: "buyer",
                buyerName: user.name,
                home: home,
                handoverAt: Date().addingTimeInterval(5)
            )
            nextID += 1
            orders.append(order)
            setStatus(id, "sold")
            return try encoder.encode(snapshot(order))
        }
        if path == "/orders" {
            return try encoder.encode(orders.reversed().map(snapshot))
        }
        if parts.count >= 2, parts[0] == "orders", let id = Int(parts[1]), let index = orders.firstIndex(where: { $0.id == id }) {
            if parts.count == 3 && parts[2] == "handover" {
                orders[index].handoverAt = Date()
            }
            return try encoder.encode(snapshot(orders[index]))
        }
        if path == "/assistant", let message = body?["message"] as? String {
            return try encoder.encode(search(message))
        }
        throw APIError(message: "This part is not available in demo mode.")
    }

    func addListing(fields: [String: String], photo: Data?, model: URL?) throws -> Listing {
        var photoPath: String?
        if let photo {
            let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".jpg")
            try photo.write(to: file)
            photoPath = file.absoluteString
        }
        let isFree = fields["isFree"] == "true"
        let spot = Point(lat: 40.7246, lng: -73.9840)
        let listing = Listing(
            id: nextID,
            title: fields["title"] ?? "My piece",
            description: fields["description"] ?? "",
            category: fields["category"] ?? "Other",
            condition: fields["condition"] ?? "Good",
            price: isFree ? 0 : (Double(fields["price"] ?? "") ?? 0),
            isFree: isFree,
            photo: photoPath,
            model: model?.absoluteString,
            status: "awaiting_quote",
            lat: spot.lat,
            lng: spot.lng,
            sellerName: user.name,
            isMine: true,
            assignedWorkshop: nearest(spot.lat, spot.lng).name,
            quote: nil
        )
        quoteAt[nextID] = Date().addingTimeInterval(6)
        nextID += 1
        listings.append(listing)
        return listing
    }

    func search(_ message: String) -> AssistantResponse {
        let synonyms = [
            "couch": "sofa", "sofas": "sofa", "loveseat": "sofa",
            "chairs": "chair", "armchair": "chair",
            "tables": "table", "dining": "table", "kitchen": "table",
            "desks": "desk", "office": "desk", "study": "desk",
            "beds": "bed", "mattress": "bed",
            "drawers": "dresser", "wardrobe": "dresser",
            "bookshelf": "shelf", "bookcase": "shelf", "books": "shelf", "shelves": "shelf",
            "lamp": "lighting", "lamps": "lighting", "light": "lighting",
            "wooden": "wood", "oak": "wood", "walnut": "wood", "pine": "wood",
            "donated": "free"
        ]
        let stop: Set<String> = ["a", "an", "the", "i", "me", "my", "for", "to", "of", "in", "with", "and", "or", "is", "want", "need", "looking", "something", "some", "any", "anything", "find", "show", "get", "like", "under", "below", "less", "than", "max", "budget", "around", "about", "furniture", "piece", "home", "new", "first", "apartment", "small", "big", "cozy", "nice", "cheap", "room"]
        let words = message.lowercased().components(separatedBy: CharacterSet.alphanumerics.inverted).filter { !$0.isEmpty }
        let cap = words.compactMap { Double($0) }.first ?? .infinity
        let topics = words.filter { Double($0) == nil && !stop.contains($0) }.map { synonyms[$0] ?? $0 }
        let pool = visible.filter { $0.price <= cap }
        let scored = pool.map { item -> (Listing, Int) in
            let text = "\(item.title) \(item.category) \(item.condition) \(item.description) \(item.isFree ? "free" : "")".lowercased()
            let itemWords = Set(text.components(separatedBy: CharacterSet.alphanumerics.inverted).map { synonyms[$0] ?? $0 })
            return (item, topics.filter { itemWords.contains($0) }.count)
        }
        let hits = topics.isEmpty ? pool : scored.filter { $0.1 > 0 }.sorted { $0.1 > $1.1 }.map { $0.0 }
        let reply: String
        if hits.isEmpty {
            reply = "I could not find a match yet. Try words like sofa, desk, lamp or a budget like under $150."
        } else if hits.count == 1 {
            reply = "I found one piece that fits. Tap it to see it in your room."
        } else {
            reply = "I found \(hits.count) pieces that fit. The best match is first."
        }
        return AssistantResponse(reply: reply, listings: Array(hits.prefix(8)))
    }
}
