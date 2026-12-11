// SPDX-License-Identifier: GPL-3.0-or-later
//
// PRD-R52 (amended 2026-11-23, 1.1.1): the "updated" line of the menu for 24 hours after an update. An update is a
// changed version whose build did not go down; a fresh install, a downgrade or a permission screen after the update
// shows nothing; a clock before the start ends the line for good.

import Foundation
import SettingsStore
import TestSupport
import Testing

@testable import InputHost

@Suite("The updated line (PRD-R52, 1.1.1)")
struct UpdatedNoticeTests {
    let store = InMemoryKeyValueStore()
    let t0 = Date(timeIntervalSince1970: 1_795_000_000)

    var notice: UpdatedNotice { UpdatedNotice(store: store) }

    @Test func aFirstLaunchIsNotAnUpdate() {
        #expect(notice.noteLaunch(.firstLaunch, build: 1_010_100) == false)
        #expect(store.integer(forKey: UpdatedNotice.lastBuildKey) == 1_010_100)
    }

    @Test func aChangedVersionWithoutAStoredBuildIsAnUpdate() {
        #expect(notice.noteLaunch(.versionChanged, build: 1_010_100), "1.1.0 and earlier never stored a build")
    }

    @Test func aHigherBuildIsAnUpdateAndALowerOneADowngrade() {
        store.set(1_010_100, forKey: UpdatedNotice.lastBuildKey)
        #expect(notice.noteLaunch(.versionChanged, build: 1_010_200))
        #expect(notice.noteLaunch(.versionChanged, build: 1_010_100) == false, "a manual downgrade")
    }

    @Test func anEqualBuildWithAChangedVersionIsAnUpdate() {
        store.set(1_010_100, forKey: UpdatedNotice.lastBuildKey)
        #expect(notice.noteLaunch(.versionChanged, build: 1_010_100), "an older version ran in between")
    }

    @Test func theLineShowsFor24Hours() {
        notice.start(now: t0)
        #expect(notice.isShowing(now: t0))
        #expect(notice.isShowing(now: t0 + 86_399))
        #expect(notice.isShowing(now: t0 + 86_400) == false)
    }

    @Test func aClockSetBackEndsIt() {
        notice.start(now: t0)
        #expect(notice.isShowing(now: t0 - 1) == false)
        #expect(store.double(forKey: UpdatedNotice.sinceKey) == 0)
        #expect(notice.isShowing(now: t0 + 60) == false, "the line does not come back once the clock is right")
    }

    @Test func endStopsIt() {
        notice.start(now: t0)
        notice.end()
        #expect(notice.isShowing(now: t0 + 1) == false)
        #expect(store.double(forKey: UpdatedNotice.sinceKey) == 0)
    }

    @Test func theSameVersionKeepsTheLine() {
        notice.start(now: t0)
        #expect(notice.noteLaunch(.sameVersion, build: 1_010_100) == false)
        #expect(notice.isShowing(now: t0 + 3_600))
    }

    @Test func anyVersionChangeEndsThePreviousLine() {
        store.set(1_010_100, forKey: UpdatedNotice.lastBuildKey)
        notice.start(now: t0)
        #expect(notice.noteLaunch(.versionChanged, build: 1_010_200))
        #expect(notice.isShowing(now: t0 + 60) == false, "the new version's line waits for its self-check")
        notice.start(now: t0)
        #expect(notice.noteLaunch(.versionChanged, build: 1_010_100) == false)
        #expect(notice.isShowing(now: t0 + 60) == false, "a downgrade clears the line")
    }

    /// The composition root's one call when the QA-R42 self-check has decided (`evaluateSelfCheck`).
    @Test func aPassedSelfCheckOfAnUpdateStartsTheLine() {
        notice.selfCheckDecided(isUpdate: true, verdict: .passed, now: t0)
        #expect(store.double(forKey: UpdatedNotice.sinceKey) == t0.timeIntervalSince1970)
        #expect(notice.isShowing(now: t0 + 60))
    }

    @Test(
        "No other self-check decision starts the line",
        arguments: [
            (true, UpdateSelfCheck.Verdict.showPermissionScreen), (true, .pending), (false, .passed),
            (false, .showPermissionScreen),
        ])
    func noOtherDecisionStartsTheLine(isUpdate: Bool, verdict: UpdateSelfCheck.Verdict) {
        notice.selfCheckDecided(isUpdate: isUpdate, verdict: verdict, now: t0)
        #expect(store.double(forKey: UpdatedNotice.sinceKey) == 0, "QA-R42, PRD-R42: the permission screen, no line")
        #expect(notice.isShowing(now: t0 + 60) == false)
    }

    /// The line's action (`StatusLine.Action.showWhatsNew`): the changelog opens and the line ends (design 5 item 9).
    @Test func openingTheChangelogEndsTheLine() throws {
        let url = try #require(URL(string: "https://updates.example.test/en/changelog/#v1.1.1"))
        notice.start(now: t0)
        var opened: [URL] = []
        notice.openWhatsNew(url) { opened.append($0) }
        #expect(opened == [url])
        #expect(notice.isShowing(now: t0 + 60) == false)
    }
}
