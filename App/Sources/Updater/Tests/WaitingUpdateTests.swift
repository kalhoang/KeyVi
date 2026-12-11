// SPDX-License-Identifier: GPL-3.0-or-later
//
// PRD-R50, PLT-R1105 (amended 2026-11-23, 1.1.1): the waiting-update state behind the menu's status line, as a
// pure value fed by the Sparkle delegate (design 4.2 and 7.1).

#if UPDATER_TESTS
import Testing

@Suite struct WaitingUpdateTests {
    @Test("A hand-back or Install on Quit starts the line; the install, Skip, a failed session or a fetch ends it")
    func transitions() {
        let waiting = WaitingUpdate().applying(.handedBackForQuit(version: "1.1.2"))
        #expect(waiting.version == "1.1.2")
        for end: WaitingUpdate.Event in [.installStarting, .userSkipped, .sessionFailed, .appcastFetched] {
            #expect(waiting.applying(end).version == nil, "\(end)")
        }
        let automatic = WaitingUpdate().applying(.appcastFetched).applying(.handedBackForQuit(version: "1.1.3"))
        #expect(automatic.version == "1.1.3", "an automatic session fetches the appcast before it hands back")
        #expect(WaitingUpdate().applying(.userChoseInstallOnQuit(version: "1.1.2")).version == "1.1.2")
        #expect(waiting.applying(.handedBackForQuit(version: "1.1.3")).version == "1.1.3", "the newest staged one")
        #expect(WaitingUpdate().applying(.installStarting).version == nil)
        #expect(WaitingUpdate().version == nil)
    }

    @Test("An empty version still waits; the status line decides not to show it")
    func anEmptyVersionStillWaits() {
        #expect(WaitingUpdate().applying(.handedBackForQuit(version: "")).version == "")
    }
}
#endif
