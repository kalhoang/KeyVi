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
    static let wordPID: Int32 = 6_161
    static let word = "com.microsoft.Word"
    static let canary = "KAL7731"

    /// Word's document as the friend's 1.0.1 log suggests it: an element that is not a text role and not editable.
    static func wordDocument(
        identifier: String? = nil, domClasses: [String] = [], windowTitle: String? = nil, documentURL: String? = nil
    ) -> FocusAttributes {
        FocusAttributes(
            role: "AXGroup", subrole: nil, identifier: identifier, domClasses: domClasses, editable: false,
            ancestorRoles: ["AXScrollArea"], documentURL: documentURL, windowTitle: windowTitle)
    }

    static func focusWord(_ rig: HostRig, attributes: FocusAttributes = wordDocument()) {
        rig.processes.add(FakeProcessIdentityProvider.process(pid: wordPID, bundle: word))
        rig.ax.focus(pid: wordPID, attributes: attributes, notify: nil)
        rig.workspace.send(.applicationActivated(pid: wordPID))
        rig.settle()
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

    @Test func wordPausedForNoTextFocusLogsTheOwnerAndTheGateFacts() async throws {
        let rig = HostRig()
        await rig.start()
        defer { rig.stop() }
        Self.focusWord(rig)
        #expect(rig.controller.state == .paused(.noTextFocus))
        let line = try #require(Self.hostStateLines(rig).last)
        #expect(line.to == .paused(.noTextFocus))
        let record = LogRecord(
            event: .hostState(from: line.from, to: line.to, context: line.context), level: .info, at: .distantPast)
        #expect(
            record.fields == [
                "from": .string("readyVietnamese"), "to": .string("paused.noTextFocus"),
                "bundle": .string(Self.word), "ax": .string("available"), "role": .string("AXGroup"),
                "editable": .string("false"), "requireTextFocus": .string("whenKnown"),
                "rule": .string("office.microsoft.documents"),
            ])
    }

    @Test func everyLineNamesTheOwnerAndOnlyTheNoTextFocusPauseCarriesAXFacts() async throws {
        let rig = HostRig()
        await rig.start()
        defer { rig.stop() }
        Self.focusWord(rig)
        rig.ax.focus(
            pid: Self.wordPID,
            attributes: FocusAttributes(
                role: "AXTextArea", subrole: nil, identifier: nil, domClasses: [], editable: true, ancestorRoles: [],
                documentURL: nil, windowTitle: nil),
            notify: .focusedElementChanged, element: 1)
        rig.settle()
        #expect(rig.controller.state == .ready(.vietnamese))
        let lines = Self.hostStateLines(rig)
        #expect(lines.count >= 3, "starting, into the pause, out of it")
        let editor = BundleKey(rawValue: HostRig.editorBundle)
        let word = BundleKey(rawValue: Self.word)
        #expect(lines.first?.context == HostStateContext(bundle: editor), "the launch line names the editor")
        let last = try #require(lines.last)
        #expect(last.from == .paused(.noTextFocus) && last.to == .readyVietnamese)
        #expect(last.context == HostStateContext(bundle: word), "leaving the pause names the owner, no AX facts")
        for line in lines where line.to != .paused(.noTextFocus) { #expect(line.context.textFocus == nil) }
    }

    /// PLT-R901: what the element or the window holds never reaches the line, only the role constants.
    @Test func titlesValuesIdentifiersAndURLsNeverReachTheLine() async throws {
        let rig = HostRig()
        await rig.start()
        defer { rig.stop() }
        rig.field.reset(text: "đá " + Self.canary + " gõ thử")
        Self.focusWord(
            rig,
            attributes: Self.wordDocument(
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
