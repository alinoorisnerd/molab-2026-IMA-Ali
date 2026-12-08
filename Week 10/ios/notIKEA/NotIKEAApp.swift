import SwiftUI

@main
struct NotIKEAApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
                .preferredColorScheme(.light)
        }
    }
}

struct RootView: View {
    @State private var showSplash = true
    @State private var user: User?
    @State private var checked = false

    var body: some View {
        ZStack {
            if let user {
                MainTabView(user: user, onUserChange: { self.user = $0 }, onLogout: logout)
            } else if checked {
                AuthView { self.user = $0 }
            }
            if showSplash {
                SplashView()
                    .transition(.opacity)
                    .zIndex(1)
            }
        }
        .tint(.brandGreen)
        .task {
            let started = Date()
            if API.token != nil {
                user = try? await API.request("/me")
            }
            checked = true
            let left = 1.8 - Date().timeIntervalSince(started)
            if left > 0 {
                try? await Task.sleep(for: .seconds(left))
            }
            withAnimation(.easeOut(duration: 0.5)) { showSplash = false }
        }
        .onReceive(NotificationCenter.default.publisher(for: .loggedOut)) { _ in
            user = nil
        }
    }

    func logout() {
        API.token = nil
        user = nil
    }
}

struct SplashView: View {
    @State private var shown = false

    var body: some View {
        ZStack {
            Color.brandCream.ignoresSafeArea()
            VStack(spacing: 18) {
                Image("Logo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 230)
                    .scaleEffect(shown ? 1 : 0.85)
                Text("A Second Life. A New Beginning.")
                    .font(.headline)
                    .foregroundStyle(Color.brandGreen)
                    .opacity(shown ? 1 : 0)
                    .offset(y: shown ? 0 : 10)
            }
            .opacity(shown ? 1 : 0)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 1.1)) { shown = true }
        }
        .sensoryFeedback(.impact(weight: .light), trigger: shown)
    }
}
