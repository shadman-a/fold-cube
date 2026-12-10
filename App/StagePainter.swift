import SwiftUI

enum StagePainter {
    static let faces: [[Int]] = [[0,3,2,1], [4,5,6,7], [0,4,7,3],
                                [1,2,6,5], [3,7,6,2], [0,1,5,4]]
    static let normals: [V3] = [V3(0,0,-1), V3(0,0,1), V3(-1,0,0),
                                V3(1,0,0), V3(0,1,0), V3(0,-1,0)]
    static let colors: [Color] = [.blue, .cyan, .indigo, .blue, .mint, .teal]

    static func draw(_ context: GraphicsContext, size: CGSize, camera: V3,
                     opening: Double, hinge: CGRect?) {
        guard size.width > 1, size.height > 1 else { return }
        let eye = TabletopPanel.viewer(camera, opening: opening)
        let seam = min(size.height * 0.8, max(size.height * 0.2, hinge?.midY ?? size.height / 2))
        let scale = min(size.height / 0.144, size.width / 0.115)
        let centerX = size.width / 2
        // Leave room below the projected silhouette for the tabletop controls.
        let a = 0.018
        let floorDepth = 0.025
        let yaw = 0.47
        func rotate(_ p: V3) -> V3 {
            V3(p.x * cos(yaw) + p.z * sin(yaw), p.y, -p.x * sin(yaw) + p.z * cos(yaw))
        }
        let corners = [V3(-a,-a,-a), V3(a,-a,-a), V3(a,a,-a), V3(-a,a,-a),
                       V3(-a,-a,a), V3(a,-a,a), V3(a,a,a), V3(-a,a,a)]
        let vertices = corners.map { rotate($0) + V3(0, a, floorDepth) }

        for back in [true, false] {
            let panel = TabletopPanel(back: back, opening: opening)
            let bounds = CGRect(x: 0, y: back ? 0 : seam, width: size.width,
                                height: back ? seam : size.height - seam)
            var layer = context
            layer.clip(to: Path(bounds))
            layer.fill(Path(bounds), with: .color(back ? Color(red: 0.045, green: 0.063, blue: 0.11) :
                                                          Color(red: 0.023, green: 0.038, blue: 0.064)))
            var dots = Path()
            let spacing = max(12, scale * 0.007)
            for y in stride(from: bounds.minY + spacing / 2, to: bounds.maxY, by: spacing) {
                for x in stride(from: spacing / 2, to: bounds.maxX, by: spacing) {
                    dots.addEllipse(in: CGRect(x: x - 1, y: y - 1, width: 2, height: 2))
                }
            }
            layer.fill(dots, with: .color(.cyan.opacity(back ? 0.32 : 0.44)))

            func project(_ p: V3) -> CGPoint? {
                guard let uv = panel.project(p, from: eye) else { return nil }
                return CGPoint(x: centerX + CGFloat(uv.x) * scale,
                               y: seam + (back ? -1 : 1) * CGFloat(uv.y) * scale)
            }
            if !back, let p = project(V3(0, 0, floorDepth)) {
                let r = (a * 1.32) * scale
                layer.fill(Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r * 0.68,
                                                  width: 2 * r, height: 1.36 * r)),
                           with: .color(.black.opacity(0.55)))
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
                layer.fill(polygon, with: .color(colors[i]))
                layer.stroke(polygon, with: .color(.white.opacity(0.8)), lineWidth: 1.0)
            }
        }
    }
}
