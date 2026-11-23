// SPDX-License-Identifier: GPL-3.0-or-later
//
// Route E of the 1.1.1 update UX (PRD-R50, PLT-R1105, design 6.1): the waiting line asks that the next update
// prompt of its own check install at once. Only a user-initiated prompt at stage `installing` for an installable
// item is answered; everything else, among them the window that Sparkle shows by itself for a critical update
// (PRD-R54), falls back to Sparkle's standard window.

#if UPDATER_TESTS
import Sparkle
import Testing

@MainActor
@Suite struct DirectInstallRequestTests {
    func reply(
        _ request: DirectInstallRequest, stage: SPUUserUpdateStage = .installing, userInitiated: Bool = true,
        informationOnly: Bool = false
    ) -> SPUUserUpdateChoice? {
        request.reply(stage: stage, userInitiated: userInitiated, informationOnly: informationOnly)
    }

    @Test("Install only when armed, user-initiated, at stage installing; the request is consumed")
    func repliesInstallOnlyWhenArmedAtTheInstallingStage() {
        let request = DirectInstallRequest()
        #expect(!request.isArmed)
        #expect(reply(request) == nil, "not armed: Sparkle's window")
        request.arm()
        #expect(request.isArmed)
        #expect(reply(request) == .install)
        #expect(!request.isArmed)
        #expect(reply(request) == nil, "one-shot")
    }

    @Test(
        "Another stage falls back to the window and disarms",
        arguments: [SPUUserUpdateStage.notDownloaded, .downloaded])
    func anotherStageFallsBackToTheWindow(stage: SPUUserUpdateStage) {
        let request = DirectInstallRequest()
        request.arm()
        #expect(reply(request, stage: stage) == nil)
        #expect(!request.isArmed)
        #expect(!request.isInstallingDirectly)
    }

    @Test("PRD-R54: a prompt Sparkle starts by itself (critical update, reminder) is never answered")
    func aScheduledPromptNeverInstalls_PRDR54() {
        let request = DirectInstallRequest()
        request.arm()
        #expect(reply(request, userInitiated: false) == nil)
        #expect(!request.isArmed)
    }

    @Test("An information-only item is never installed (SPUUserDriver.h)")
    func anInformationOnlyItemNeverInstalls() {
        let request = DirectInstallRequest()
        request.arm()
        #expect(reply(request, informationOnly: true) == nil)
        #expect(!request.isArmed)
    }

    @Test("The end of the session disarms")
    func theSessionEndDisarms() {
        let request = DirectInstallRequest()
        request.arm()
        request.sessionEnded()
        #expect(!request.isArmed)
        #expect(reply(request) == nil)
    }

    @Test("No release notes are fetched from the install reply until the session ends")
    func releaseNotesWaitForTheSessionEnd() {
        let request = DirectInstallRequest()
        #expect(!request.isInstallingDirectly)
        request.arm()
        _ = reply(request)
        #expect(request.isInstallingDirectly)
        request.sessionEnded()
        #expect(!request.isInstallingDirectly)
    }
}
#endif
