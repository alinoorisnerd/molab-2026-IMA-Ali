import SwiftUI

struct MarketplaceView: View {
    let user: User
    @AppStorage("demoMode") private var demoMode = false
    @State private var listings: [Listing] = []
    @State private var search = ""
    @State private var category = "All"
    @State private var showAssistant = false
    @State private var errorText = ""

    var shown: [Listing] {
        listings.filter { item in
            let matchesCategory = category == "All" || item.category == category
            let matchesSearch = search.isEmpty || item.title.localizedCaseInsensitiveContains(search) || item.description.localizedCaseInsensitiveContains(search)
            return matchesCategory && matchesSearch
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if demoMode {
                        Label("Demo mode: sample furniture, nothing here is real.", systemImage: "play.circle.fill")
                            .font(.caption.bold())
                            .foregroundStyle(Color.brandGreen)
                    }
                    if user.eligibleForDonations {
                        Label("Donated pieces are free for you. Look for the green Donated tag.", systemImage: "gift.fill")
                            .font(.subheadline)
                            .padding()
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.brandGreen, in: RoundedRectangle(cornerRadius: 14))
                            .foregroundStyle(Color.brandCream)
                    }
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack {
                            ForEach(["All"] + categories, id: \.self) { name in
                                Button(name) { category = name }
                                    .buttonStyle(ChipStyle(selected: category == name))
                            }
                        }
                    }
                    if !errorText.isEmpty {
                        Text(errorText)
                            .foregroundStyle(.red)
                    }
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible())], spacing: 14) {
                        ForEach(shown) { item in
                            NavigationLink(value: item) {
                                ListingCard(listing: item)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    if shown.isEmpty && errorText.isEmpty {
                        ContentUnavailableView("Nothing here yet", systemImage: "sofa", description: Text("New pieces show up after a Refurbia carpenter checks them."))
                    }
                }
                .padding()
            }
            .background(Color.brandCream)
            .navigationTitle("Refurbia")
            .searchable(text: $search, prompt: "Search sofas, desks, lamps")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showAssistant = true
                    } label: {
                        Label("Ask AI", systemImage: "sparkles")
                    }
                }
            }
            .navigationDestination(for: Listing.self) { item in
                ListingDetailView(listing: item, user: user)
            }
            .sheet(isPresented: $showAssistant) {
                AssistantView(user: user)
            }
            .refreshable { await load() }
            .onAppear { Task { await load() } }
            .onChange(of: user.housing) { Task { await load() } }
            .sensoryFeedback(.selection, trigger: category)
        }
    }

    func load() async {
        do {
            listings = try await API.request("/listings")
            errorText = ""
        } catch {
            errorText = error.localizedDescription
        }
    }
}

struct ListingCard: View {
    let listing: Listing

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            PieceImage(photo: listing.photo, category: listing.category)
                .frame(height: 130)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            Text(listing.title)
                .font(.subheadline.bold())
                .lineLimit(2)
                .foregroundStyle(Color.brandGreen)
            HStack {
                Text(listing.isFree ? "Free" : money(listing.price))
                    .font(.headline)
                Spacer()
                if listing.isFree {
                    PillTag(text: "Donated", filled: true)
                } else if listing.model != nil {
                    Image(systemName: "arkit")
                        .foregroundStyle(Color.brandGreen)
                }
            }
            if let quote = listing.quote {
                Text("Restored \(money(listing.price + quote.repairPrice))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(10)
        .background(.white, in: RoundedRectangle(cornerRadius: 16))
    }
}

struct PieceImage: View {
    let photo: String?
    let category: String

    var body: some View {
        ZStack {
            Color.brandSand
            if let url = API.url(photo) {
                AsyncImage(url: url) { image in
                    image.resizable().scaledToFill()
                } placeholder: {
                    ProgressView()
                }
            } else {
                Image(systemName: icon(for: category))
                    .font(.system(size: 40))
                    .foregroundStyle(Color.brandGreen.opacity(0.6))
            }
        }
        .clipped()
    }
}
