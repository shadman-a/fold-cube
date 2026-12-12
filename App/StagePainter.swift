import SwiftUI

enum StagePainter {
    static let faces: [[Int]] = [[0,3,2,1], [4,5,6,7], [0,4,7,3],
                                [1,2,6,5], [3,7,6,2], [0,1,5,4]]
    static let normals: [V3] = [V3(0,0,-1), V3(0,0,1), V3(-1,0,0),
                                V3(1,0,0), V3(0,1,0), V3(0,-1,0)]
    static let colors: [Color] = [.blue, .cyan, .indigo, .blue, .mint, .teal]

    static func draw(_ context: GraphicsContext, size: CGSize, camera: V3,
                     opening: Double, hinge: CGRect?, occlusions: [CGRect], avatar: AvatarMotion?) {
        guard size.width > 1, size.height > 1 else { return }
        let stage = FoldedStage(opening: opening,
                                split: Double((hinge?.midY ?? size.height / 2) / size.height))
        let seam = size.height * CGFloat(stage.split)
        let lens = occlusions.first { $0.midY > 0 && $0.midY < seam }
            .map { SIMD2(Double($0.midX / size.width), Double($0.midY / size.height)) }
        let eye = stage.viewer(camera, lensFraction: lens)
        // Keep the sculpture compact even if the two viewports are uneven.
        let a = min(0.016, stage.floorDepth * 0.23)
        let floorDepth = stage.cubeDepth
        let yaw = 0.47
        func rotate(_ p: V3) -> V3 {
            V3(p.x * cos(yaw) + p.z * sin(yaw), p.y, -p.x * sin(yaw) + p.z * cos(yaw))
        }
        let corners = [V3(-a,-a,-a), V3(a,-a,-a), V3(a,a,-a), V3(-a,a,-a),
                       V3(-a,-a,a), V3(a,-a,a), V3(a,a,a), V3(-a,a,a)]
        let vertices = corners.map { rotate($0) + V3(0, a, floorDepth) }

        for back in [true, false] {
            let panel = TabletopPanel(back: back, opening: stage.opening)
            let bounds = CGRect(x: 0, y: back ? 0 : seam, width: size.width,
                                height: back ? seam : size.height - seam)
            var layer = context
            layer.clip(to: Path(bounds))
            layer.fill(Path(bounds), with: .color(back ? Color(red: 0.045, green: 0.063, blue: 0.11) :
                                                          Color(red: 0.023, green: 0.038, blue: 0.064)))
            func project(_ p: V3) -> CGPoint? {
                guard let uv = panel.project(p, from: eye) else { return nil }
                let px = stage.screenPoint(uv, back: back, width: Double(size.width),
                                           height: Double(size.height))
                return CGPoint(x: CGFloat(px.x), y: CGFloat(px.y))
            }
            // One shared floor extends behind the physical crease, rather than
            // drawing two unrelated screen-space patterns.
            var dots = Path()
            for row in -26...13 {
                for col in -12...12 {
                    guard let p = project(V3(Double(col) * 0.007, 0, Double(row) * 0.007)),
                          bounds.insetBy(dx: -2, dy: -2).contains(p) else { continue }
                    let d: CGFloat = row < 0 ? 1.4 : 2.0
                    dots.addEllipse(in: CGRect(x: p.x - d / 2, y: p.y - d / 2, width: d, height: d))
                }
            }
            layer.fill(dots, with: .color(.cyan.opacity(back ? 0.30 : 0.44)))

            if !back {
                var shadow = Path()
                for i in 0..<40 {
                    let angle = Double(i) * 2 * .pi / 40
                    let radius = a * 1.39
                    guard let p = project(V3(cos(angle) * radius, 0,
                                             floorDepth + sin(angle) * radius)) else { continue }
                    if i == 0 { shadow.move(to: p) } else { shadow.addLine(to: p) }
                }
                shadow.closeSubpath()
                layer.fill(shadow, with: .color(.black.opacity(0.55)))
            }
            if let avatar {
                AvatarPainter.draw(layer, at: floorDepth, motion: avatar, project: project)
                continue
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
