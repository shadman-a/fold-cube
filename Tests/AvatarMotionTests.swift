import XCTest
@testable import FoldCubeGeometry

final class AvatarMotionTests: XCTestCase {
    func testExpressionControlMovesDistinctFeatures() {
        let neutral = AvatarMotion()
        var live = neutral
        live.follow(AvatarMotion(jaw: 1, blinkLeft: 1, blinkRight: 0, smile: 0.8, brow: 0.5), amount: 1)
        XCTAssertGreaterThan(live.mouthHeight, neutral.mouthHeight)
        XCTAssertGreaterThan(live.mouthHalfWidth, neutral.mouthHalfWidth)
        XCTAssertLessThan(live.eyeHeight(left: true), neutral.eyeHeight(left: true))
        XCTAssertEqual(live.eyeHeight(left: false), neutral.eyeHeight(left: false))
    }

    func testSmoothingClampsBadSamplesAndReturnsToNeutral() {
        var live = AvatarMotion()
        live.follow(AvatarMotion(jaw: 2, blinkLeft: -1, blinkRight: .infinity, smile: .nan, brow: 0.6),
                    amount: 0.5)
        XCTAssertEqual(live.jaw, 0.5)
        XCTAssertEqual(live.blinkLeft, 0)
        XCTAssertEqual(live.blinkRight, 0)
        XCTAssertEqual(live.smile, 0)
        XCTAssertEqual(live.brow, 0.3)
        live.follow(AvatarMotion(), amount: 1)
        XCTAssertEqual(live, AvatarMotion())
    }
}
