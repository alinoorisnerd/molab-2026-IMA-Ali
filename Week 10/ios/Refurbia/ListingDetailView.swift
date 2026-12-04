import SwiftUI
import QuickLook

struct ListingDetailView: View {
    let listing: Listing
    let user: User
    @Environment(\.dismiss) private var dismiss
    @State private var arURL: URL?
    @State private var loadingModel = false
    @State private var showDemoAR = false
    @State private var showBuy = false
    @State private var placed = false
    @State private var showDone = false
    @State private var errorText = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                PieceImage(photo: listing.photo, category: listing.category)
                    .frame(height: 280)
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                HStack {
                    PillTag(text: listing.category)
                    PillTag(text: listing.condition)
                    if listing.isFree {
                        PillTag(text: "Donated", filled: true)
                    }
                }
                Text(listing.title)
                    .font(.title.bold())
                    .foregroundStyle(Color.brandGreen)
                Text(listing.isFree ? "Free for families moving out of shelters" : money(listing.price))
                    .font(.title2.bold())
                if !listing.description.isEmpty {
                    Text(listing.description)
                }
                Text("From \(listing.sellerName)")
                    .foregroundStyle(.secondary)
                if let quote = listing.quote {
                    QuoteBox(quote: quote, restoredPrice: listing.price + quote.repairPrice)
                }
                if let model = listing.model {
                    Button {
                        if model.hasPrefix("demo") {
                            showDemoAR = true
                        } else if let remote = API.url(model) {
                            Task { await openAR(remote) }
                        }
                    } label: {
                        if loadingModel {
                            ProgressView()
                        } else {
                            Label("See it in your room", systemImage: "arkit")
                        }
                    }
                    .buttonStyle(OutlineButton())
                    .disabled(loadingModel)
                }
                if !errorText.isEmpty {
                    Text(errorText)
                        .foregroundStyle(.red)
                }
                if !listing.isMine {
                    Button("Buy this piece") { showBuy = true }
                        .buttonStyle(BrandButton())
                }
            }
            .padding()
        }
        .background(Color.brandCream)
        .navigationBarTitleDisplayMode(.inline)
        .quickLookPreview($arURL)
        .fullScreenCover(isPresented: $showDemoAR) {
            DemoARView(category: listing.category)
        }
        .sheet(isPresented: $showBuy, onDismiss: { if placed { showDone = true } }) {
            PurchaseSheet(listing: listing, placed: $placed)
        }
        .alert("Order placed!", isPresented: $showDone) {
            Button("OK") { dismiss() }
        } message: {
            Text("You can follow it on the map in the Orders tab.")
        }
        .sensoryFeedback(.impact, trigger: showBuy)
    }

    func openAR(_ remote: URL) async {
        loadingModel = true
        do {
            arURL = try await API.downloadModel(remote)
        } catch {
            errorText = "Could not load the 3D model."
        }
        loadingModel = false
    }
}

struct QuoteBox: View {
    let quote: Quote
    let restoredPrice: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Checked by \(quote.workshop)", systemImage: "hammer.fill")
                .font(.headline)
            Text("\(quote.carpenterName) is \(String(format: "%.1f", quote.distanceKm)) km from this piece. Grade \(quote.grade), ready in \(quote.days) day\(quote.days == 1 ? "" : "s").")
                .font(.subheadline)
            if !quote.notes.isEmpty {
                Text("Repair plan: \(quote.notes)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Text("Restored price: \(money(restoredPrice))")
                .font(.subheadline.bold())
        }
        .foregroundStyle(Color.brandGreen)
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.white, in: RoundedRectangle(cornerRadius: 16))
    }
}
