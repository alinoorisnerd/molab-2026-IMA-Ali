import SwiftUI

struct OrdersView: View {
    @State private var orders: [Order] = []
    @State private var errorText = ""

    var body: some View {
        NavigationStack {
            List {
                if orders.isEmpty {
                    ContentUnavailableView("No orders yet", systemImage: "shippingbox", description: Text("Pieces you buy or sell show up here."))
                }
                ForEach(orders) { order in
                    NavigationLink(value: order) {
                        OrderRow(order: order)
                    }
                }
                if !errorText.isEmpty {
                    Text(errorText)
                        .foregroundStyle(.red)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.brandCream)
            .navigationTitle("Orders")
            .navigationDestination(for: Order.self) { order in
                OrderMapView(orderID: order.id)
            }
            .task {
                while !Task.isCancelled {
                    await load()
                    try? await Task.sleep(for: .seconds(5))
                }
            }
        }
    }

    func load() async {
        do {
            orders = try await API.request("/orders")
            errorText = ""
        } catch {
            errorText = error.localizedDescription
        }
    }
}

struct OrderRow: View {
    let order: Order

    var body: some View {
        HStack(spacing: 12) {
            PieceImage(photo: order.photo, category: "Other")
                .frame(width: 56, height: 56)
                .clipShape(RoundedRectangle(cornerRadius: 10))
            VStack(alignment: .leading, spacing: 4) {
                Text(order.title)
                    .font(.headline)
                Text(order.role == "seller" ? "You sold this to \(order.buyerName)" : "You bought this\(order.option == "restored" ? ", restored" : "")")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(statusText[order.status] ?? order.status)
                    .font(.caption.bold())
                    .foregroundStyle(Color.brandGreen)
            }
            Spacer()
            Text(order.total == 0 ? "Free" : money(order.total))
                .font(.subheadline.bold())
        }
    }
}
