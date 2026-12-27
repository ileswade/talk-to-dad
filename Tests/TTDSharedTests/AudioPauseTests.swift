import XCTest
@testable import TTDShared

final class AudioPauseTests: XCTestCase {
    func testPauseCancelsScheduledSpeechAndListeningEvenAfterResume() {
        var state = AudioPauseState()
        let beforePause = state.generation
        XCTAssertTrue(state.allows(beforePause))
        state.setPaused(true)
        XCTAssertFalse(state.allows(beforePause))
        state.setPaused(false)
        XCTAssertFalse(state.allows(beforePause), "Resume must not revive scheduled pre-pause audio")
        XCTAssertTrue(state.allows(state.generation))
    }
    func testSavedPauseStartsSilentAndRepeatedCommandsAreIdempotent() {
        var state = AudioPauseState(isPaused: true)
        XCTAssertFalse(state.allows(state.generation))
        let token = state.generation
        state.setPaused(true)
        XCTAssertEqual(token, state.generation)
        state.setPaused(false)
        let resumed = state.generation
        state.setPaused(false)
        XCTAssertEqual(resumed, state.generation)
        XCTAssertTrue(state.allows(resumed))
    }
}
