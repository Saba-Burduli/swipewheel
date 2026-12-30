import Darwin

/// Milliseconds on the system's monotonic clock.
enum Clock {
    private static let timebase: mach_timebase_info_data_t = {
        var info = mach_timebase_info_data_t()
        mach_timebase_info(&info)
        return info
    }()

    static var now: Double { Double(mach_absolute_time()) * Double(timebase.numer) / Double(timebase.denom) / 1e6 }

    static func ticks(_ ms: Double) -> UInt64 { UInt64(ms * 1e6 * Double(timebase.denom) / Double(timebase.numer)) }
}
