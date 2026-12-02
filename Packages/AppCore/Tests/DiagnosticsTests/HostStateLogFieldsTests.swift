// SPDX-License-Identifier: GPL-3.0-or-later
//
// `host.state` log lines name the focus owner and, for a pause for no text focus, the AX facts the PLT-R386 gate
// decided on (PLT-R1206 amendment of 02/12/2026). Metadata only (PLT-R901), token-bounded (PLT-R902).

import AppModel
import Foundation
import Testing

@testable import Diagnostics

@Suite struct HostStateLogFieldsTests {
    static let word = BundleKey(rawValue: "com.microsoft.Word")!
    static let office = RuleID(rawValue: "office.microsoft.documents")!

    static func facts(
        role: String? = "AXGroup", subrole: String? = nil, editable: Bool? = false,
        ax: AXAvailability = .available, rule: RuleID? = office
    ) -> TextFocusFacts {
        TextFocusFacts(
            axAvailability: ax, role: role, subrole: subrole, editable: editable, requireTextFocus: .whenKnown,
            rule: rule)
    }

    static func fields(_ from: HostStateCode, _ to: HostStateCode, _ context: HostStateContext) -> [String: JSONValue] {
        LogRecord(event: .hostState(from: from, to: to, context: context), level: .info, at: .distantPast).fields
    }

    @Test func everyLineNamesTheFocusOwnerWhenKnown() {
        let record = LogRecord(
            event: .hostState(from: .readyVietnamese, to: .readyEnglish, context: HostStateContext(bundle: Self.word)),
            level: .info, at: .distantPast)
        #expect(record.code == "host.state" && record.category == .lifecycle)
        #expect(
            record.fields == [
                "from": .string("readyVietnamese"), "to": .string("readyEnglish"),
                "bundle": .string("com.microsoft.Word"),
            ])
    }

    @Test func anUnknownOwnerGivesNoBundleField() {
        #expect(
            Self.fields(.starting, .readyVietnamese, .none) == [
                "from": .string("starting"), "to": .string("readyVietnamese"),
            ])
        // The two-state form still compiles and renders as before.
        let plain = LogRecord(
            event: .hostState(from: .starting, to: .readyVietnamese), level: .info, at: .distantPast)
        #expect(plain.fields == ["from": .string("starting"), "to": .string("readyVietnamese")])
    }

    /// The friend's 1.0.1 report: the log showed `paused.noTextFocus` but neither the app nor what Word reported.
    @Test func aPauseForNoTextFocusCarriesTheGateFacts() {
        let context = HostStateContext(bundle: Self.word, textFocus: Self.facts())
        #expect(
            Self.fields(.readyVietnamese, .paused(.noTextFocus), context) == [
                "from": .string("readyVietnamese"), "to": .string("paused.noTextFocus"),
                "bundle": .string("com.microsoft.Word"), "ax": .string("available"), "role": .string("AXGroup"),
                "editable": .string("false"), "requireTextFocus": .string("whenKnown"),
                "rule": .string("office.microsoft.documents"),
            ])
    }

    @Test func absentFactsAreLeftOut() {
        let context = HostStateContext(
            bundle: nil,
            textFocus: Self.facts(role: nil, subrole: nil, editable: nil, ax: .unavailable, rule: nil))
        #expect(
            Self.fields(.readyVietnamese, .paused(.noTextFocus), context) == [
                "from": .string("readyVietnamese"), "to": .string("paused.noTextFocus"),
                "ax": .string("unavailable"), "requireTextFocus": .string("whenKnown"),
            ])
        let subrole = HostStateContext(
            bundle: Self.word, textFocus: Self.facts(role: "AXButton", subrole: "AXToggle", editable: true))
        let rendered = Self.fields(.readyVietnamese, .paused(.noTextFocus), subrole)
        #expect(rendered["subrole"] == .string("AXToggle"))
        #expect(rendered["editable"] == .string("true"))
    }

    /// An app chooses its AX strings: anything that is not a short ASCII token becomes the drop marker, so a role
    /// cannot carry prose, a second line or a long payload into the log (PLT-R902).
    @Test func roleAndSubroleAreBoundedTokens() {
        let hostile = [
            String(repeating: "A", count: 65), "AXGroup\n{\"code\":\"forged\"}", "AXGr\u{043E}up", "Page 1 content",
            "đá", "",
        ]
        for value in hostile {
            let context = HostStateContext(bundle: Self.word, textFocus: Self.facts(role: value, subrole: value))
            let rendered = Self.fields(.readyVietnamese, .paused(.noTextFocus), context)
            #expect(rendered["role"] == .string("<dropped>"), "role \(value.debugDescription)")
            #expect(rendered["subrole"] == .string("<dropped>"), "subrole \(value.debugDescription)")
        }
        let longest = String(repeating: "A", count: 64)
        let context = HostStateContext(bundle: Self.word, textFocus: Self.facts(role: longest))
        #expect(Self.fields(.readyVietnamese, .paused(.noTextFocus), context)["role"] == .string(longest))
    }

    /// A pause that moves to another owner or element writes a line only when the rendered fields differ, so two
    /// roles that both become the drop marker count as the same line (PLT-R1206 amendment of 02/12/2026).
    @Test func contextsCompareByTheFieldsTheyWrite() {
        let word = HostStateContext(bundle: Self.word, textFocus: Self.facts())
        #expect(word.logsTheSameFields(as: HostStateContext(bundle: Self.word, textFocus: Self.facts())))
        #expect(!word.logsTheSameFields(as: HostStateContext(bundle: Self.word, textFocus: Self.facts(role: "AXList"))))
        #expect(!word.logsTheSameFields(as: HostStateContext(bundle: nil, textFocus: Self.facts())))
        #expect(!word.logsTheSameFields(as: HostStateContext(bundle: Self.word)))
        #expect(!word.logsTheSameFields(as: HostStateContext(bundle: Self.word, textFocus: Self.facts(editable: nil))))
        let first = HostStateContext(bundle: Self.word, textFocus: Self.facts(role: "Page 1 content"))
        let second = HostStateContext(bundle: Self.word, textFocus: Self.facts(role: "Page 2 content"))
        #expect(first != second)
        #expect(first.logsTheSameFields(as: second), "both roles are written as the drop marker")
    }
}
