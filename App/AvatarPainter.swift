import SwiftUI

/// A procedural holographic bust. Each segment is drawn through the same
/// per-panel projection as the cube and floor, not as a flat overlay.
enum AvatarPainter {
    static func draw(_ layer: GraphicsContext, at depth: Double, motion: AvatarMotion,
                     project: (V3) -> CGPoint?) {
        let ringColor = Color(red: 0.24, green: 0.83, blue: 1)
        func trace(_ points: [V3], color: Color, width: CGFloat, closed: Bool = false) {
            var path = Path()
            var penDown = false
            var hadGap = false
            for vertex in points {
                guard let point = project(vertex + V3(0, 0, depth)) else {
                    penDown = false
                    hadGap = true
                    continue
                }
                if penDown { path.addLine(to: point) } else { path.move(to: point) }
                penDown = true
            }
            if closed && penDown && !hadGap { path.closeSubpath() }
            layer.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
        }

        // Longitudes and latitudes form a transparent head, neck, shoulders and light pedestal.
        func head(_ latitude: Double, _ longitude: Double) -> V3 {
            let radial = cos(latitude)
            let taper = 1 - 0.24 * max(0, -sin(latitude))
            let forward = cos(longitude)
            let chin = max(0, -sin(latitude)) * max(0, forward)
            return V3(0.021 * radial * sin(longitude) * taper,
                      0.052 + 0.026 * sin(latitude) - 0.003 * motion.jaw * chin,
                      0.0165 * radial * forward)
        }
        for i in -5...5 {
            let latitude = Double(i) * .pi / 13
            let ring = (0...42).map { head(latitude, Double($0) * 2 * .pi / 42) }
            trace(ring, color: ringColor.opacity(0.34), width: 0.75, closed: true)
        }
        for i in 0..<20 {
            let longitude = Double(i) * 2 * .pi / 20
            let arc = (0...28).map { head((Double($0) / 28 - 0.5) * .pi, longitude) }
            trace(arc, color: ringColor.opacity(0.27), width: 0.7)
        }
        for i in 0...10 {
            let t = Double(i) / 10
            let y = 0.002 + t * 0.027
            let rx = 0.035 * pow(1 - t, 1.9) + 0.008 * t
            let rz = 0.011 - t * 0.005
            let shoulders = (0...42).map { n -> V3 in
                let theta = Double(n) * 2 * .pi / 42
                return V3(rx * sin(theta), y, rz * cos(theta))
            }
            trace(shoulders, color: ringColor.opacity(0.39), width: 0.85, closed: true)
        }
        let base = (0...52).map { n -> V3 in
            let theta = Double(n) * 2 * .pi / 52
            return V3(0.036 * sin(theta), 0.0004, 0.022 * cos(theta))
        }
        trace(base, color: ringColor.opacity(0.8), width: 1.3, closed: true)

        func ellipse(_ center: V3, _ width: Double, _ height: Double) -> [V3] {
            (0...24).map { i in
                let angle = Double(i) * 2 * .pi / 24
                return center + V3(width * cos(angle), height * sin(angle), 0)
            }
        }
        for left in [true, false] {
            let sign = left ? -1.0 : 1.0
            let x = sign * 0.008
            trace(ellipse(V3(x, 0.056, 0.017), 0.0048, motion.eyeHeight(left: left)),
                  color: .white.opacity(0.92), width: 1.35, closed: true)
            let brow = 0.0615 + 0.004 * motion.brow
            trace([V3(x - 0.0052, brow, 0.0165), V3(x, brow + 0.0017, 0.0179),
                   V3(x + 0.0052, brow, 0.0165)], color: ringColor, width: 1.35)
        }
        trace([V3(0, 0.055, 0.0173), V3(-0.0015, 0.046, 0.022), V3(0.0024, 0.0455, 0.017)],
              color: ringColor.opacity(0.9), width: 1.25)
        let mouth = ellipse(V3(0, 0.0385 - motion.jaw * 0.002, 0.016),
                            motion.mouthHalfWidth, motion.mouthHeight).map { p -> V3 in
            let rise = 0.004 * motion.smile * abs(p.x) / motion.mouthHalfWidth
            return V3(p.x, p.y + rise, p.z)
        }
        trace(mouth, color: .white.opacity(0.95), width: 1.45, closed: true)
    }
}
