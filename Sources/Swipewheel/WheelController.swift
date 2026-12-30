import AppKit
import SwipewheelCore

/// Catches wheel notches over iPhone Mirroring and hands them to the player.
/// Everything here runs on the main thread. While iPhone Mirroring is closed, nothing is intercepted.
final class WheelController {
    enum Status: Equatable { case off, needsPermission, needsTrackpad, waiting, active }

    var onStatusChange: ((Status) -> Void)?
    private(set) var status = Status.off {
        didSet { if status != oldValue { onStatusChange?(status) } }
    }
    var isEnabled = true { didSet { refresh() } }
    var reversed = false
    var strength = 1.0 { didSet { player.update(config: .init(strength: strength)) } }

    private let player = SwipePlayer()
    private var window: MirroringWindow?
    private var tap: CFMachPort?
    private var tapSource: CFRunLoopSource?
    private var timer: Timer?

    func start() {
        let center = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.didLaunchApplicationNotification, NSWorkspace.didTerminateApplicationNotification, NSWorkspace.didWakeNotification] {
            center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in self?.refresh() }
        }
        refresh()
    }

    func refresh() {
        let app = NSRunningApplication.runningApplications(withBundleIdentifier: MirroringWindow.bundleID).first { !$0.isTerminated }
        let trusted = AXIsProcessTrusted()
        let trackpad = isEnabled && trusted && app != nil ? Trackpad.find() : nil
        window = trackpad == nil ? nil : app.flatMap { MirroringWindow.find(pid: $0.processIdentifier) }
        player.update(trackpad: trackpad, windowFrame: window?.frame ?? .zero)
        player.setAwake(trackpad != nil)

        if trackpad != nil { openTap() } else { closeTap() }
        status = !isEnabled ? .off
            : !trusted ? .needsPermission
            : app == nil ? .waiting
            : trackpad == nil ? .needsTrackpad
            : tap == nil ? .needsPermission : .active

        // Follow the window while mirroring runs, or watch for the permission to be granted.
        let interval: TimeInterval? = !isEnabled ? nil : !trusted ? 2 : app != nil ? 0.5 : nil
        if timer?.timeInterval != interval {
            timer?.invalidate()
            timer = interval.map { seconds in
                let timer = Timer(timeInterval: seconds, repeats: true) { [weak self] _ in self?.refresh() }
                RunLoop.main.add(timer, forMode: .common)
                return timer
            }
        }
    }

    private func openTap() {
        guard tap == nil else { return }
        let callback: CGEventTapCallBack = { _, type, event, context in
            let controller = Unmanaged<WheelController>.fromOpaque(context!).takeUnretainedValue()
            return controller.handle(type, event) ? nil : Unmanaged.passUnretained(event)
        }
        // The first tap in line, so other mouse tools never see the notches handled here.
        guard let port = CGEvent.tapCreate(tap: .cghidEventTap, place: .headInsertEventTap, options: .defaultTap,
                                           eventsOfInterest: 1 << CGEventType.scrollWheel.rawValue, callback: callback,
                                           userInfo: Unmanaged.passUnretained(self).toOpaque()) else { return }
        tap = port
        tapSource = CFMachPortCreateRunLoopSource(nil, port, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), tapSource, .commonModes)
    }

    private func closeTap() {
        guard let port = tap else { return }
        CGEvent.tapEnable(tap: port, enable: false)
        CFRunLoopRemoveSource(CFRunLoopGetMain(), tapSource, .commonModes)
        CFMachPortInvalidate(port)
        tap = nil
        tapSource = nil
    }

    /// Returns true when the event was used and must not reach any app.
    private func handle(_ type: CGEventType, _ event: CGEvent) -> Bool {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
            return false
        }
        let delta = event.getDoubleValueField(.scrollWheelEventFixedPtDeltaAxis1)
        let modifiers: CGEventFlags = [.maskShift, .maskCommand, .maskControl, .maskAlternate]
        guard type == .scrollWheel, delta != 0,
              event.getIntegerValueField(.eventSourceUnixProcessID) == 0, // real hardware only
              event.getIntegerValueField(.scrollWheelEventIsContinuous) == 0, // a wheel, not a touchpad
              event.flags.isDisjoint(with: modifiers),
              let window, window.isTopmost(at: event.location) else { return false }
        player.notch((delta > 0) == reversed ? -1 : 1)
        return true
    }
}
