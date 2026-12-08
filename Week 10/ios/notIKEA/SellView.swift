import SwiftUI

struct SellView: View {
    @State private var listings: [Listing] = []
    @State private var showNew = false
    @State private var errorText = ""

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Button {
                        showNew = true
                    } label: {
                        Label("Scan and sell a piece", systemImage: "viewfinder")
                            .font(.headline)
                    }
                }
                Section("Your pieces") {
                    if listings.isEmpty {
                        Text("Nothing yet. Scan a piece to start.")
                            .foregroundStyle(.secondary)
                    }
                    ForEach(listings) { item in
                        SellerRow(listing: item)
                    }
                    .onDelete { offsets in
                        Task { await delete(offsets) }
                    }
                }
                if !errorText.isEmpty {
                    Text(errorText)
                        .foregroundStyle(.red)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.brandCream)
            .navigationTitle("Sell")
            .sheet(isPresented: $showNew, onDismiss: { Task { await load() } }) {
                NewListingView()
            }
            .refreshable { await load() }
            .task { await load() }
        }
    }

    func load() async {
        do {
            listings = try await API.request("/listings/mine")
            errorText = ""
        } catch {
            errorText = error.localizedDescription
        }
    }

    func delete(_ offsets: IndexSet) async {
        for index in offsets {
            do {
                let _: OKResponse = try await API.request("/listings/\(listings[index].id)", method: "DELETE")
            } catch {
                errorText = error.localizedDescription
            }
        }
        await load()
    }
}

struct SellerRow: View {
    let listing: Listing

    var status: String {
        switch listing.status {
        case "awaiting_quote": return "Waiting for \(listing.assignedWorkshop ?? "a carpenter") to check it"
        case "listed": return "Live in the marketplace"
        case "sold": return "Sold"
        default: return listing.status
        }
    }

    var body: some View {
        HStack(spacing: 12) {
            PieceImage(photo: listing.photo, category: listing.category)
                .frame(width: 64, height: 64)
                .clipShape(RoundedRectangle(cornerRadius: 10))
            VStack(alignment: .leading, spacing: 4) {
                Text(listing.title)
                    .font(.headline)
                Text(status)
                    .font(.caption)
                    .foregroundStyle(listing.status == "listed" ? Color.brandGreen : .secondary)
                if let quote = listing.quote {
                    Text("Repair quote \(money(quote.repairPrice)) from \(quote.workshop)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            Text(listing.isFree ? "Donated" : money(listing.price))
                .font(.subheadline.bold())
        }
    }
}
