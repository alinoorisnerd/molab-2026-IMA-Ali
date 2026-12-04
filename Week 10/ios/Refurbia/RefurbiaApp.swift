import SwiftUI

@main
struct RefurbiaApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}

struct RootView: View {
    @AppStorage("seenOnboarding") private var seenOnboarding = false
    @AppStorage("token") private var token = ""
    @AppStorage("demoMode") private var demoMode = false
    @State private var user: User?
    @State private var failed = false

    var body: some View {
        Group {
            if !seenOnboarding {
                OnboardingView { seenOnboarding = true }
            } else if token.isEmpty {
                AuthView()
            } else if let user {
                MainTabView(user: user, onUserChange: { self.user = $0 }, onLogout: logout)
            } else if failed {
                VStack(spacing: 16) {
                    ContentUnavailableView("Can't reach Refurbia", systemImage: "wifi.slash", description: Text("Check that the server is running and the address below is right."))
                    ServerAddressField()
                    Button("Try again") { failed = false }
                        .buttonStyle(BrandButton())
                    Button("Log out", role: .destructive) { logout() }
                }
                .padding(24)
                .background(Color.brandCream.ignoresSafeArea())
            } else {
                ProgressView()
                    .task { await loadUser() }
            }
        }
        .tint(.brandGreen)
        .onChange(of: token) { user = nil }
    }

    func loadUser() async {
        do {
            user = try await API.request("/me")
        } catch let error as APIError where error.message == "Please log in again." {
            token = ""
        } catch {
            failed = true
        }
    }

    func logout() {
        demoMode = false
        token = ""
        user = nil
        failed = false
    }
}
