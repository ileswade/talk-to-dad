/// Invalidates delayed audio work when pausing or resuming. Resume never revives old work.
public struct AudioPauseState {
    public private(set) var isPaused: Bool
    public private(set) var generation: UInt64 = 0
    public init(isPaused: Bool = false) { self.isPaused = isPaused }
    public mutating func setPaused(_ paused: Bool) {
        guard paused != isPaused else { return }
        generation &+= 1
        isPaused = paused
    }
    public func allows(_ token: UInt64) -> Bool { !isPaused && token == generation }
}
