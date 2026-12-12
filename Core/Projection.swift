import Foundation

public typealias V3 = SIMD3<Double>

public struct Panel {
    public let sign: Double
    public let horizontal: V3
    public let normal: V3

    public init(right: Bool, opening: Double) {
        sign = right ? 1 : -1
        let tilt = (180 - min(180, max(45, opening))) * .pi / 360
        horizontal = V3(sign * cos(tilt), 0, sin(tilt))
        normal = V3(-sign * sin(tilt), 0, cos(tilt))
    }

    // The physical hinge is the y axis. Return metric panel coordinates.
    public func project(_ point: V3, from eye: V3) -> SIMD2<Double>? {
        let ray = point - eye
        let eyeDepth = Self.dot(normal, eye)
        let denominator = Self.dot(normal, ray)
        guard eyeDepth > 0.005, denominator < -0.000001 else { return nil }
        let hit = eye - (eyeDepth / denominator) * ray
        let uv = SIMD2(Self.dot(horizontal, hit), hit.y)
        return uv.x.isFinite && uv.y.isFinite ? uv : nil
    }

    public static func dot(_ a: V3, _ b: V3) -> Double {
        a.x * b.x + a.y * b.y + a.z * b.z
    }
}

/// Hinge along X; the lower screen is the floor at y = 0.
public struct TabletopPanel {
    public let up: V3
    public let normal: V3

    public init(back: Bool, opening: Double) {
        let a = min(180, max(55, opening)) * .pi / 180
        up = back ? V3(0, sin(a), cos(a)) : V3(0, 0, 1)
        normal = back ? V3(0, -cos(a), sin(a)) : V3(0, 1, 0)
    }

    public func project(_ point: V3, from eye: V3) -> SIMD2<Double>? {
        let ray = point - eye
        let depth = Panel.dot(normal, eye)
        let step = Panel.dot(normal, ray)
        guard depth > 0.005, step < -0.000001 else { return nil }
        let hit = eye - depth / step * ray
        let uv = SIMD2(hit.x, Panel.dot(up, hit))
        return uv.x.isFinite && uv.y.isFinite ? uv : nil
    }

    /// The camera moves with the upper panel, not with the lower screen.
    public static func viewer(_ camera: V3, opening: Double) -> V3 {
        let back = TabletopPanel(back: true, opening: opening)
        let position = V3(camera.x, 0, 0) + (0.045 + camera.y) * back.up + camera.z * back.normal
        return V3(position.x, max(0.135, position.y), max(0.13, position.z))
    }
}

/// Physical dimensions, normalized split, and panel-basis camera transform adapted
/// from Ghostlight's FoldedStageGeometry (Nyllon LLC, MIT; see ThirdParty).
struct FoldedStage {
    static let width = 0.11093
    static let height = 0.15772
    let opening: Double
    let split: Double

    init(opening: Double, split: Double) {
        self.opening = min(165, max(75, opening.isFinite ? opening : 115))
        self.split = min(0.75, max(0.25, split.isFinite ? split : 0.5))
    }

    var wallHeight: Double { Self.height * split }
    var floorDepth: Double { Self.height * (1 - split) }
    var cubeDepth: Double { floorDepth * 0.42 }

    func viewer(_ camera: V3, lensFraction: SIMD2<Double>?) -> V3 {
        let back = TabletopPanel(back: true, opening: opening)
        let lens = lensFraction.flatMap { fraction in
            (0...1).contains(fraction.x) && (0..<split).contains(fraction.y) ? fraction : nil
        }
        let cameraX = ((lens?.x ?? 0.5) - 0.5) * Self.width
        let lensHeight = lens.map { (split - $0.y) * Self.height } ?? (wallHeight * 0.92)
        let sample = camera.x.isFinite && camera.y.isFinite && camera.z.isFinite
            ? camera : V3(0, 0, 0.32)
        var eye = V3(cameraX + sample.x, 0, 0)
            + (lensHeight + sample.y) * back.up
            + max(0.14, sample.z) * back.normal
        eye.y = max(0.09, eye.y)
        let missingWallClearance = 0.14 - Panel.dot(back.normal, eye)
        if missingWallClearance > 0 {
            // Push forward along the floor, preserving floor clearance at acute angles.
            eye.z += missingWallClearance / back.normal.z
        }
        return eye
    }

    /// The panels share the same horizontal metric and the same hinge origin.
    func screenPoint(_ uv: SIMD2<Double>, back: Bool, width: Double, height: Double) -> SIMD2<Double> {
        SIMD2(width * (0.5 + uv.x / Self.width),
              height * (split + (back ? -1 : 1) * uv.y / Self.height))
    }
}
