import SwiftUI
import RealityKit
import AVFoundation
import QuickLookThumbnailing

enum CapturePhase: Equatable {
    case permission
    case starting
    case ready
    case detecting
    case capturing
    case finishing
    case building
    case done
    case noLidar
    case stuck
    case failed(String)
}

@Observable
final class ScanModel {
    var session: ObjectCaptureSession?
    var phase = CapturePhase.permission
    var progress = 0.0
    var result: URL?
    private let folder = FileManager.default.temporaryDirectory.appendingPathComponent("scan-" + UUID().uuidString, isDirectory: true)
    @ObservationIgnored private var watcher: Task<Void, Never>?
    @ObservationIgnored private var builder: Task<Void, Never>?
    @ObservationIgnored private var photogrammetry: PhotogrammetrySession?

    private var images: URL { folder.appendingPathComponent("Images", isDirectory: true) }
    private var snapshots: URL { folder.appendingPathComponent("Snapshots", isDirectory: true) }

    @MainActor
    func begin() async {
        guard session == nil, phase == .permission else { return }
        guard ObjectCaptureSession.isSupported else {
            phase = .noLidar
            return
        }
        guard await AVCaptureDevice.requestAccess(for: .video) else {
            phase = .failed("notIKEA needs the camera to scan. Turn it on in Settings, then try again.")
            return
        }
        do {
            try FileManager.default.createDirectory(at: images, withIntermediateDirectories: true)
            try FileManager.default.createDirectory(at: snapshots, withIntermediateDirectories: true)
        } catch {
            phase = .failed("Could not get the phone ready for scanning.")
            return
        }
        phase = .starting
        var configuration = ObjectCaptureSession.Configuration()
        configuration.checkpointDirectory = snapshots
        configuration.isOverCaptureEnabled = false
        let newSession = ObjectCaptureSession()
        session = newSession
        watch(newSession)
        newSession.start(imagesDirectory: images, configuration: configuration)
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(15))
            if self?.phase == .starting {
                self?.phase = .stuck
            }
        }
    }

    @MainActor
    private func watch(_ target: ObjectCaptureSession) {
        watcher = Task { @MainActor [weak self] in
            for await state in target.stateUpdates {
                guard let self else { return }
                switch state {
                case .ready:
                    self.phase = .ready
                case .detecting:
                    self.phase = .detecting
                case .capturing:
                    self.phase = .capturing
                case .finishing:
                    self.phase = .finishing
                case .completed:
                    self.session = nil
                    self.startBuilding()
                    return
                case .failed(let error):
                    self.session = nil
                    self.phase = .failed(error.localizedDescription)
                    return
                default:
                    break
                }
            }
        }
    }

    @MainActor
    func continueToDetecting() {
        guard let session, session.startDetecting() else {
            phase = .failed("Could not start the scan. Close and try again.")
            return
        }
    }

    @MainActor
    func startCapturing() {
        session?.startCapturing()
    }

    @MainActor
    func finish() {
        phase = .finishing
        session?.finish()
    }

    @MainActor
    private func startBuilding() {
        phase = .building
        progress = 0
        builder = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(1))
            await self?.build()
        }
    }

    @MainActor
    private func build() async {
        guard PhotogrammetrySession.isSupported else {
            phase = .failed("This iPhone can't build 3D models. You can use a sample scan instead.")
            return
        }
        let output = folder.appendingPathComponent("model.usdz")
        do {
            var configuration = PhotogrammetrySession.Configuration()
            configuration.checkpointDirectory = snapshots
            let job = try PhotogrammetrySession(input: images, configuration: configuration)
            photogrammetry = job
            try job.process(requests: [.modelFile(url: output, detail: .reduced)])
            for try await event in job.outputs {
                switch event {
                case .requestProgress(_, let fractionComplete):
                    progress = fractionComplete
                case .requestError(_, let error):
                    phase = .failed(error.localizedDescription)
                case .processingComplete:
                    if FileManager.default.fileExists(atPath: output.path) {
                        result = output
                        phase = .done
                    } else if case .building = phase {
                        phase = .failed("The 3D model could not be built. Try scanning again with more light.")
                    }
                default:
                    break
                }
            }
        } catch {
            phase = .failed(error.localizedDescription)
        }
        photogrammetry = nil
    }

    @MainActor
    func sample() async {
        stop()
        phase = .building
        for step in 1...25 {
            try? await Task.sleep(for: .milliseconds(80))
            progress = Double(step) / 25
        }
        result = URL(string: "sample://model")
        phase = .done
    }

    @MainActor
    func stop() {
        watcher?.cancel()
        builder?.cancel()
        photogrammetry?.cancel()
        session?.cancel()
        session = nil
        watcher = nil
        builder = nil
        photogrammetry = nil
    }
}

struct CaptureView: View {
    var onFinish: (URL) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var scan = ScanModel()

    var message: String {
        switch scan.phase {
        case .permission, .starting: return "Getting the camera ready"
        case .ready: return "Point the camera at your furniture"
        case .detecting: return "Fit the box around the piece"
        case .capturing: return "Walk slowly all the way around it"
        case .finishing: return "Saving your photos"
        case .building: return "Building your 3D model \(Int(scan.progress * 100))%"
        case .done: return "Your 3D model is ready"
        case .noLidar: return "This iPhone has no LiDAR. You can use a sample scan instead."
        case .stuck: return "The camera is taking too long. Close and try again, or use a sample scan."
        case .failed(let text): return text
        }
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if let session = scan.session {
                ObjectCaptureView(session: session)
                    .ignoresSafeArea()
            }
            VStack(spacing: 16) {
                HStack {
                    Button {
                        close()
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
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18))
                Spacer()
                controls
            }
            .padding()
        }
        .task { await scan.begin() }
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            scan.stop()
        }
        .onChange(of: scan.phase) {
            if scan.phase == .done, let result = scan.result {
                onFinish(result)
                dismiss()
            }
        }
        .sensoryFeedback(.impact, trigger: scan.phase)
    }

    @ViewBuilder
    var controls: some View {
        switch scan.phase {
        case .ready:
            Button("Continue") { scan.continueToDetecting() }
                .buttonStyle(BrandButton())
        case .detecting:
            Button("Start scanning") { scan.startCapturing() }
                .buttonStyle(BrandButton())
        case .capturing:
            Button("Finish scan") { scan.finish() }
                .buttonStyle(BrandButton())
        case .building:
            ProgressView(value: scan.progress)
                .tint(.white)
        case .noLidar, .stuck, .failed:
            VStack(spacing: 10) {
                Button("Use a sample scan") {
                    Task { await scan.sample() }
                }
                .buttonStyle(BrandButton())
                Button("Close") { close() }
                    .font(.headline)
                    .foregroundStyle(.white)
            }
        default:
            VStack(spacing: 12) {
                ProgressView()
                    .tint(.white)
                Button("Use a sample scan instead") {
                    Task { await scan.sample() }
                }
                .font(.footnote.bold())
                .foregroundStyle(.white)
            }
        }
    }

    func close() {
        scan.stop()
        dismiss()
    }
}

func scanThumbnail(_ model: URL) async -> Data? {
    guard model.isFileURL else { return nil }
    let request = QLThumbnailGenerator.Request(fileAt: model, size: CGSize(width: 400, height: 400), scale: 2, representationTypes: .thumbnail)
    guard let picture = try? await QLThumbnailGenerator.shared.generateBestRepresentation(for: request) else { return nil }
    return picture.uiImage.jpegData(compressionQuality: 0.8)
}

func shrinkPhoto(_ data: Data, maxSide: CGFloat = 900) -> Data? {
    guard let image = UIImage(data: data) else { return nil }
    let scale = min(1, maxSide / max(image.size.width, image.size.height))
    let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
    let small = UIGraphicsImageRenderer(size: size).image { _ in
        image.draw(in: CGRect(origin: .zero, size: size))
    }
    return small.jpegData(compressionQuality: 0.75)
}
