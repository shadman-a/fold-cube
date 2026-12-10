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
