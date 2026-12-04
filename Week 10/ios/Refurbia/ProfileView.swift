import SwiftUI

struct ProfileView: View {
    let user: User
    var onUserChange: (User) -> Void
    var onLogout: () -> Void
    @AppStorage("seenOnboarding") private var seenOnboarding = true
    @AppStorage("demoMode") private var demoMode = false
    @State private var housing = "none"
    @State private var errorText = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(user.name)
                            .font(.title2.bold())
                        Text(user.email)
                            .foregroundStyle(.secondary)
                    }
                }
                Section {
                    Picker("My situation", selection: $housing) {
                        ForEach(housingOptions) { option in
                            Text(option.label).tag(option.value)
                        }
                    }
                    if user.eligibleForDonations {
                        Label("You can see donated furniture", systemImage: "gift.fill")
                            .foregroundStyle(Color.brandGreen)
                    }
                } header: {
                    Text("Shelter support")
                } footer: {
                    Text("Families living in, leaving or who just left a shelter can get donated pieces for free.")
                }
                if demoMode {
                    Section("Demo mode") {
                        Text("You are using sample data on this phone. Leave the demo to sign up with the real server.")
                            .font(.footnote)
                    }
                } else {
                    Section("Server") {
                        ServerAddressField()
                    }
                }
                Section {
                    Button("Show the welcome cards again") { seenOnboarding = false }
                    Button(demoMode ? "Leave the demo" : "Log out", role: .destructive) { onLogout() }
                }
                if !errorText.isEmpty {
                    Text(errorText)
                        .foregroundStyle(.red)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.brandCream)
            .navigationTitle("Profile")
            .onAppear { housing = user.housing }
            .onChange(of: housing) { Task { await save() } }
        }
    }

    func save() async {
        guard housing != user.housing else { return }
        do {
            let updated: User = try await API.request("/me", method: "PATCH", body: ["housing": housing])
            onUserChange(updated)
            errorText = ""
        } catch {
            errorText = error.localizedDescription
        }
    }
}
