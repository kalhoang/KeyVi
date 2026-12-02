// SPDX-License-Identifier: GPL-3.0-or-later
//
// `host.state` lines name the focus owner and, for a pause for no text focus, the AX facts the PLT-R386 gate
// decided on (PLT-R1206 amendment of 02/12/2026), from the focus snapshot the main thread already loads when it
// logs the change (PLT-R304: nothing is added on the tap). Metadata only (PLT-R901).

import AppModel
import Diagnostics
import Foundation
import TestSupport
import Testing

@testable import InputHost

@Suite("host.state log lines")
@MainActor
struct HostStateLogTests {
    static let powerPointPID: Int32 = 6_161
    static let powerPoint = "com.microsoft.Powerpoint"
    static let wordPID: Int32 = 6_162
    static let word = "com.microsoft.Word"
    static let canary = "KAL7731"

    /// An element that is not a text role and not editable, as Word's document in a user's 1.0.1 log. The
    /// tests pause in PowerPoint, whose shipped rule keeps `requireTextFocus: whenKnown`; Word's no longer gates
    /// (PLT-R386, 1.0.2).
    static func nonTextElement(
        identifier: String? = nil, domClasses: [String] = [], windowTitle: String? = nil, documentURL: String? = nil
    ) -> FocusAttributes {
        FocusAttributes(
            role: "AXGroup", subrole: nil, identifier: identifier, domClasses: domClasses, editable: false,
            ancestorRoles: ["AXScrollArea"], documentURL: documentURL, windowTitle: windowTitle)
    }

    static func focusApp(_ rig: HostRig, pid: Int32, bundle: String, attributes: FocusAttributes = nonTextElement()) {
        rig.processes.add(FakeProcessIdentityProvider.process(pid: pid, bundle: bundle))
        rig.ax.focus(pid: pid, attributes: attributes, notify: nil)
        rig.workspace.send(.applicationActivated(pid: pid))
        rig.settle()
    }

    static func focusPowerPoint(_ rig: HostRig, attributes: FocusAttributes = nonTextElement()) {
        focusApp(rig, pid: powerPointPID, bundle: powerPoint, attributes: attributes)
    }

    typealias StateLine = (from: HostStateCode, to: HostStateCode, context: HostStateContext)

    static func hostStateLines(_ rig: HostRig) -> [StateLine] {
        rig.logger.entries.compactMap { entry in
            guard case .hostState(let from, let to, let context) = entry.event else { return nil }
            return (from, to, context)
        }
    }

    /// The JSON line the diagnostics file gets for `event` (the production encoder's settings).
    static func jsonLine(_ event: LogEvent) throws -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        encoder.dateEncodingStrategy = .iso8601
        let record = LogRecord(event: event, level: .info, at: Date(timeIntervalSince1970: 0))
        return String(decoding: try encoder.encode(record), as: UTF8.self)
    }

    @Test func pausedForNoTextFocusLogsTheOwnerAndTheGateFacts() async throws {
        let rig = HostRig()
        await rig.start()
        defer { rig.stop() }
        Self.focusPowerPoint(rig)
        #expect(rig.controller.state == .paused(.noTextFocus))
        let line = try #require(Self.hostStateLines(rig).last)
        #expect(line.to == .paused(.noTextFocus))
        let record = LogRecord(
            event: .hostState(from: line.from, to: line.to, context: line.context), level: .info, at: .distantPast)
        #expect(
            record.fields == [
                "from": .string("readyVietnamese"), "to": .string("paused.noTextFocus"),
                "bundle": .string(Self.powerPoint), "ax": .string("available"), "role": .string("AXGroup"),
                "editable": .string("false"), "requireTextFocus": .string("whenKnown"),
                "rule": .string("office.microsoft.documents"),
            ])
    }

    /// PLT-R386 (1.0.1 user report of 02/12/2026): with the shipped rules, Word's non-text element does not pause,
    /// so no pause line is written for Word and it stays ready for Vietnamese.
    @Test func wordWithANonTextElementStaysReady() async throws {
        let rig = HostRig()
        await rig.start()
        defer { rig.stop() }
        Self.focusApp(rig, pid: Self.wordPID, bundle: Self.word)
        #expect(rig.controller.state == .ready(.vietnamese))
        #expect(!Self.hostStateLines(rig).contains { $0.to == .paused(.noTextFocus) })
    }

    @Test func everyLineNamesTheOwnerAndOnlyTheNoTextFocusPauseCarriesAXFacts() async throws {
        let rig = HostRig()
        await rig.start()
        defer { rig.stop() }
        Self.focusPowerPoint(rig)
        rig.ax.focus(
            pid: Self.powerPointPID,
            attributes: FocusAttributes(
                role: "AXTextArea", subrole: nil, identifier: nil, domClasses: [], editable: true, ancestorRoles: [],
                documentURL: nil, windowTitle: nil),
            notify: .focusedElementChanged, element: 1)
        rig.settle()
        #expect(rig.controller.state == .ready(.vietnamese))
        let lines = Self.hostStateLines(rig)
        #expect(lines.count >= 3, "starting, into the pause, out of it")
        let editor = BundleKey(rawValue: HostRig.editorBundle)
        let owner = BundleKey(rawValue: Self.powerPoint)
        #expect(lines.first?.context == HostStateContext(bundle: editor), "the launch line names the editor")
        let last = try #require(lines.last)
        #expect(last.from == .paused(.noTextFocus) && last.to == .readyVietnamese)
        #expect(last.context == HostStateContext(bundle: owner), "leaving the pause names the owner, no AX facts")
        for line in lines where line.to != .paused(.noTextFocus) { #expect(line.context.textFocus == nil) }
    }

    /// PLT-R901: what the element or the window holds never reaches the line, only the role constants.
    @Test func titlesValuesIdentifiersAndURLsNeverReachTheLine() async throws {
        let rig = HostRig()
        await rig.start()
        defer { rig.stop() }
        rig.field.reset(text: "đá " + Self.canary + " gõ thử")
        Self.focusPowerPoint(
            rig,
            attributes: Self.nonTextElement(
                identifier: "doc-" + Self.canary, domClasses: ["class-" + Self.canary],
                windowTitle: "Báo cáo " + Self.canary + ".docx",
                documentURL: "https://canary.example/" + Self.canary))
        #expect(rig.controller.state == .paused(.noTextFocus))
        let line = try #require(Self.hostStateLines(rig).last)
        let json = try Self.jsonLine(.hostState(from: line.from, to: line.to, context: line.context))
        #expect(json.contains("\"role\":\"AXGroup\""))
        for secret in [Self.canary, "canary.example", "gõ thử", "Báo cáo", "AXScrollArea"] {
            #expect(!json.contains(secret), "the host.state line contains \(secret)")
        }
    }

    /// A non-text element in an app without a rule, as a Finder file list: the defaults block it too.
    static func focusList(_ rig: HostRig, pid: Int32, bundle: String) {
        rig.processes.add(FakeProcessIdentityProvider.process(pid: pid, bundle: bundle))
        rig.ax.focus(
            pid: pid,
            attributes: FocusAttributes(
                role: "AXList", subrole: nil, identifier: nil, domClasses: [], editable: false, ancestorRoles: [],
                documentURL: nil, windowTitle: nil),
            notify: nil)
        rig.workspace.send(.applicationActivated(pid: pid))
        rig.settle()
    }

    static func focusPowerPointElement(_ rig: HostRig, role: String, element: UInt16) {
        rig.ax.focus(
            pid: powerPointPID,
            attributes: FocusAttributes(
                role: role, subrole: nil, identifier: nil, domClasses: [], editable: false, ancestorRoles: [],
                documentURL: nil, windowTitle: nil),
            notify: .focusedElementChanged, element: element)
        rig.settle()
    }

    /// Cmd+Tab from a paused Finder window into a paused PowerPoint: the state does not change, but the log must
    /// name PowerPoint and the role it reported, not keep blaming Finder (PLT-R1206 amendment of 02/12/2026).
    @Test func aPauseThatMovesToAnotherAppNamesTheNewOwner() async throws {
        let rig = HostRig()
        await rig.start()
        defer { rig.stop() }
        Self.focusList(rig, pid: 7_001, bundle: "com.apple.finder")
        #expect(rig.controller.state == .paused(.noTextFocus))
        let before = Self.hostStateLines(rig).count
        Self.focusPowerPoint(rig)
        #expect(rig.controller.state == .paused(.noTextFocus))
        let lines = Self.hostStateLines(rig)
        #expect(lines.count == before + 1, "one line for the new owner")
        let last = try #require(lines.last)
        #expect(last.from == .paused(.noTextFocus) && last.to == .paused(.noTextFocus))
        #expect(
            last.context
                == HostStateContext(
                    bundle: BundleKey(rawValue: Self.powerPoint),
                    textFocus: TextFocusFacts(
                        axAvailability: .available, role: "AXGroup", subrole: nil, editable: false,
                        requireTextFocus: .whenKnown, rule: RuleID(rawValue: "office.microsoft.documents"))))
    }

    /// A role change inside the paused app is logged once; the same facts again, or a refresh that changes
    /// nothing, add no line.
    @Test func aRoleChangeWhilePausedIsLoggedOnce() async throws {
        let rig = HostRig()
        await rig.start()
        defer { rig.stop() }
        Self.focusPowerPoint(rig)
        let before = Self.hostStateLines(rig).count
        Self.focusPowerPointElement(rig, role: "AXLayoutArea", element: 2)
        #expect(rig.controller.state == .paused(.noTextFocus))
        let lines = Self.hostStateLines(rig)
        #expect(lines.count == before + 1)
        let last = try #require(lines.last)
        #expect(last.from == .paused(.noTextFocus) && last.to == .paused(.noTextFocus))
        #expect(last.context.textFocus?.role == "AXLayoutArea")
        #expect(last.context.bundle == BundleKey(rawValue: Self.powerPoint))
        Self.focusPowerPointElement(rig, role: "AXLayoutArea", element: 3)
        rig.settle()
        #expect(Self.hostStateLines(rig).count == before + 1, "the same facts write no second line")
    }

    /// Back to text after a logged role change: the line out of the pause is the usual state change.
    @Test func leavingThePauseAfterARoleChangeIsAStateChange() async throws {
        let rig = HostRig()
        await rig.start()
        defer { rig.stop() }
        Self.focusPowerPoint(rig)
        Self.focusPowerPointElement(rig, role: "AXLayoutArea", element: 2)
        rig.ax.focus(
            pid: Self.powerPointPID,
            attributes: FocusAttributes(
                role: "AXTextArea", subrole: nil, identifier: nil, domClasses: [], editable: true, ancestorRoles: [],
                documentURL: nil, windowTitle: nil),
            notify: .focusedElementChanged, element: 4)
        rig.settle()
        #expect(rig.controller.state == .ready(.vietnamese))
        let last = try #require(Self.hostStateLines(rig).last)
        #expect(last.from == .paused(.noTextFocus) && last.to == .readyVietnamese)
        #expect(last.context == HostStateContext(bundle: BundleKey(rawValue: Self.powerPoint)))
    }

    @Test func anUnknownOwnerGivesNoBundleField() {
        var focus = PipelineFixtures.focus(
            field: FieldContext(
                axAvailability: .unavailable, role: nil, subrole: nil, identifier: nil, domClasses: [],
                editable: nil, secure: false),
            pause: .noTextFocus)
        focus.app = nil
        focus.decision.requireTextFocus = .always
        let context = HostStateContext.line(to: .paused(.noTextFocus), focus: focus)
        #expect(context.bundle == nil)
        #expect(
            context.textFocus
                == TextFocusFacts(
                    axAvailability: .unavailable, role: nil, subrole: nil, editable: nil, requireTextFocus: .always,
                    rule: nil))
        #expect(HostStateContext.line(to: .readyVietnamese, focus: focus) == .none)
    }

    @Test func theSubroleAndTheOwnerComeFromTheSnapshot() {
        let focus = PipelineFixtures.focus(
            decision: PipelineFixtures.decision(requireTextFocus: .whenKnown),
            field: FieldContext(
                axAvailability: .available, role: "AXButton", subrole: "AXToggle", identifier: "id-" + Self.canary,
                domClasses: ["c"], editable: nil, secure: false),
            pause: .noTextFocus)
        let context = HostStateContext.line(to: .paused(.noTextFocus), focus: focus)
        #expect(context.bundle == PipelineFixtures.editorBundle)
        #expect(context.textFocus?.role == "AXButton" && context.textFocus?.subrole == "AXToggle")
        #expect(context.textFocus?.editable == nil && context.textFocus?.requireTextFocus == .whenKnown)
        #expect(HostStateContext.line(to: .paused(.userDisabled), focus: focus).textFocus == nil)
    }
}
