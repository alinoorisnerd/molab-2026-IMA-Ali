import SwiftUI

struct MarketplaceView: View {
    let user: User
    @State private var listings: [Listing] = []
    @State private var search = ""
    @State private var category = "All"
    @State private var showAssistant = false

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
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Welcome, \(user.name)")
                            .font(.largeTitle.bold())
                            .foregroundStyle(Color.brandGreen)
                        Text("A second life. A new beginning.")
                            .foregroundStyle(.black.opacity(0.7))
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
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible())], spacing: 14) {
                        ForEach(shown) { item in
                            NavigationLink(value: item) {
                                ListingCard(listing: item)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    if shown.isEmpty {
                        ContentUnavailableView("Nothing here yet", systemImage: "sofa", description: Text("New pieces show up after a notIKEA carpenter checks them."))
                    }
                }
                .padding()
            }
            .background(Color.brandCream)
            .navigationTitle("notIKEA")
            .navigationBarTitleDisplayMode(.inline)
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
            .task {
                while !Task.isCancelled {
                    await load()
                    try? await Task.sleep(for: .seconds(4))
                }
            }
            .onChange(of: user.housing) { Task { await load() } }
            .sensoryFeedback(.selection, trigger: category)
        }
    }

    func load() async {
        if let fresh: [Listing] = try? await API.request("/listings"), fresh != listings {
            listings = fresh
        }
    }
}

struct ListingCard: View {
    let listing: Listing

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            PieceImage(photo: listing.photo, category: listing.category)
                .frame(height: 140)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(alignment: .topLeading) {
                    if listing.isMine {
                        PillTag(text: "Yours", filled: true)
                            .padding(8)
                    }
                }
            Text(listing.title)
                .font(.subheadline.bold())
                .lineLimit(2)
                .foregroundStyle(Color.brandGreen)
            HStack {
                Text(listing.isFree ? "Free" : money(listing.price))
                    .font(.headline)
                    .foregroundStyle(.black)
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
                    .foregroundStyle(.black.opacity(0.6))
            }
        }
        .padding(10)
        .background(.white, in: RoundedRectangle(cornerRadius: 16))
    }
}

struct PieceImage: View {
    let photo: String?
    let category: String

    var fileImage: UIImage? {
        guard let photo, let url = URL(string: photo), url.isFileURL else { return nil }
        return UIImage(contentsOfFile: url.path)
    }

    var remoteURL: URL? {
        guard let photo, !photo.hasPrefix("asset:"), let url = API.url(photo), !url.isFileURL else { return nil }
        return url
    }

    var assetName: String? {
        if let photo, photo.hasPrefix("asset:") {
            return String(photo.dropFirst(6))
        }
        return artwork[category]
    }

    var body: some View {
        Color.brandSand
            .overlay {
                if let image = fileImage {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                } else if let remoteURL {
                    AsyncImage(url: remoteURL) { phase in
                        if let image = phase.image {
                            image
                                .resizable()
                                .scaledToFill()
                        } else {
                            ProgressView()
                        }
                    }
                } else if let assetName {
                    Image(assetName)
                        .resizable()
                        .scaledToFill()
                } else {
                    Image(systemName: icon(for: category))
                        .font(.system(size: 40))
                        .foregroundStyle(Color.brandGreen.opacity(0.6))
                }
            }
            .clipped()
    }
}
