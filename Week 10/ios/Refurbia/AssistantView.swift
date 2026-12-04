import SwiftUI

struct ChatMessage: Identifiable {
    let id = UUID()
    let fromUser: Bool
    let text: String
    var listings: [Listing] = []
}

struct AssistantView: View {
    let user: User
    @Environment(\.dismiss) private var dismiss
    @State private var messages = [ChatMessage(fromUser: false, text: "Hi! Tell me what you need, like \"a small desk under $150\" or \"a cozy sofa for my first apartment\".")]
    @State private var input = ""
    @State private var thinking = false

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 12) {
                        ForEach(messages) { message in
                            MessageBubble(message: message)
                                .id(message.id)
                        }
                        if thinking {
                            ProgressView()
                                .padding()
                        }
                    }
                    .padding()
                }
                .onChange(of: messages.count) {
                    if let last = messages.last {
                        withAnimation { proxy.scrollTo(last.id, anchor: .top) }
                    }
                }
            }
            .background(Color.brandCream)
            .safeAreaInset(edge: .bottom) {
                HStack {
                    TextField("What are you looking for?", text: $input, axis: .vertical)
                        .textFieldStyle(.roundedBorder)
                        .lineLimit(1...4)
                    Button {
                        Task { await send() }
                    } label: {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.title)
                    }
                    .disabled(input.trimmingCharacters(in: .whitespaces).isEmpty || thinking)
                }
                .padding()
                .background(.bar)
            }
            .navigationTitle("Refurbia assistant")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .navigationDestination(for: Listing.self) { item in
                ListingDetailView(listing: item, user: user)
            }
            .sensoryFeedback(.impact(weight: .light), trigger: messages.count)
        }
    }

    func send() async {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        input = ""
        messages.append(ChatMessage(fromUser: true, text: text))
        thinking = true
        do {
            let answer: AssistantResponse = try await API.request("/assistant", method: "POST", body: ["message": text])
            messages.append(ChatMessage(fromUser: false, text: answer.reply, listings: answer.listings))
        } catch {
            messages.append(ChatMessage(fromUser: false, text: error.localizedDescription))
        }
        thinking = false
    }
}

struct MessageBubble: View {
    let message: ChatMessage

    var body: some View {
        VStack(alignment: message.fromUser ? .trailing : .leading, spacing: 8) {
            HStack {
                if message.fromUser { Spacer(minLength: 40) }
                Text(message.text)
                    .padding(12)
                    .background(message.fromUser ? Color.brandGreen : Color.white, in: RoundedRectangle(cornerRadius: 16))
                    .foregroundStyle(message.fromUser ? Color.brandCream : Color.brandGreen)
                if !message.fromUser { Spacer(minLength: 40) }
            }
            if !message.listings.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(message.listings) { item in
                            NavigationLink(value: item) {
                                ListingCard(listing: item)
                                    .frame(width: 170)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }
}
