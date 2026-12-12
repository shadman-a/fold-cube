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
    static let home = V3(0, 0, 0.32)
    @Published private(set) var eye = EyeTracker.home
    @Published private(set) var expression = AvatarMotion()
    @Published private(set) var enabled = false
    @Published private(set) var status = "Drag to look around"
    private let session = ARSession()
    private var center: V3?
    private var generation = UUID()
    private var lastFrame: TimeInterval = 0

    var supported: Bool { ARFaceTrackingConfiguration.isSupported }

    var captureExpressions = false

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
        expression = AvatarMotion()
        center = nil
        eye = Self.home
        status = "Drag to look around"
    }

    func calibrate() {
        center = nil
        eye = Self.home
        status = "Look toward the upper screen"
    }

    private func consume(_ frame: ARFrame) {
        guard enabled, frame.timestamp - lastFrame >= 1.0 / 30.0 else { return }
        lastFrame = frame.timestamp
        guard let face = frame.anchors.compactMap({ $0 as? ARFaceAnchor }).first(where: { $0.isTracked }) else {
            if status != "Face not in view" {
                status = "Face not in view"
                expression = AvatarMotion()
            }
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
        if captureExpressions {
            let values = face.blendShapes
            func value(_ key: ARFaceAnchor.BlendShapeLocation) -> Double {
                values[key]?.doubleValue ?? 0
            }
            var updated = expression
            updated.follow(AvatarMotion(jaw: value(.jawOpen), blinkLeft: value(.eyeBlinkLeft),
                                        blinkRight: value(.eyeBlinkRight),
                                        smile: (value(.mouthSmileLeft) + value(.mouthSmileRight)) * 0.5,
                                        brow: value(.browInnerUp)))
            expression = updated
        }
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
    @State private var mockOpening = 115.0
    @State private var showAvatar = false

    @ViewBuilder
    var body: some View {
        if #available(iOS 27.1, *) {
            GeometryReader { proxy in
                stage(division: proxy.reservedRegions(kind: .division).first?.frame,
                      occlusions: proxy.reservedRegions(kind: .occlusion, options: []).map { $0.frame })
            }
            .ignoresSafeArea()
            .onHingeChange { _, current in hingeDegrees = current.hinge?.angle.degrees }
        } else {
            stage(division: nil, occlusions: [])
        }
    }

    private func stage(division: CGRect?, occlusions: [CGRect]) -> some View {
        let hasHardwareSeam = division.map { $0.width > $0.height } ?? false
        let angle = hingeDegrees ?? mockOpening
        let wrongPose = division != nil && !hasHardwareSeam
        let ready = hasHardwareSeam && hingeDegrees != nil && (100...135).contains(angle)
        return ZStack {
            Canvas { context, size in
                StagePainter.draw(context, size: size, camera: tracker.enabled ? tracker.eye : manualEye,
                                  opening: angle, hinge: hasHardwareSeam ? division : nil,
                                  occlusions: hasHardwareSeam ? occlusions : [],
                                  avatar: showAvatar ? tracker.expression : nil)
            }
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onChanged { value in
                guard !tracker.enabled else { return }
                manualEye = V3(
                    min(0.14, max(-0.14, Double(value.translation.width) * 0.0009)),
                    min(0.10, max(-0.10, -Double(value.translation.height) * 0.0009)), 0.32)
            })
            .accessibilityLabel(showAvatar ? "Holographic avatar" : "A cube standing on the lower screen")

            if wrongPose {
                VStack(spacing: 10) {
                    Image(systemName: "laptopcomputer").font(.largeTitle)
                    Text("Turn it like a mini laptop").font(.headline)
                    Text("Set one half on the table. The fold should run left to right.")
                        .font(.subheadline)
                }
                .multilineTextAlignment(.center)
                .padding(20)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18))
                .padding(20)
            }
        }
        .overlay(alignment: .bottom) {
            VStack(spacing: 8) {
                HStack {
                    Picker("Stage object", selection: $showAvatar) {
                        Text("Cube").tag(false)
                        Text("Avatar").tag(true)
                    }
                    .pickerStyle(.segmented)
                    .frame(maxWidth: 180)
                    Spacer()
                    Text(String(format: "%.0f°  %@", angle, hingeDegrees == nil ? "SIM" : "HINGE"))
                        .monospacedDigit()
                        .foregroundStyle(ready ? Color.mint : Color.secondary)
                }
                if !wrongPose && !ready {
                    Text("Set one half flat and aim for 115°.").foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                HStack {
                    Text(showAvatar && !tracker.enabled ? "Enable tracking to mirror your face" : tracker.status)
                        .foregroundStyle(.secondary)
                    Spacer()
                    if tracker.enabled {
                        Button("Recenter") { tracker.calibrate() }
                        Button("Stop") { tracker.stop() }
                    } else {
                        Button("Center") { manualEye = EyeTracker.home }
                        if tracker.supported && !wrongPose {
                            Button("Enable tracking") { Task { await tracker.start() } }
                        }
                    }
                }
                if hingeDegrees == nil {
                    Slider(value: $mockOpening, in: 85...155, step: 1)
                        .accessibilityLabel("Simulated hinge angle")
                }
            }
            .font(.caption)
            .padding(12)
            .frame(maxWidth: 460)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
            .padding(.horizontal, 12)
            .padding(.bottom, 22)
        }
        .onChange(of: showAvatar) { _, active in
            tracker.captureExpressions = active
        }
        .onChange(of: phase) { _, state in
            if state == .background { tracker.stop() }
        }
        .onChange(of: wrongPose) { _, wrong in
            if wrong { tracker.stop() }
        }
    }
}
