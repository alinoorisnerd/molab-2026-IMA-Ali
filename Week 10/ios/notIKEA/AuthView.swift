import SwiftUI

struct AuthView: View {
    var onSignedIn: (User) -> Void
    @State private var signingUp = false
    @State private var name = ""
    @State private var email = ""
    @State private var password = ""
    @State private var housing = "none"
    @State private var loading = false
    @State private var errorText = ""

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Image("Logo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 230)
                    .padding(.top, 50)
                Text("A Second Life. A New Beginning.")
                    .font(.headline)
                    .foregroundStyle(Color.brandGreen)
                Picker("", selection: $signingUp) {
                    Text("Log in").tag(false)
                    Text("Sign up").tag(true)
                }
                .pickerStyle(.segmented)
                VStack(spacing: 12) {
                    if signingUp {
                        TextField("Your name", text: $name)
                            .textContentType(.name)
                            .fieldBox()
                    }
                    TextField("Email", text: $email)
                        .keyboardType(.emailAddress)
                        .textContentType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .fieldBox()
                    SecureField("Password (at least 6 characters)", text: $password)
                        .textContentType(signingUp ? .newPassword : .password)
                        .fieldBox()
                    if signingUp {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text("My situation")
                                    .font(.subheadline.bold())
                                    .foregroundStyle(.black)
                                Spacer()
                                Picker("My situation", selection: $housing) {
                                    ForEach(housingOptions) { option in
                                        Text(option.label).tag(option.value)
                                    }
                                }
                                .pickerStyle(.menu)
                            }
                            Text("Families living in, leaving or who just left a shelter can get donated pieces for free.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .fieldBox()
                    }
                }
                if !errorText.isEmpty {
                    Text(errorText)
                        .font(.subheadline)
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                }
                Button {
                    Task { await submit() }
                } label: {
                    if loading {
                        ProgressView()
                            .tint(Color.brandCream)
                    } else {
                        Text(signingUp ? "Create account" : "Log in")
                    }
                }
                .buttonStyle(BrandButton())
                .disabled(loading)
            }
            .padding(24)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Color.brandCream.ignoresSafeArea())
        .animation(.easeInOut, value: signingUp)
        .sensoryFeedback(.selection, trigger: signingUp)
        .sensoryFeedback(.error, trigger: errorText)
    }

    func submit() async {
        errorText = ""
        loading = true
        defer { loading = false }
        var body: [String: Any] = [
            "email": email.trimmingCharacters(in: .whitespacesAndNewlines),
            "password": password
        ]
        if signingUp {
            body["name"] = name.trimmingCharacters(in: .whitespacesAndNewlines)
            body["housing"] = housing
        }
        do {
            let auth: AuthResponse = try await API.request(signingUp ? "/auth/signup" : "/auth/login", method: "POST", body: body)
            API.token = auth.token
            onSignedIn(auth.user)
        } catch {
            errorText = error.localizedDescription
        }
    }
}

extension View {
    func fieldBox() -> some View {
        padding(14)
            .foregroundStyle(.black)
            .background(.white, in: RoundedRectangle(cornerRadius: 14))
    }
}
