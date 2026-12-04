import SwiftUI

extension Color {
    static let brandGreen = Color(red: 45 / 255, green: 68 / 255, blue: 55 / 255)
    static let brandCream = Color(red: 251 / 255, green: 245 / 255, blue: 231 / 255)
    static let brandSand = Color(red: 239 / 255, green: 229 / 255, blue: 207 / 255)
}

struct BrandButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .frame(maxWidth: .infinity)
            .padding()
            .background(Color.brandGreen.opacity(configuration.isPressed ? 0.8 : 1))
            .foregroundStyle(Color.brandCream)
            .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

struct OutlineButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .frame(maxWidth: .infinity)
            .padding()
            .foregroundStyle(Color.brandGreen)
            .background(Color.brandGreen.opacity(configuration.isPressed ? 0.1 : 0))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.brandGreen, lineWidth: 2))
    }
}

struct ChipStyle: ButtonStyle {
    var selected: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(selected ? Color.brandGreen : Color.brandSand)
            .foregroundStyle(selected ? Color.brandCream : Color.brandGreen)
            .clipShape(Capsule())
    }
}

struct PillTag: View {
    let text: String
    var filled = false

    var body: some View {
        Text(text)
            .font(.caption.bold())
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(filled ? Color.brandGreen : Color.brandSand)
            .foregroundStyle(filled ? Color.brandCream : Color.brandGreen)
            .clipShape(Capsule())
    }
}

struct ServerAddressField: View {
    @AppStorage("serverURL") private var serverURL = ""

    var body: some View {
        DisclosureGroup("Server address") {
            TextField("http://192.168.1.10:3000", text: $serverURL)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .keyboardType(.URL)
                .textFieldStyle(.roundedBorder)
            Text("Use the address the server prints when it starts. Leave empty for localhost.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .tint(.brandGreen)
    }
}

let categories = ["Sofa", "Chair", "Table", "Desk", "Bed", "Dresser", "Shelf", "Lighting", "Other"]

let conditions = ["Like new", "Good", "Worn", "Needs repair"]

struct HousingOption: Identifiable {
    let value: String
    let label: String
    var id: String { value }
}

let housingOptions = [
    HousingOption(value: "none", label: "None of these"),
    HousingOption(value: "shelter", label: "I live in a shelter"),
    HousingOption(value: "leaving_shelter", label: "I'm moving out of a shelter"),
    HousingOption(value: "left_shelter", label: "I just moved out of a shelter")
]

let statusText = [
    "awaiting_pickup": "Waiting for the seller",
    "to_workshop": "On the way to the workshop",
    "repairing": "Being restored",
    "out_for_delivery": "On the way to the buyer",
    "delivered": "Delivered"
]

func money(_ value: Double) -> String {
    "$" + String(Int(value.rounded()))
}

func icon(for category: String) -> String {
    switch category {
    case "Sofa": return "sofa.fill"
    case "Chair": return "chair.fill"
    case "Table": return "table.furniture.fill"
    case "Desk": return "desktopcomputer"
    case "Bed": return "bed.double.fill"
    case "Dresser": return "cabinet.fill"
    case "Shelf": return "books.vertical.fill"
    case "Lighting": return "lamp.floor.fill"
    default: return "shippingbox.fill"
    }
}
