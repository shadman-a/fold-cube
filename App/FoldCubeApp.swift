import ARKit
import AVFoundation
import Combine
import SwiftUI
import UIKit

@main
struct FoldCubeApp: App {
    var body: some Scene {
        WindowGroup { StageView().preferredColorScheme(.dark) }
    }
}

@MainActor
final class EyeTracker: NSObject, ObservableObject {
    static let home = V3(0, 0, 0.35)
    @Published private(set) var eye = EyeTracker.home
    @Published private(set) var enabled = false
    @Published private(set) var status = "Drag to look around"
    private let session = ARSession()
    private var center: V3?
    private var generation = UUID()
    private var lastFrame: TimeInterval = 0

    var supported: Bool { ARFaceTrackingConfiguration.isSupported }

    func start() async {
        guard supported else { return }
        let attempt = UUID()
        generation = attempt
        let allowed = await AVCaptureDevice.requestAccess(for: .video)
        guard generation == attempt else { return }
        guard allowed else {
            status = "Camera off • enable it in Settings"
            return
        }
        calibrate()
        lastFrame = 0
        session.delegate = self
        session.delegateQueue = .main
        let configuration = ARFaceTrackingConfiguration()
        configuration.maximumNumberOfTrackedFaces = 1
        enabled = true
        session.run(configuration, options: [.resetTracking, .removeExistingAnchors])
    }

    func stop() {
        generation = UUID()
        session.pause()
        session.delegate = nil
        enabled = false
        center = nil
        eye = Self.home
        status = "Drag to look around"
    }

    func calibrate() {
        center = nil
        eye = Self.home
        status = "Look at the center of the screen"
    }

    private func consume(_ frame: ARFrame) {
        guard enabled, frame.timestamp - lastFrame >= 1.0 / 30.0 else { return }
        lastFrame = frame.timestamp
        guard let face = frame.anchors.compactMap({ $0 as? ARFaceAnchor }).first(where: { $0.isTracked }) else {
            if status != "Face not in view" { status = "Face not in view" }
            return
        }
        let scene = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive }
        let view = frame.camera.viewMatrix(for: scene?.effectiveGeometry.interfaceOrientation ?? .landscapeRight)
        let midpoint = (face.leftEyeTransform.columns.3 + face.rightEyeTransform.columns.3) * 0.5
        let point = view * face.transform * midpoint
        let raw = V3(Double(point.x), Double(point.y), Double(-point.z))
        guard raw.x.isFinite, raw.y.isFinite, raw.z.isFinite, raw.z > 0.12 else { return }
        if center == nil { center = raw }
        let delta = raw - (center ?? raw)
        let goal = V3(min(0.15, max(-0.15, delta.x)), min(0.10, max(-0.10, delta.y)),
                      min(0.75, max(0.22, raw.z)))
        eye += (goal - eye) * 0.32
        if status != "Tracking • stays on device" { status = "Tracking • stays on device" }
    }
}

extension EyeTracker: ARSessionDelegate {
    nonisolated func session(_ session: ARSession, didUpdate frame: ARFrame) {
        // The ARSession delegate queue is set to main before running.
        MainActor.assumeIsolated { consume(frame) }
    }
}

struct StageView: View {
    @Environment(\.scenePhase) private var phase
    @StateObject private var tracker = EyeTracker()
    @State private var manualEye = EyeTracker.home
    @State private var hingeDegrees: Double?
    @State private var mockOpening = 90.0

    @ViewBuilder
    var body: some View {
        if #available(iOS 27.1, *) {
            stage.onHingeChange { _, current in hingeDegrees = current.hinge?.angle.degrees }
        } else {
            stage
        }
    }

    private var stage: some View {
        let angle = hingeDegrees ?? mockOpening
        return ZStack(alignment: .bottom) {
            Color(red: 0.025, green: 0.034, blue: 0.063).ignoresSafeArea()
            Canvas { context, size in
                StagePainter.draw(context, size: size,
                    eye: tracker.enabled ? tracker.eye : manualEye, opening: angle)
            }
            .ignoresSafeArea()
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onChanged { value in
                guard !tracker.enabled else { return }
                manualEye = V3(
                    min(0.14, max(-0.14, Double(value.translation.width) * 0.0009)),
                    min(0.10, max(-0.10, -Double(value.translation.height) * 0.0009)), 0.35)
            })
            .accessibilityLabel("A cube projected over two folding screen panels")

            VStack(spacing: 8) {
                HStack {
                    Text("FOLD CUBE").font(.system(.caption, design: .monospaced).bold())
                    Spacer()
                    Text(String(format: "%.0f°  %@", angle, hingeDegrees == nil ? "SIM" : "HINGE"))
                        .monospacedDigit()
                }
                HStack(spacing: 16) {
                    Text(tracker.status).foregroundStyle(.secondary)
                    Spacer()
                    if tracker.enabled {
                        Button("Recenter") { tracker.calibrate() }
                        Button("Stop") { tracker.stop() }
                    } else {
                        Button("Center") { manualEye = EyeTracker.home }
                        if tracker.supported {
                            Button("Enable tracking") { Task { await tracker.start() } }
                        }
                    }
                }
                if hingeDegrees == nil {
                    Slider(value: $mockOpening, in: 60...180, step: 1)
                        .accessibilityLabel("Simulated hinge angle")
                }
            }
            .font(.caption)
            .padding(12)
            .frame(maxWidth: 460)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
            .padding(12)
        }
        .onChange(of: phase) { _, state in
            if state == .background { tracker.stop() }
        }
    }
}
