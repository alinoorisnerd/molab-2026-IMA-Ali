import SwiftUI
import MapKit

struct OrderMapView: View {
    let orderID: Int
    @State private var order: Order?
    @State private var camera: MapCameraPosition = .automatic
    @State private var errorText = ""

    var body: some View {
        Group {
            if let order {
                Map(position: $camera) {
                    Marker("Pickup", systemImage: "sofa.fill", coordinate: order.pickup.coordinate)
                        .tint(.orange)
                    if let workshop = order.workshopPoint {
                        Marker(order.workshop ?? "Workshop", systemImage: "hammer.fill", coordinate: workshop.coordinate)
                            .tint(.brown)
                    }
                    Marker("Home", systemImage: "house.fill", coordinate: order.home.coordinate)
                        .tint(Color.brandGreen)
                    MapPolyline(coordinates: route(order))
                        .stroke(Color.brandGreen.opacity(0.7), lineWidth: 4)
                    if let courier = order.courier {
                        Annotation("Courier", coordinate: courier.coordinate) {
                            Image(systemName: "box.truck.fill")
                                .font(.title3)
                                .foregroundStyle(.white)
                                .padding(8)
                                .background(Color.blue, in: Circle())
                                .shadow(radius: 3)
                        }
                    }
                }
                .safeAreaInset(edge: .bottom) {
                    OrderStatusCard(order: order, errorText: errorText) {
                        Task { await handover() }
                    }
                }
            } else if !errorText.isEmpty {
                ContentUnavailableView("Could not load this order", systemImage: "map", description: Text(errorText))
            } else {
                ProgressView()
            }
        }
        .navigationTitle(order?.title ?? "Order")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            while !Task.isCancelled {
                await load()
                try? await Task.sleep(for: .seconds(3))
            }
        }
        .sensoryFeedback(.success, trigger: order?.status == "delivered")
        .sensoryFeedback(.impact(weight: .light), trigger: order?.status)
    }

    func route(_ order: Order) -> [CLLocationCoordinate2D] {
        var points = [order.pickup.coordinate]
        if let workshop = order.workshopPoint {
            points.append(workshop.coordinate)
        }
        points.append(order.home.coordinate)
        return points
    }

    func load() async {
        do {
            order = try await API.request("/orders/\(orderID)")
            errorText = ""
        } catch {
            errorText = error.localizedDescription
        }
    }

    func handover() async {
        do {
            order = try await API.request("/orders/\(orderID)/handover", method: "POST")
        } catch {
            errorText = error.localizedDescription
        }
    }
}

struct OrderStatusCard: View {
    let order: Order
    let errorText: String
    var onHandover: () -> Void

    var steps: [String] {
        order.option == "restored"
            ? ["awaiting_pickup", "to_workshop", "repairing", "out_for_delivery", "delivered"]
            : ["awaiting_pickup", "out_for_delivery", "delivered"]
    }

    var body: some View {
        let current = steps.firstIndex(of: order.status) ?? 0
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(statusText[order.status] ?? order.status)
                    .font(.headline)
                Spacer()
                Text(order.total == 0 ? "Free" : money(order.total))
                    .font(.headline)
            }
            HStack(spacing: 4) {
                ForEach(steps.indices, id: \.self) { index in
                    Capsule()
                        .fill(index <= current ? Color.brandGreen : Color.brandSand)
                        .frame(height: 6)
                }
            }
            if order.option == "restored", let workshop = order.workshop {
                Text("Restored by \(workshop) for \(money(order.repairPrice))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            if order.role == "seller" && order.status == "awaiting_pickup" {
                Button("Hand it to the courier", action: onHandover)
                    .buttonStyle(BrandButton())
            }
            if !errorText.isEmpty {
                Text(errorText)
                    .font(.caption)
                    .foregroundStyle(.red)
            }
        }
        .foregroundStyle(Color.brandGreen)
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20))
        .padding()
    }
}
