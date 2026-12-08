import SwiftUI

struct MainTabView: View {
    let user: User
    var onUserChange: (User) -> Void
    var onLogout: () -> Void
    @State private var tab = 0

    var body: some View {
        TabView(selection: $tab) {
            MarketplaceView(user: user)
                .tabItem { Label("Shop", systemImage: "bag") }
                .tag(0)
            SellView()
                .tabItem { Label("Sell", systemImage: "plus.viewfinder") }
                .tag(1)
            OrdersView()
                .tabItem { Label("Orders", systemImage: "shippingbox") }
                .tag(2)
            ProfileView(user: user, onUserChange: onUserChange, onLogout: onLogout)
                .tabItem { Label("Profile", systemImage: "person") }
                .tag(3)
        }
        .sensoryFeedback(.selection, trigger: tab)
    }
}
