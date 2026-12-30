import CoreGraphics
import IOKit

/// Sends touchpad-style scroll events in the name of a real trackpad.
/// iPhone Mirroring ignores phased scroll events whose sender is not a trackpad.
struct Trackpad: Equatable {
    let id: UInt64

    /// The built-in trackpad if there is one, otherwise any connected one.
    static func find() -> Trackpad? {
        var iterator: io_iterator_t = 0
        guard IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("AppleMultitouchDevice"), &iterator) == KERN_SUCCESS else { return nil }
        defer { IOObjectRelease(iterator) }
        var found: UInt64?
        while case let service = IOIteratorNext(iterator), service != 0 {
            defer { IOObjectRelease(service) }
            var id: UInt64 = 0
            guard IORegistryEntryGetRegistryEntryID(service, &id) == KERN_SUCCESS else { continue }
            let builtIn = IORegistryEntryCreateCFProperty(service, "MT Built-In" as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue() as? Bool
            if builtIn == true { return Trackpad(id: id) }
            if found == nil { found = id }
        }
        return found.map(Trackpad.init)
    }

    private enum Phase: Int64 { case none = 0, began = 1, changed = 2, ended = 4, cancelled = 8, mayBegin = 128 }
    private static let senderField = CGEventField(rawValue: 87)! // not in the public headers

    func begin(_ pixels: Int) {
        // A finger touching down stops whatever glide is still running on the iPhone.
        post(0, .none, momentumEnded: true)
        post(0, .mayBegin)
        post(0, .cancelled)
        post(0, .mayBegin)
        post(pixels, .began)
    }
    func move(_ pixels: Int) { post(pixels, .changed) }
    func lift() { post(0, .ended) }

    private func post(_ pixels: Int, _ phase: Phase, momentumEnded: Bool = false) {
        guard let event = CGEvent(scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 2, wheel1: Int32(pixels), wheel2: 0, wheel3: 0) else { return }
        let delta = Double(pixels)
        event.setIntegerValueField(.scrollWheelEventIsContinuous, value: 1)
        // The line delta goes first: writing it makes the system recompute the other two.
        event.setIntegerValueField(.scrollWheelEventDeltaAxis1, value: Int64(pixels.signum()))
        event.setIntegerValueField(.scrollWheelEventPointDeltaAxis1, value: Int64(pixels))
        event.setDoubleValueField(.scrollWheelEventFixedPtDeltaAxis1, value: delta / 10)
        event.setDoubleValueField(.scrollWheelEventAcceleratedDeltaAxis1, value: delta)
        event.setDoubleValueField(.scrollWheelEventRawDeltaAxis1, value: delta)
        event.setIntegerValueField(Self.senderField, value: Int64(bitPattern: id))
        event.setIntegerValueField(.scrollWheelEventScrollPhase, value: phase.rawValue)
        event.setIntegerValueField(.scrollWheelEventMomentumPhase, value: momentumEnded ? 3 : 0)
        event.post(tap: .cghidEventTap)
    }
}
