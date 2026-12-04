import SwiftUI

struct AuthView: View {
    @AppStorage("token") private var token = ""
    @AppStorage("demoMode") private var demoMode = false
    @State private var isSignup = true
    @State private var name = ""
    @State private var email = ""
    @State private var password = ""
    @State private var housing = "none"
    @State private var codeSentTo: String?
    @State private var code = ""
    @State private var loading = false
    @State private var errorText = ""
    @State private var errorCount = 0
    @State private var success = false

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Image("Logo")
                    .resizable()
                    .scaledToFit()
                    .frame(height: 64)
                    .padding(.top, 40)
                Text("A Second Life. A New Beginning.")
                    .foregroundStyle(.secondary)
                if let codeSentTo {
                    codeSection(codeSentTo)
                } else {
                    formSection
                    VStack(spacing: 4) {
                        Button("Skip for now") { startDemo() }
                            .font(.headline)
                            .foregroundStyle(Color.brandGreen)
                        Text("Explore with sample furniture. No account or server needed.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                if !errorText.isEmpty {
                    Text(errorText)
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                }
                ServerAddressField()
                    .padding(.top, 24)
            }
            .padding(24)
        }
        .background(Color.brandCream.ignoresSafeArea())
        .sensoryFeedback(.success, trigger: success)
        .sensoryFeedback(.error, trigger: errorCount)
    }

    var formSection: some View {
        VStack(spacing: 14) {
            Picker("Mode", selection: $isSignup) {
                Text("Sign up").tag(true)
                Text("Log in").tag(false)
            }
            .pickerStyle(.segmented)
            if isSignup {
                TextField("Your name", text: $name)
                    .textContentType(.name)
            }
            TextField("Email", text: $email)
                .keyboardType(.emailAddress)
                .textContentType(.emailAddress)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            SecureField("Password (6 or more characters)", text: $password)
            if isSignup {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Are you moving out of a shelter?")
                        .font(.subheadline.bold())
                    Text("Families living in, leaving or who just left a shelter can get donated furniture for free.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Picker("Housing", selection: $housing) {
                        ForEach(housingOptions) { option in
                            Text(option.label).tag(option.value)
                        }
                    }
                    .pickerStyle(.menu)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            Button {
                Task { await sendCode() }
            } label: {
                if loading {
                    ProgressView().tint(.brandCream)
                } else {
                    Text(isSignup ? "Create account" : "Log in")
                }
            }
            .buttonStyle(BrandButton())
            .disabled(loading)
        }
        .textFieldStyle(.roundedBorder)
    }

    func codeSection(_ address: String) -> some View {
        VStack(spacing: 14) {
            Text("Enter the 6-digit code we emailed to \(address)")
                .multilineTextAlignment(.center)
            TextField("000000", text: $code)
                .keyboardType(.numberPad)
                .textContentType(.oneTimeCode)
                .font(.system(size: 32, weight: .bold, design: .monospaced))
                .multilineTextAlignment(.center)
                .textFieldStyle(.roundedBorder)
                .onChange(of: code) {
                    if code.count == 6 {
                        Task { await verify() }
                    }
                }
            Button("Verify") {
                Task { await verify() }
            }
            .buttonStyle(BrandButton())
            .disabled(code.count != 6 || loading)
            Button("Send a new code") {
                Task { await resend() }
            }
            Button("Use a different email") {
                codeSentTo = nil
                code = ""
            }
            .foregroundStyle(.secondary)
        }
    }

    func sendCode() async {
        loading = true
        errorText = ""
        let body: [String: Any] = isSignup
            ? ["name": name, "email": email, "password": password, "housing": housing]
            : ["email": email, "password": password]
        do {
            let _: OKResponse = try await API.request(isSignup ? "/auth/signup" : "/auth/login", method: "POST", body: body)
            codeSentTo = email.trimmingCharacters(in: .whitespaces).lowercased()
        } catch {
            show(error)
        }
        loading = false
    }

    func verify() async {
        guard let codeSentTo, !loading else { return }
        loading = true
        do {
            let response: AuthResponse = try await API.request("/auth/verify", method: "POST", body: ["email": codeSentTo, "code": code])
            success.toggle()
            token = response.token
        } catch {
            code = ""
            show(error)
        }
        loading = false
    }

    func resend() async {
        guard let codeSentTo else { return }
        do {
            let _: OKResponse = try await API.request("/auth/resend", method: "POST", body: ["email": codeSentTo])
            errorText = "A new code is on its way."
        } catch {
            show(error)
        }
    }

    func startDemo() {
        demoMode = true
        success.toggle()
        token = "demo"
    }

    func show(_ error: Error) {
        errorText = error.localizedDescription
        errorCount += 1
    }
}
