import SwiftUI
import RealityKit
import ARKit

struct SampleARView: View {
    let category: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack(alignment: .top) {
            if ARWorldTrackingConfiguration.isSupported {
                FurnitureARContainer(category: category)
                    .ignoresSafeArea()
            } else {
                Color.brandCream.ignoresSafeArea()
                ContentUnavailableView("AR needs a real iPhone", systemImage: "arkit", description: Text("Run the app on an iPhone to place this piece in your room."))
            }
            VStack(spacing: 10) {
                HStack {
                    Spacer()
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.headline)
                            .foregroundStyle(.white)
                            .padding(12)
                            .background(.ultraThinMaterial, in: Circle())
                    }
                }
                Text("Point at the floor. Drag to move, pinch to resize, twist to turn.")
                    .font(.footnote.bold())
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .padding(10)
                    .background(.ultraThinMaterial, in: Capsule())
            }
            .padding()
        }
        .sensoryFeedback(.impact, trigger: category)
    }
}

struct FurnitureARContainer: UIViewRepresentable {
    let category: String

    func makeUIView(context: Context) -> ARView {
        let arView = ARView(frame: .zero)
        let configuration = ARWorldTrackingConfiguration()
        configuration.planeDetection = [.horizontal]
        arView.session.run(configuration)
        let coaching = ARCoachingOverlayView()
        coaching.session = arView.session
        coaching.goal = .horizontalPlane
        coaching.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        arView.addSubview(coaching)
        let piece = FurnitureBuilder.make(category)
        let anchor = AnchorEntity(plane: .horizontal, minimumBounds: [0.2, 0.2])
        anchor.addChild(piece)
        arView.scene.addAnchor(anchor)
        arView.installGestures([.translation, .rotation, .scale], for: piece)
        return arView
    }

    func updateUIView(_ uiView: ARView, context: Context) {}

    static func dismantleUIView(_ uiView: ARView, coordinator: ()) {
        uiView.session.pause()
    }
}

enum FurnitureBuilder {
    static func make(_ category: String) -> ModelEntity {
        let root = ModelEntity()
        let wood = SimpleMaterial(color: UIColor(red: 0.55, green: 0.38, blue: 0.24, alpha: 1), roughness: 0.6, isMetallic: false)
        let fabric = SimpleMaterial(color: UIColor(red: 0.36, green: 0.45, blue: 0.40, alpha: 1), roughness: 0.9, isMetallic: false)
        let soft = SimpleMaterial(color: UIColor(red: 0.98, green: 0.93, blue: 0.80, alpha: 1), roughness: 0.5, isMetallic: false)

        func box(_ width: Float, _ height: Float, _ depth: Float, at x: Float, _ y: Float, _ z: Float, _ material: SimpleMaterial) {
            let part = ModelEntity(mesh: .generateBox(size: [width, height, depth], cornerRadius: 0.01), materials: [material])
            part.position = [x, y, z]
            root.addChild(part)
        }

        func legs(width: Float, depth: Float, height: Float) {
            for x in [-width / 2 + 0.04, width / 2 - 0.04] {
                for z in [-depth / 2 + 0.04, depth / 2 - 0.04] {
                    box(0.05, height, 0.05, at: x, height / 2, z, wood)
                }
            }
        }

        switch category {
        case "Sofa":
            box(1.9, 0.42, 0.85, at: 0, 0.25, 0, fabric)
            box(1.9, 0.45, 0.2, at: 0, 0.65, -0.33, fabric)
            box(0.18, 0.3, 0.85, at: -0.86, 0.6, 0, fabric)
            box(0.18, 0.3, 0.85, at: 0.86, 0.6, 0, fabric)
        case "Chair":
            legs(width: 0.45, depth: 0.45, height: 0.45)
            box(0.5, 0.08, 0.5, at: 0, 0.49, 0, fabric)
            box(0.5, 0.45, 0.05, at: 0, 0.75, -0.22, fabric)
        case "Table":
            legs(width: 1.2, depth: 0.8, height: 0.72)
            box(1.25, 0.04, 0.85, at: 0, 0.74, 0, wood)
        case "Desk":
            legs(width: 1.2, depth: 0.6, height: 0.72)
            box(1.25, 0.04, 0.62, at: 0, 0.74, 0, wood)
            box(0.4, 0.15, 0.55, at: 0.4, 0.64, 0, wood)
        case "Bed":
            box(1.0, 0.3, 2.0, at: 0, 0.15, 0, wood)
            box(0.95, 0.2, 1.9, at: 0, 0.4, 0.02, soft)
            box(1.0, 0.7, 0.06, at: 0, 0.35, -1.0, wood)
        case "Dresser":
            box(1.0, 0.9, 0.5, at: 0, 0.47, 0, wood)
            for row in 0..<3 {
                box(0.9, 0.22, 0.02, at: 0, 0.2 + Float(row) * 0.27, 0.26, soft)
            }
        case "Shelf":
            box(0.04, 1.8, 0.35, at: -0.4, 0.9, 0, wood)
            box(0.04, 1.8, 0.35, at: 0.4, 0.9, 0, wood)
            for row in 0..<5 {
                box(0.8, 0.03, 0.35, at: 0, 0.05 + Float(row) * 0.42, 0, wood)
            }
        case "Lighting":
            box(0.3, 0.03, 0.3, at: 0, 0.015, 0, wood)
            box(0.03, 1.5, 0.03, at: 0, 0.75, 0, wood)
            let shade = ModelEntity(mesh: .generateSphere(radius: 0.18), materials: [soft])
            shade.position = [0, 1.55, 0]
            root.addChild(shade)
        default:
            box(0.6, 0.6, 0.6, at: 0, 0.3, 0, wood)
        }

        let bounds = root.visualBounds(relativeTo: root)
        root.collision = CollisionComponent(shapes: [ShapeResource.generateBox(size: bounds.extents).offsetBy(translation: bounds.center)])
        return root
    }
}
