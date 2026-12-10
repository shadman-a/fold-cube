import XCTest
@testable import FoldCubeGeometry

final class ProjectionTests: XCTestCase {
    func testHingePointMatchesAcrossBothPanels() throws {
        for opening in [60.0, 90, 135, 180] {
            let eye = V3(0.04, 0.02, 0.35)
            for right in [false, true] {
                let xy = try XCTUnwrap(Panel(right: right, opening: opening)
                    .project(V3(0, 0.02, 0), from: eye))
                XCTAssertEqual(xy.x, 0, accuracy: 1e-10)
                XCTAssertEqual(xy.y, 0.02, accuracy: 1e-10)
            }
        }
    }

    func testFlatPanelParallaxAndMirroring() throws {
        let panel = Panel(right: true, opening: 180)
        let left = Panel(right: false, opening: 180)
        let p = V3(0.01, 0, 0.045)
        let e = V3(0, 0, 0.35)
        let x = try XCTUnwrap(panel.project(p, from: e)).x
        XCTAssertGreaterThan(x, 0.01)
        XCTAssertEqual(try XCTUnwrap(left.project(p, from: e)).x, -x, accuracy: 1e-10)
        XCTAssertLessThan(try XCTUnwrap(panel.project(p, from: V3(0.08,0,0.35))).x, x)
    }

    func testPanelPointProjectsToItself() throws {
        let panel = Panel(right: true, opening: 90)
        let p = panel.horizontal * 0.05 + V3(0, -0.01, 0)
        let xy = try XCTUnwrap(panel.project(p, from: V3(0,0,0.35)))
        XCTAssertEqual(xy.x, 0.05, accuracy: 1e-10)
        XCTAssertEqual(xy.y, -0.01, accuracy: 1e-10)
    }

    func testRejectsInvalidRays() {
        let panel = Panel(right: true, opening: 180)
        XCTAssertNil(panel.project(V3(0,0,0.35), from: V3(0.02,0,0.35)))
        XCTAssertNil(panel.project(V3(0,0,0), from: V3(0,0,-0.35)))
    }
}

extension ProjectionTests {
    func testTabletopSeamSharedByBothScreenPlanes() throws {
        for opening in [90.0, 105, 115, 130, 170] {
            let eye = TabletopPanel.viewer(V3(0, 0, 0.32), opening: opening)
            for back in [true, false] {
                let uv = try XCTUnwrap(TabletopPanel(back: back, opening: opening)
                    .project(V3(0.025, 0, 0), from: eye))
                XCTAssertEqual(uv.x, 0.025, accuracy: 1e-10)
                XCTAssertEqual(uv.y, 0, accuracy: 1e-10)
            }
        }
    }

    func testTabletopFloorContactDoesNotSlideWithHead() throws {
        let floor = TabletopPanel(back: false, opening: 115)
        let foot = V3(0.012, 0, 0.038)
        for x in [-0.09, 0, 0.09] {
            let eye = TabletopPanel.viewer(V3(x, 0, 0.32), opening: 115)
            let uv = try XCTUnwrap(floor.project(foot, from: eye))
            XCTAssertEqual(uv.x, foot.x, accuracy: 1e-10)
            XCTAssertEqual(uv.y, foot.z, accuracy: 1e-10)
        }
    }

    func testTabletopShowsCubeOnBothPanelsAtReferenceAngle() throws {
        let opening = 115.0
        let eye = TabletopPanel.viewer(V3(0, 0, 0.32), opening: opening)
        let floor = TabletopPanel(back: false, opening: opening)
        let back = TabletopPanel(back: true, opening: opening)
        let top = V3(0, 0.055, 0.025)
        XCTAssertLessThan(try XCTUnwrap(floor.project(top, from: eye)).y, 0)
        XCTAssertGreaterThan(try XCTUnwrap(back.project(top, from: eye)).y, 0)
        let leaned = TabletopPanel.viewer(V3(0.07, 0, 0.32), opening: opening)
        XCTAssertLessThan(try XCTUnwrap(back.project(top, from: leaned)).x, 0)
    }
}
