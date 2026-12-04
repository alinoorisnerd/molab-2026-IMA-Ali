import SwiftUI

struct OnboardingCard {
    let icon: String
    let title: String
    let text: String
}

let onboardingCards = [
    OnboardingCard(icon: "logo", title: "A Second Life.\nA New Beginning.", text: "Refurbia makes quality, restored and pre-loved furniture easy to get for anyone creating a new home."),
    OnboardingCard(icon: "arrow.left.arrow.right.circle.fill", title: "One move-out, another move-in", text: "One person's move-out can become another person's move-in. Sell what you no longer need, and someone new makes it part of their home."),
    OnboardingCard(icon: "arrow.triangle.2.circlepath", title: "Renewal", text: "We believe good things deserve another chance. We give quality furniture a second life through reuse, repair and restoration."),
    OnboardingCard(icon: "house.fill", title: "Belonging", text: "Everyone deserves a place to call home. We make furnishing a space more accessible, helping people feel comfortable and connected."),
    OnboardingCard(icon: "person.3.fill", title: "Connection", text: "We believe in the power of passing things on. We bring together people, furniture, local makers and communities."),
    OnboardingCard(icon: "leaf.fill", title: "Regeneration", text: "Business should leave things better than it found them. We support local carpenters and apprentices, and donate pieces to families moving out of shelters."),
    OnboardingCard(icon: "hammer.fill", title: "Our mission", text: "To give quality furniture a second life while making it easier and more affordable to create a home you love, supporting local craftsmanship and stronger communities along the way.")
]

struct OnboardingView: View {
    var onFinish: () -> Void
    @State private var page = 0

    var isLast: Bool { page == onboardingCards.count - 1 }

    var body: some View {
        ZStack {
            Color.brandCream.ignoresSafeArea()
            VStack {
                HStack {
                    Spacer()
                    Button("Skip") { onFinish() }
                        .foregroundStyle(Color.brandGreen)
                }
                .padding(.horizontal, 24)
                TabView(selection: $page) {
                    ForEach(onboardingCards.indices, id: \.self) { index in
                        OnboardingCardView(card: onboardingCards[index])
                            .padding(.horizontal, 24)
                            .padding(.bottom, 48)
                            .tag(index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .always))
                .indexViewStyle(.page(backgroundDisplayMode: .always))
                Button(isLast ? "Get started" : "Next") {
                    if isLast {
                        onFinish()
                    } else {
                        withAnimation { page += 1 }
                    }
                }
                .buttonStyle(BrandButton())
                .padding(.horizontal, 24)
                .padding(.bottom)
            }
        }
        .sensoryFeedback(.selection, trigger: page)
    }
}

struct OnboardingCardView: View {
    let card: OnboardingCard

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            if card.icon == "logo" {
                Image("Logo")
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: 260)
            } else {
                Image(systemName: card.icon)
                    .font(.system(size: 56))
                    .foregroundStyle(Color.brandCream)
                    .frame(width: 120, height: 120)
                    .background(Color.brandGreen, in: Circle())
            }
            Text(card.title)
                .font(.title.bold())
                .multilineTextAlignment(.center)
                .foregroundStyle(Color.brandGreen)
            Text(card.text)
                .font(.body)
                .multilineTextAlignment(.center)
                .foregroundStyle(Color.brandGreen.opacity(0.8))
            Spacer()
        }
        .padding(28)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.white, in: RoundedRectangle(cornerRadius: 28))
        .shadow(color: .black.opacity(0.06), radius: 12, y: 6)
    }
}
