import SwiftUI

struct PurchaseSheet: View {
    let listing: Listing
    @Binding var placed: Bool
    @Environment(\.dismiss) private var dismiss
    @State private var option = "as_is"
    @State private var location = LocationManager()
    @State private var loading = false
    @State private var errorText = ""

    var total: Double {
        option == "restored" ? listing.price + (listing.quote?.repairPrice ?? 0) : listing.price
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 14) {
                OptionCard(
                    title: "Buy as is",
                    subtitle: "Straight from \(listing.sellerName), just as it is.",
                    price: listing.price,
                    isSelected: option == "as_is"
                ) { option = "as_is" }
                if let quote = listing.quote {
                    OptionCard(
                        title: "Buy restored",
                        subtitle: "\(quote.workshop) fixes it first (\(quote.days) day\(quote.days == 1 ? "" : "s")). \(quote.notes)",
                        price: listing.price + quote.repairPrice,
                        isSelected: option == "restored"
                    ) { option = "restored" }
                }
                Label("We deliver to where you are now.", systemImage: "location.fill")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                if !errorText.isEmpty {
                    Text(errorText)
                        .font(.footnote)
                        .foregroundStyle(.red)
                }
                Spacer()
                Button {
                    Task { await placeOrder() }
                } label: {
                    if loading {
                        ProgressView().tint(.brandCream)
                    } else {
                        Text(total == 0 ? "Get it for free" : "Place order for \(money(total))")
                    }
                }
                .buttonStyle(BrandButton())
                .disabled(loading)
            }
            .padding()
            .background(Color.brandCream)
            .navigationTitle("How would you like it?")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .sensoryFeedback(.selection, trigger: option)
        .sensoryFeedback(.success, trigger: placed)
        .onAppear { location.request() }
    }

    func placeOrder() async {
        loading = true
        errorText = ""
        var payload: [String: Any] = ["listingId": listing.id, "option": option]
        if let spot = location.location?.coordinate {
            payload["lat"] = spot.latitude
            payload["lng"] = spot.longitude
        }
        do {
            let _: Order = try await API.request("/orders", method: "POST", body: payload)
            placed = true
            dismiss()
        } catch {
            errorText = error.localizedDescription
        }
        loading = false
    }
}

struct OptionCard: View {
    let title: String
    let subtitle: String
    let price: Double
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.headline)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                }
                Spacer()
                Text(price == 0 ? "Free" : money(price))
                    .font(.title3.bold())
            }
            .foregroundStyle(Color.brandGreen)
            .padding()
            .background(.white, in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(isSelected ? Color.brandGreen : Color.clear, lineWidth: 2))
        }
        .buttonStyle(.plain)
    }
}
