import CoreGraphics
import Foundation
import SwipewheelCore

/// Plays swipes on a real-time thread at the touchpad's own rate, and sleeps in between.
final class SwipePlayer {
    static let frameMs = 1000.0 / 60

    private let lock = NSLock()
    private let wake = DispatchSemaphore(value: 0)
    private var engine = SwipeEngine()
    private var trackpad: Trackpad?
    private var windowFrame = CGRect.zero
    private var activity: NSObjectProtocol?

    init() {
        let thread = Thread { [unowned self] in run() }
        thread.name = "Swipewheel player"
        thread.qualityOfService = .userInteractive
        thread.start()
    }

    func update(config: SwipeEngine.Config) { lock.withLock { engine.config = config } }
    func update(trackpad: Trackpad?, windowFrame: CGRect) {
        lock.withLock {
            self.trackpad = trackpad
            self.windowFrame = windowFrame
        }
    }

    func notch(_ direction: Double) {
        let starts = lock.withLock {
            let wasActive = engine.isActive
            return engine.notch(direction, at: Clock.now) && !wasActive
        }
        if starts { wake.signal() }
    }

    /// App Nap would delay frames, so opt out while iPhone Mirroring is running.
    func setAwake(_ awake: Bool) {
        if awake, activity == nil {
            activity = ProcessInfo.processInfo.beginActivity(options: [.userInitiatedAllowingIdleSystemSleep, .latencyCritical], reason: "Smooth scrolling in iPhone Mirroring")
        } else if !awake, let current = activity {
            ProcessInfo.processInfo.endActivity(current)
            activity = nil
        }
    }

    private func run() {
        makeThreadRealTime()
        while true {
            wake.wait()
            var next = Clock.now + 1
            while playFrame(at: next) {
                next = max(next + Self.frameMs, Clock.now) // when late, skip ahead and never send a burst
            }
        }
    }

    /// Returns false once the swipe is over.
    private func playFrame(at time: Double) -> Bool {
        mach_wait_until(Clock.ticks(time))
        let cursor = CGEvent(source: nil)?.location ?? .zero
        let (output, trackpad, isActive) = lock.withLock {
            // Events go to whatever is under the cursor, so stop as soon as it leaves.
            if !windowFrame.contains(cursor) { engine.reset() }
            return (engine.tick(Clock.now), self.trackpad, engine.isActive)
        }
        for step in output {
            switch step {
            case .began(let pixels): trackpad?.begin(pixels)
            case .changed(let pixels): trackpad?.move(pixels)
            case .ended: trackpad?.lift()
            }
        }
        return isActive
    }

    private func makeThreadRealTime() {
        var policy = thread_time_constraint_policy_data_t(
            period: UInt32(Clock.ticks(Self.frameMs)), computation: UInt32(Clock.ticks(1)), constraint: UInt32(Clock.ticks(3)), preemptible: 1)
        let count = MemoryLayout<thread_time_constraint_policy_data_t>.size / MemoryLayout<integer_t>.size
        withUnsafeMutablePointer(to: &policy) {
            $0.withMemoryRebound(to: integer_t.self, capacity: count) {
                _ = thread_policy_set(pthread_mach_thread_np(pthread_self()), thread_policy_flavor_t(THREAD_TIME_CONSTRAINT_POLICY), $0, mach_msg_type_number_t(count))
            }
        }
    }
}
