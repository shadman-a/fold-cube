import SwiftUI

enum StagePainter {
    static let faces: [[Int]] = [[0,3,2,1], [4,5,6,7], [0,4,7,3],
                                [1,2,6,5], [3,7,6,2], [0,1,5,4]]
    static let normals: [V3] = [V3(0,0,-1), V3(0,0,1), V3(-1,0,0),
                                V3(1,0,0), V3(0,1,0), V3(0,-1,0)]
    static let colors: [Color] = [.blue, .cyan, .indigo, .blue, .mint, .teal]

    static func rotate(_ p: V3) -> V3 {
        let yaw = 0.52, pitch = 0.34
        let x = p.x * cos(yaw) + p.z * sin(yaw)
        let z = -p.x * sin(yaw) + p.z * cos(yaw)
        return V3(x, p.y * cos(pitch) - z * sin(pitch), p.y * sin(pitch) + z * cos(pitch))
    }

    static func draw(_ context: GraphicsContext, size: CGSize, eye: V3, opening: Double) {
        guard size.width > 0, size.height > 0 else { return }
        let half = size.width / 2
        let scale = half / 0.079
        let origin = CGPoint(x: half, y: size.height * 0.43)
        let a = 0.017
        let corners = [V3(-a,-a,-a), V3(a,-a,-a), V3(a,a,-a), V3(-a,a,-a),
                       V3(-a,-a,a), V3(a,-a,a), V3(a,a,a), V3(-a,a,a)]
        let vertices = corners.map { rotate($0) + V3(0,0,0.035) }

        for right in [false, true] {
            let panel = Panel(right: right, opening: opening)
            var layer = context
            layer.clip(to: Path(CGRect(x: right ? half : 0, y: 0, width: half, height: size.height)))
            func project(_ p: V3) -> CGPoint? {
                guard let uv = panel.project(p, from: eye) else { return nil }
                return CGPoint(x: origin.x + CGFloat(panel.sign * uv.x) * scale,
                               y: origin.y - CGFloat(uv.y) * scale)
            }
            func line(_ a: V3, _ b: V3, _ color: Color, width: CGFloat = 1) {
                guard let p = project(a), let q = project(b) else { return }
                var path = Path()
                path.move(to: p)
                path.addLine(to: q)
                layer.stroke(path, with: .color(color), lineWidth: width)
            }
            for i in -8...8 {
                let u = Double(i) * 0.013
                line(V3(u, -0.035, -0.10), V3(u, -0.035, 0.055), .cyan.opacity(0.17))
                let z = u - 0.045
                line(V3(-0.105, -0.035, z), V3(0.105, -0.035, z), .cyan.opacity(0.17))
            }
            for (i, indices) in faces.enumerated() {
                let center = indices.map { vertices[$0] }.reduce(V3.zero, +) / 4
                guard Panel.dot(rotate(normals[i]), eye - center) > 0 else { continue }
                let points = indices.compactMap { project(vertices[$0]) }
                guard points.count == 4 else { continue }
                var polygon = Path()
                polygon.move(to: points[0])
                for point in points.dropFirst() { polygon.addLine(to: point) }
                polygon.closeSubpath()
                layer.fill(polygon, with: .color(colors[i].opacity(0.78)))
                layer.stroke(polygon, with: .color(.cyan.opacity(0.22)), lineWidth: 6)
                layer.stroke(polygon, with: .color(.white.opacity(0.88)), lineWidth: 1.4)
            }
        }
    }
}
