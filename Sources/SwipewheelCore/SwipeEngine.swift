import Foundation

/// Turns mouse wheel notches into one touchpad-like swipe.
///
/// The swipe speeds up like a real finger and lifts while still moving, so iOS does the glide
/// or the page snap itself. All times are milliseconds, all distances are pixels.
/// The engine knows nothing about events or clocks, which keeps it easy to test.
public struct SwipeEngine {
    public struct Config: Equatable {
        /// Speed at lift for one or two notches. Below roughly 800 px/s, feeds spring back.
        public var flickSpeed = 1500.0
        /// Speed while rolling steadily. Kept low so that one roll stays within one page.
        public var rollSpeed = 1050.0
        /// Speed while spinning the wheel fast, for long lists.
        public var fastSpeed = 3000.0
        public var rampMs = 60.0
        /// How long after the last notch the finger lifts.
        public var holdMs = 100.0
        public var maxHoldMs = 130.0
        /// Leftover notches of a roll that already flicked are ignored while the page settles.
        public var sameRollMs = 220.0
        public var settleMs = 350.0

        public init() {}

        /// `strength` 1 is the tuned default. Steady rolls keep their speed, so that no strength skips a page.
        public init(strength: Double) {
            flickSpeed *= strength
            fastSpeed *= strength
        }
    }

    public enum Output: Equatable {
        case began(Int)
        case changed(Int)
        case ended
    }

    public var config: Config
    /// True from the first notch until the finger lifts.
    public private(set) var isActive = false

    private var isDown = false
    private var velocity = 0.0
    private var direction = 0.0
    private var remainder = 0.0
    private var lastTick = 0.0
    private var lastNotch = -1e9
    private var liftAt = 0.0
    private var liftedAt = -1e9
    private var gaps: [Double] = []
    private var notchCount = 0

    public init(config: Config = Config()) {
        self.config = config
    }

    private var averageGap: Double? {
        gaps.isEmpty ? nil : gaps.reduce(0, +) / Double(gaps.count)
    }

    private var targetVelocity: Double {
        guard notchCount > 2, let gap = averageGap else { return config.flickSpeed }
        // 60 ms between notches or slower is a steady roll, 20 ms is a full spin.
        let spin = min(max((60 - gap) / 40, 0), 1)
        return config.rollSpeed + (config.fastSpeed - config.rollSpeed) * spin
    }

    /// Adds one wheel notch. `direction` is 1 or -1.
    /// Returns false when the notch is only the tail of a roll that already flicked.
    @discardableResult
    public mutating func notch(_ direction: Double, at time: Double) -> Bool {
        if !isActive, direction == self.direction,
           time - lastNotch < config.sameRollMs, time - liftedAt < config.settleMs {
            lastNotch = time
            return false
        }
        if !isActive || direction != self.direction {
            if !isActive { lastTick = time }
            isActive = true
            self.direction = direction
            velocity = 0
            remainder = 0
            notchCount = 0
            gaps = []
        } else {
            // Averaging three gaps keeps a single odd one from jerking the speed.
            gaps.append(time - lastNotch)
            if gaps.count > 3 { gaps.removeFirst() }
        }
        notchCount += 1
        lastNotch = time
        liftAt = time + min(max((averageGap ?? 0) * 1.35, config.holdMs), config.maxHoldMs)
        return true
    }

    /// Advances the swipe. Call once per frame while `isActive`.
    public mutating func tick(_ time: Double) -> [Output] {
        guard isActive else { return [] }
        let elapsed = min(max(time - lastTick, 0), 34) // a late frame never becomes a jump
        lastTick = max(lastTick, time)

        let target = targetVelocity
        let step = max(target, config.flickSpeed) / config.rampMs * elapsed
        let previous = velocity
        velocity = velocity < target ? min(velocity + step, target) : max(velocity - step / 2, target)
        remainder += direction * (previous + velocity) / 2 * elapsed / 1000

        var output: [Output] = []
        let pixels = Int(remainder.rounded(.towardZero))
        if pixels != 0 {
            remainder -= Double(pixels)
            output.append(isDown ? .changed(pixels) : .began(pixels))
            isDown = true
        }
        if time >= liftAt {
            if isDown {
                output.append(.ended)
                liftedAt = time
            }
            reset()
        }
        return output
    }

    /// Drops the current swipe without lifting, for when the cursor leaves the window.
    public mutating func reset() {
        isActive = false
        isDown = false
        velocity = 0
        remainder = 0
    }
}
