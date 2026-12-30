import Testing
@testable import SwipewheelCore

private struct Result {
    var steps: [Int] = []
    var swipes = 0
    var liftDelay = 0.0
    var liftSpeed = 0.0
    var distance: Int { abs(steps.reduce(0, +)) }
}

/// Plays notches (in ms) through the engine at 60 frames per second.
private func play(_ notches: [Double], directions: [Double]? = nil, stallAt: Double? = nil, strength: Double = 1) -> Result {
    var engine = SwipeEngine(config: .init(strength: strength))
    var queue = Array(notches.enumerated())
    var result = Result()
    var time = 0.0
    while time < notches.last! + 1000 {
        while let next = queue.first, next.element <= time {
            engine.notch(directions?[next.offset] ?? -1, at: next.element)
            queue.removeFirst()
        }
        for output in engine.tick(time) {
            switch output {
            case .began(let pixels), .changed(let pixels): result.steps.append(pixels)
            case .ended:
                result.swipes += 1
                result.liftDelay = time - notches.last!
                result.liftSpeed = Double(result.steps.suffix(2).reduce(0, +)) / (2000.0 / 60) * 1000
            }
        }
        if let stall = stallAt, abs(time - stall) < 9 { time += 120 } else { time += 1000.0 / 60 }
    }
    #expect(!engine.isActive, "the finger must always lift")
    return result
}

private func steady(_ count: Int, gap: Double) -> [Double] { (0..<count).map { Double($0) * gap } }

/// Height of the iPhone Mirroring window the defaults were tuned on.
private let page = 720

@Test func oneNotchIsAFlick() {
    let result = play([0])
    #expect(result.swipes == 1)
    #expect(abs(result.liftSpeed) >= 1400)
    #expect(result.liftDelay < 120)
    let speeds = result.steps.map(abs)
    #expect(speeds == speeds.sorted(), "speeds up like a finger")
}

@Test(arguments: 2...7) func aRollStaysOnOnePage(count: Int) {
    let result = play(steady(count, gap: 78))
    #expect(result.swipes == 1)
    #expect(result.distance < page)
    #expect(abs(result.liftSpeed) >= 1000)
    #expect(result.liftDelay < 135)
}

@Test func spinningFastScrollsFaster() {
    #expect(abs(play(steady(14, gap: 25)).liftSpeed) > 2300)
}

@Test func turningAroundRespondsAtOnce() {
    let result = play([0, 50, 100, 150], directions: [-1, -1, 1, 1])
    #expect(result.swipes == 1)
    #expect(result.liftSpeed > 1000)
}

@Test func aLateFrameDoesNotJump() {
    #expect(play([0, 78, 156], stallAt: 100).steps.map(abs).max()! <= 51)
}

@Test func separateNotchesAreSeparateSwipes() {
    #expect(play([0, 600]).swipes == 2)
}

@Test(arguments: [0.7, 1.3]) func strengthLimitsStillTurnOnePage(strength: Double) {
    #expect(abs(play([0], strength: strength).liftSpeed) >= 900)
    #expect(play(steady(7, gap: 78), strength: strength).distance < page)
}

/// Wheel rolls recorded from a real mouse. Gaps inside one roll reach 200 ms.
@Test func recordedRollsDoNotSkipPages() {
    let rolls: [[Double]] = [
        [0, 62, 183, 213, 317],
        [0, 48, 102, 148, 210, 333, 398],
        [0, 50, 131, 207, 275, 344],
        [0, 109, 185, 240, 373, 576, 700, 872],
        [0, 36, 103, 141, 240, 326, 422],
        [0, 133, 248, 410, 467, 547, 629, 727],
        [0, 104, 161, 235, 284, 339, 408],
        [0, 38],
        [0, 60, 243, 390, 429, 457, 501],
        [0, 115, 205, 256, 325, 408],
        [0, 37, 125, 174, 234, 314],
        [0, 30, 55, 115, 194, 290],
        [0, 111, 162, 254, 314, 440, 549, 671, 840],
        [0, 106, 224, 488, 537, 603],
        [0, 40, 132, 221, 362, 496, 625],
        [0, 155, 251, 301, 370, 415, 474, 550, 642],
        [0, 71, 135, 275, 354, 417, 510, 617, 695],
        [0, 40, 112, 232, 382, 460],
    ]
    for roll in rolls {
        let swipes = play(roll).swipes
        #expect(swipes == 1 || (roll.last! >= 600 && swipes == 2), "\(roll) gave \(swipes) swipes")
    }
}
