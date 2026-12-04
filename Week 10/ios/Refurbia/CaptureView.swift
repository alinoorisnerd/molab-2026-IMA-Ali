import SwiftUI
import RealityKit

enum CapturePhase: Equatable {
    case starting
    case ready
    case detecting
    case capturing
    case finishing
    case building
    case noLidar
    case failed(String)
}

struct CaptureView: View {
    var onFinish: (URL) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var session: ObjectCaptureSession?
    @State private var phase = CapturePhase.starting
    @State private var progress = 0.0
    @State private var folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)

    var message: String {
        switch phase {
        case .starting: return "Getting the camera ready"
        case .ready: return "Point the camera at your furniture"
        case .detecting: return "Fit the box around the piece"
        case .capturing: return "Walk slowly all the way around it"
        case .finishing: return "Saving your photos"
        case .building: return "Building your 3D model \(Int(progress * 100))%"
        case .noLidar: return "This device has no LiDAR. You can try the flow with a sample scan."
        case .failed(let text): return text
        }
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if let session, phase != .building {
                ObjectCaptureView(session: session)
                    .ignoresSafeArea()
            }
            VStack(spacing: 16) {
                HStack {
                    Button {
                        session?.cancel()
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.headline)
                            .foregroundStyle(.white)
                            .padding(12)
                            .background(.ultraThinMaterial, in: Circle())
                    }
                    Spacer()
                }
                Text(message)
                    .font(.headline)
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .padding(12)
                    .background(.ultraThinMaterial, in: Capsule())
                Spacer()
                controls
            }
            .padding()
        }
        .task { await start() }
        .sensoryFeedback(.impact, trigger: phase)
    }

    @ViewBuilder
    var controls: some View {
        switch phase {
        case .ready:
            Button("Continue") { _ = session?.startDetecting() }
                .buttonStyle(BrandButton())
        case .detecting:
            Button("Start scanning") { session?.startCapturing() }
                .buttonStyle(BrandButton())
        case .capturing:
            Button("Finish scan") { session?.finish() }
                .buttonStyle(BrandButton())
        case .building:
            ProgressView(value: progress)
                .tint(.white)
        case .noLidar:
            Button("Use a sample scan") {
                Task { await sampleScan() }
            }
            .buttonStyle(BrandButton())
        case .failed:
            Button("Close") { dismiss() }
                .buttonStyle(BrandButton())
        default:
            ProgressView()
                .tint(.white)
        }
    }

    @MainActor
    func start() async {
        guard ObjectCaptureSession.isSupported else {
            phase = .noLidar
            return
        }
        let images = folder.appendingPathComponent("Images")
        let snapshots = folder.appendingPathComponent("Snapshots")
        try? FileManager.default.createDirectory(at: images, withIntermediateDirectories: true)
        try? FileManager.default.createDirectory(at: snapshots, withIntermediateDirectories: true)
        var configuration = ObjectCaptureSession.Configuration()
        configuration.checkpointDirectory = snapshots
        let newSession = ObjectCaptureSession()
        newSession.start(imagesDirectory: images, configuration: configuration)
        session = newSession
        for await state in newSession.stateUpdates {
            switch state {
            case .ready:
                phase = .ready
            case .detecting:
                phase = .detecting
            case .capturing:
                phase = .capturing
            case .finishing:
                phase = .finishing
            case .completed:
                session = nil
                await build(images: images, snapshots: snapshots)
            case .failed(let error):
                phase = .failed(error.localizedDescription)
            default:
                break
            }
        }
    }

    @MainActor
    func sampleScan() async {
        phase = .building
        for step in 1...25 {
            try? await Task.sleep(for: .milliseconds(100))
            progress = Double(step) / 25
        }
        if let url = URL(string: "demo://model") {
            onFinish(url)
        }
        dismiss()
    }

    @MainActor
    func build(images: URL, snapshots: URL) async {
        phase = .building
        let output = folder.appendingPathComponent("model.usdz")
        do {
            var configuration = PhotogrammetrySession.Configuration()
            configuration.checkpointDirectory = snapshots
            let photogrammetry = try PhotogrammetrySession(input: images, configuration: configuration)
            try photogrammetry.process(requests: [.modelFile(url: output)])
            for try await result in photogrammetry.outputs {
                switch result {
                case .requestProgress(_, let fraction):
                    progress = fraction
                case .processingComplete:
                    onFinish(output)
                    dismiss()
                case .requestError(_, let error):
                    phase = .failed(error.localizedDescription)
                default:
                    break
                }
            }
        } catch {
            phase = .failed(error.localizedDescription)
        }
    }
}
