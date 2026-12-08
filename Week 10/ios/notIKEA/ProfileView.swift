import SwiftUI

struct ProfileView: View {
    let user: User
    var onUserChange: (User) -> Void
    var onLogout: () -> Void
    @State private var name = ""
    @State private var housing = "none"
    @State private var errorText = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Your account") {
                    TextField("Name", text: $name)
                        .submitLabel(.done)
                        .onSubmit { Task { await save() } }
                    Text(user.email)
                        .foregroundStyle(.secondary)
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
                Section("About notIKEA") {
                    Text("A Second Life. A New Beginning.")
                        .font(.headline)
                        .foregroundStyle(Color.brandGreen)
                    Text("Every piece you buy or sell pays a local workshop, trains new apprentices and helps a family leaving a shelter.")
                        .font(.subheadline)
                }
                if !errorText.isEmpty {
                    Text(errorText)
                        .foregroundStyle(.red)
                }
                Section {
                    Button("Log out", role: .destructive, action: onLogout)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.brandCream)
            .navigationTitle("Profile")
            .onAppear {
                name = user.name
                housing = user.housing
            }
            .onChange(of: housing) { Task { await save() } }
            .onDisappear { Task { await save() } }
        }
    }

    func save() async {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard housing != user.housing || (!cleanName.isEmpty && cleanName != user.name) else { return }
        do {
            let updated: User = try await API.request("/me", method: "PATCH", body: ["housing": housing, "name": cleanName])
            onUserChange(updated)
            errorText = ""
        } catch {
            errorText = error.localizedDescription
        }
    }
}
