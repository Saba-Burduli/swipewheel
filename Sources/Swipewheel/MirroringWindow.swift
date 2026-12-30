import AppKit

/// Finds the iPhone Mirroring window and tells whether a point is really on it.
struct MirroringWindow {
    static let bundleID = "com.apple.ScreenContinuity"

    let id: CGWindowID
    let frame: CGRect // global coordinates, origin at the top left

    static func find(pid: pid_t) -> MirroringWindow? {
        let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[CFString: Any]] ?? []
        return list.compactMap { info -> MirroringWindow? in
            guard info[kCGWindowOwnerPID] as? pid_t == pid, info[kCGWindowLayer] as? Int == 0,
                  let id = info[kCGWindowNumber] as? CGWindowID,
                  let bounds = info[kCGWindowBounds] as? NSDictionary,
                  let frame = CGRect(dictionaryRepresentation: bounds), min(frame.width, frame.height) > 200 else { return nil }
            return MirroringWindow(id: id, frame: frame)
        }.max { $0.frame.width * $0.frame.height < $1.frame.width * $1.frame.height }
    }

    func isTopmost(at point: CGPoint) -> Bool {
        guard frame.contains(point), let primary = NSScreen.screens.first else { return false }
        let flipped = NSPoint(x: point.x, y: primary.frame.height - point.y)
        return NSWindow.windowNumber(at: flipped, belowWindowWithWindowNumber: 0) == Int(id)
    }
}
