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
