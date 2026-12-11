// SPDX-License-Identifier: GPL-3.0-or-later
//
// The status menu keeps the line it opened with (PRD-R43, PLT-R540): the click on the status item asks for focus
// reads (PLT-R389) that can flip `paused(noTextFocus)` to `ready` while the menu tracks, and the one-click
// "type here anyway" line must not vanish under the pointer. The override and the menu's report use what the
// menu opened with. A permission answer still updates the open menu (PRD-R13, PLT-R721).

import AppModel
import CompatRules
import Foundation
import InputHost
import Testing

@testable import ShellCore

@Suite struct StatusMenuSessionTests {
    static let finder = BundleKey(rawValue: "com.example.Files")!
    static let frontmost = FrontmostAppStatus(
        bundle: finder, displayName: "Files", matrixStatus: nil, limitationNote: nil, learnMore: nil)

    static func line(_ state: HostState) -> StatusLine? {
        StatusLine.forState(
            state, holderHintKey: nil, appName: "Example", frontmostApp: frontmost, tapRecentlyReenabled: false)
    }

    static func model(_ state: HostState, mode: TypingMode = .vietnamese) -> MenuModel {
        MenuModel(
            statusLine: line(state), mode: mode, toggleHotkeyDisplay: "⌃⇧", method: .telex,
            frontmostApp: MenuModel.FrontmostAppMenu(bundle: finder, displayName: "Files", rule: .remember),
            appName: "Example", updateCheckEnabled: true)
    }

    static func focus(generation: UInt64, bundle: BundleKey = finder) -> FocusSnapshot {
        var focus = ReportFixtures.host().focus
        focus.generation = FocusGeneration(rawValue: generation)
        focus.app = FocusedApp(pid: 301, bundle: bundle, appVersion: nil, engine: .native)
        return focus
    }

    static func capture(_ state: HostState, generation: UInt64 = 7) -> StatusMenuCapture {
        StatusMenuCapture(
            model: model(state), state: state, focus: focus(generation: generation),
            decision: ReportFixtures.decision())
    }

    static let paused = HostState.paused(.noTextFocus)

    @Test func aStateChangeWhileTheMenuIsOpenKeepsTheOverrideTextFocusLineUntilTheMenuCloses() throws {
        var session = StatusMenuSession()
        let opened = session.open(Self.capture(Self.paused))
        let line = try #require(opened.statusLine)
        #expect(line.action == .overrideTextFocus(bundle: Self.finder))

        let ready = HostState.ready(.vietnamese)
        let rebuilt = session.refresh(Self.model(ready), state: ready)
        #expect(rebuilt.statusLine == line)
        #expect(Array(rebuilt.entries.prefix(2)) == [.status(line), .statusAction(line)])
        #expect(rebuilt.frontmostApp == opened.frontmostApp)
    }

    @Test func itemsBelowTheStatusLineFollowTheLiveState() {
        var session = StatusMenuSession()
        _ = session.open(Self.capture(Self.paused))
        let rebuilt = session.refresh(Self.model(.ready(.english), mode: .english), state: .ready(.english))
        #expect(rebuilt.mode == .english)
    }

    @Test func afterCloseTheNextOpenShowsTheCurrentState() {
        var session = StatusMenuSession()
        _ = session.open(Self.capture(Self.paused))
        session.close()
        let ready = HostState.ready(.vietnamese)
        #expect(session.refresh(Self.model(ready), state: ready).statusLine == nil)
        #expect(session.open(Self.capture(ready)).statusLine == nil)
        #expect(session.capture?.state == ready)
    }

    @Test func aPermissionAnswerStillUpdatesTheOpenMenu() {
        // PRD-R13: "an answer that changes the state updates the open menu and the icon".
        var session = StatusMenuSession()
        _ = session.open(Self.capture(Self.paused))
        let revoked = session.refresh(Self.model(.noPermission), state: .noPermission)
        #expect(revoked.statusLine == Self.line(.noPermission))

        _ = session.open(Self.capture(.noPermission))
        let granted = HostState.ready(.vietnamese)
        #expect(session.refresh(Self.model(granted), state: granted).statusLine == nil)
    }

    @Test func aSecureInputAnswerStillUpdatesTheOpenMenu() {
        // PRD-R13, PLT-R395: the secure-input poll of the menu open is an open-time check too.
        var session = StatusMenuSession()
        _ = session.open(Self.capture(Self.paused))
        let secure = HostState.paused(.secureInput(nil))
        #expect(session.refresh(Self.model(secure), state: secure).statusLine == Self.line(secure))

        _ = session.open(Self.capture(secure))
        let ready = HostState.ready(.vietnamese)
        #expect(session.refresh(Self.model(ready), state: ready).statusLine == nil)
    }

    @Test func refreshWithoutAnOpenMenuIsTheLiveModel() {
        let session = StatusMenuSession()
        let ready = HostState.ready(.vietnamese)
        #expect(session.refresh(Self.model(Self.paused), state: Self.paused) == Self.model(Self.paused))
        #expect(session.refresh(Self.model(ready), state: ready).statusLine == nil)
    }

    @Test func theOverrideUsesTheSnapshotCapturedAtOpen() throws {
        // PLT-R540: the strategy kept in the override is the one of the paused element, not of what the focus
        // read found while the menu tracked.
        var session = StatusMenuSession()
        _ = session.open(Self.capture(Self.paused, generation: 7))
        _ = session.refresh(Self.model(.ready(.vietnamese)), state: .ready(.vietnamese))
        session.close()  // AppKit sends the item's action after the menu closed
        let focus = try #require(session.focusForOverride(of: Self.finder))
        #expect(focus.generation == FocusGeneration(rawValue: 7))
        #expect(session.focusForOverride(of: BundleKey(rawValue: "com.example.Other")!) == nil)
        #expect(StatusMenuSession().focusForOverride(of: Self.finder) == nil)
    }

    @Test func aReportFromTheOpenMenuCarriesTheStateCapturedAtOpen() {
        // PRD-R43 "Báo lỗi...": the report names the paused state and element the user saw, while the rest of
        // the host context (permissions, sources, tap, conflicts) is read when the report starts.
        var session = StatusMenuSession()
        _ = session.open(Self.capture(Self.paused, generation: 7))
        session.close()
        var live = ReportFixtures.host(state: .ready(.vietnamese), decision: nil)
        live.focus = Self.focus(generation: 9, bundle: BundleKey(rawValue: "com.example.Other")!)
        let bound = session.reportContext(live)
        #expect(bound.state == Self.paused)
        #expect(bound.focus.generation == FocusGeneration(rawValue: 7))
        #expect(bound.focus.app?.bundle == Self.finder)
        #expect(bound.decision == ReportFixtures.decision())
        #expect(bound.tapEnabled == live.tapEnabled)
        #expect(bound.conflicts == live.conflicts)
    }

    /// PRD-R50, PRD-R52 (1.1.1): the update lines take the status line's place when no other line applies.
    static func model(_ state: HostState, update: UpdateStatus) -> MenuModel {
        var model = model(state)
        model.statusLine = StatusLine.forState(
            state, holderHintKey: nil, appName: "Example", frontmostApp: frontmost, tapRecentlyReenabled: false,
            update: update)
        return model
    }

    @Test func anOpenMenuKeepsTheWaitingUpdateLineItOpenedWithAndAPermissionAnswerStillReplacesIt() throws {
        // The opening click's focus reads can pause the host, whose line ranks above the update lines: the open
        // menu keeps the waiting line and its route E action. A permission answer still updates it (PRD-R13).
        let ready = HostState.ready(.vietnamese)
        let waiting = UpdateStatus.readyToInstall(version: "1.1.2")
        var session = StatusMenuSession()
        let opened = session.open(
            StatusMenuCapture(
                model: Self.model(ready, update: waiting), state: ready, focus: Self.focus(generation: 7),
                decision: nil))
        let line = try #require(opened.statusLine)
        #expect(line.action == .installWaitingUpdate)

        #expect(Self.model(Self.paused, update: waiting).statusLine != line)
        #expect(session.refresh(Self.model(Self.paused, update: waiting), state: Self.paused).statusLine == line)
        let revoked = session.refresh(Self.model(.noPermission, update: waiting), state: .noPermission)
        #expect(revoked.statusLine == Self.line(.noPermission))
    }

    @Test func aReportWithoutAnOpenedMenuKeepsTheLiveContext() {
        let live = ReportFixtures.host(state: .ready(.english))
        let bound = StatusMenuSession().reportContext(live)
        #expect(bound.state == .ready(.english))
        #expect(bound.focus.generation == live.focus.generation)
    }
}
