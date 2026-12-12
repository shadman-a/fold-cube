import Foundation

/// A small, device-only expression rig. The neutral/filtered coefficient approach
/// is adapted from Ghostlight (Nyllon LLC, MIT; see ThirdParty).
struct AvatarMotion: Equatable {
    var jaw = 0.0
    var blinkLeft = 0.0
    var blinkRight = 0.0
    var smile = 0.0
    var brow = 0.0

    mutating func follow(_ sample: AvatarMotion, amount: Double = 0.52) {
        let alpha = amount.isFinite ? min(1, max(0, amount)) : 0
        func blend(_ from: Double, _ to: Double) -> Double {
            let target = to.isFinite ? min(1, max(0, to)) : 0
            return from + alpha * (target - from)
        }
        jaw = blend(jaw, sample.jaw)
        blinkLeft = blend(blinkLeft, sample.blinkLeft)
        blinkRight = blend(blinkRight, sample.blinkRight)
        smile = blend(smile, sample.smile)
        brow = blend(brow, sample.brow)
    }

    var mouthHeight: Double { 0.0011 + jaw * 0.0045 }
    var mouthHalfWidth: Double { 0.006 + smile * 0.003 }
    func eyeHeight(left: Bool) -> Double {
        0.00018 + 0.0023 * (1 - (left ? blinkLeft : blinkRight))
    }
}
