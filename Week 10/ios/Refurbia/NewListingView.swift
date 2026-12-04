import SwiftUI
import PhotosUI
import QuickLook

struct NewListingView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("demoMode") private var demoMode = false
    @State private var showDemoAR = false
    @State private var title = ""
    @State private var details = ""
    @State private var category = "Sofa"
    @State private var condition = "Good"
    @State private var price = ""
    @State private var isFree = false
    @State private var photoItem: PhotosPickerItem?
    @State private var photoData: Data?
    @State private var modelURL: URL?
    @State private var previewURL: URL?
    @State private var showCapture = false
    @State private var loading = false
    @State private var errorText = ""
    @State private var posted = false
    @State private var location = LocationManager()

    var canPost: Bool {
        !title.isEmpty && (isFree || Double(price) != nil) && !loading
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("3D scan") {
                    if let modelURL {
                        Label(modelURL.scheme == "demo" ? "Sample 3D model ready" : "3D model ready", systemImage: "checkmark.seal.fill")
                            .foregroundStyle(Color.brandGreen)
                        Button("Preview it in AR") {
                            if modelURL.scheme == "demo" {
                                showDemoAR = true
                            } else {
                                previewURL = modelURL
                            }
                        }
                        Button("Scan again") { showCapture = true }
                    } else {
                        Button {
                            showCapture = true
                        } label: {
                            Label("Scan with LiDAR", systemImage: "cube.transparent")
                        }
                        if demoMode {
                            Button {
                                modelURL = URL(string: "demo://model")
                            } label: {
                                Label("Use a sample 3D model", systemImage: "cube")
                            }
                        }
                        Text("Walk slowly around your piece. Buyers can then place it in their room with AR.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Section("Photo") {
                    PhotosPicker(selection: $photoItem, matching: .images) {
                        Label(photoData == nil ? "Add a photo" : "Change photo", systemImage: "photo")
                    }
                    if let photoData, let image = UIImage(data: photoData) {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .frame(maxHeight: 180)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                }
                Section("Details") {
                    TextField("Name, like Oak dresser", text: $title)
                    TextField("Description", text: $details, axis: .vertical)
                        .lineLimit(3...6)
                    Picker("Category", selection: $category) {
                        ForEach(categories, id: \.self) { Text($0) }
                    }
                    Picker("Condition", selection: $condition) {
                        ForEach(conditions, id: \.self) { Text($0) }
                    }
                }
                Section {
                    Toggle("Donate it for free", isOn: $isFree)
                    if !isFree {
                        TextField("Price in dollars", text: $price)
                            .keyboardType(.decimalPad)
                    }
                } footer: {
                    Text(isFree ? "Only families living in or moving out of a shelter will see it." : "Buyers can also pay extra to have a local carpenter restore it.")
                }
                Section {
                    Button {
                        Task { await post() }
                    } label: {
                        if loading {
                            ProgressView()
                        } else {
                            Text("Send to a carpenter")
                                .bold()
                        }
                    }
                    .disabled(!canPost)
                } footer: {
                    Text("Your piece goes live once the nearest Refurbia carpenter checks it and adds a repair quote.")
                }
                if !errorText.isEmpty {
                    Text(errorText)
                        .foregroundStyle(.red)
                }
            }
            .navigationTitle("Sell a piece")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .fullScreenCover(isPresented: $showCapture) {
                CaptureView { url in modelURL = url }
            }
            .sheet(isPresented: $showDemoAR) {
                DemoARView(category: category)
            }
            .quickLookPreview($previewURL)
            .onChange(of: photoItem) {
                Task { photoData = try? await photoItem?.loadTransferable(type: Data.self) }
            }
            .onAppear { location.request() }
            .sensoryFeedback(.success, trigger: modelURL)
            .sensoryFeedback(.success, trigger: posted)
        }
    }

    func post() async {
        loading = true
        errorText = ""
        var fields = [
            "title": title,
            "description": details,
            "category": category,
            "condition": condition,
            "price": isFree ? "0" : price,
            "isFree": isFree ? "true" : "false"
        ]
        if let spot = location.location?.coordinate {
            fields["lat"] = String(spot.latitude)
            fields["lng"] = String(spot.longitude)
        }
        let jpeg = photoData.flatMap { UIImage(data: $0)?.jpegData(compressionQuality: 0.7) }
        do {
            _ = try await API.createListing(fields: fields, photo: jpeg, model: modelURL)
            posted = true
            dismiss()
        } catch {
            errorText = error.localizedDescription
        }
        loading = false
    }
}
