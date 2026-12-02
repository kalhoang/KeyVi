// SPDX-License-Identifier: GPL-3.0-or-later
//
// What a `host.state` log line names besides the two states (PLT-R1206 amendment of 02/12/2026): the focus owner,
// and for a pause for no text focus, or a ready state whose gate a rule relaxed, the AX facts the PLT-R386 gate
// decided on. Metadata only (PLT-R901: bundle IDs, AX roles, rule IDs); the element's identifier, DOM classes, title,
// value, description, help, placeholder, URL and parents' titles are never part of it.

public import AppModel

/// The focus owner of a host state change and, for a change into `paused.noTextFocus`, why the gate blocked (or,
/// on a ready line, why it would have blocked had a rule not said `never`).
public struct HostStateContext: Sendable, Hashable {
    /// The focus owner's bundle key (a `sha256:` key for a process without one, PLT-R393); nil when unknown.
    public var bundle: BundleKey?
    /// Set only for `paused.noTextFocus` and for a ready state whose gate a rule's `never` relaxed (1.0.2).
    public var textFocus: TextFocusFacts?

    public init(bundle: BundleKey? = nil, textFocus: TextFocusFacts? = nil) {
        self.bundle = bundle
        self.textFocus = textFocus
    }

    /// No focus owner and no gate facts: the line names the two states only.
    public static let none = HostStateContext()
}

/// The AX facts of the focused element that made the PLT-R386 gate pause (or would have under `whenKnown`), and the
/// rule's concrete `requireTextFocus` value. `role` and `subrole` are AX constant strings the app chose; the renderer
/// keeps only a short ASCII token and writes the drop marker for anything else (PLT-R902).
public struct TextFocusFacts: Sendable, Hashable {
    public var axAvailability: AXAvailability
    public var role: String?
    public var subrole: String?
    /// What AX said about the element being editable; nil when it said nothing.
    public var editable: Bool?
    public var requireTextFocus: RequireTextFocus
    /// The winning rule of the decision (its action is applied over the defaults, so it may not be the one that set
    /// `requireTextFocus`); nil when no rule matched.
    public var rule: RuleID?

    public init(
        axAvailability: AXAvailability, role: String?, subrole: String?, editable: Bool?,
        requireTextFocus: RequireTextFocus, rule: RuleID?
    ) {
        self.axAvailability = axAvailability
        self.role = role
        self.subrole = subrole
        self.editable = editable
        self.requireTextFocus = requireTextFocus
        self.rule = rule
    }
}

extension HostStateContext {
    /// True when both contexts write the same `host.state` fields, so a pause that stays a pause logs again only
    /// when the line would say something new; two roles that both become the drop marker count as the same.
    public func logsTheSameFields(as other: HostStateContext) -> Bool {
        logFields(from: .starting, to: .starting) == other.logFields(from: .starting, to: .starting)
    }

    /// The fields of a `host.state` line: `from`, `to`, then the context; a fact that is unknown is left out.
    func logFields(from: HostStateCode, to: HostStateCode) -> [String: JSONValue] {
        var fields: [String: JSONValue] = ["from": .string(from.logCode), "to": .string(to.logCode)]
        if let bundle { fields["bundle"] = .string(bundle.rawValue) }
        guard let facts = textFocus else { return fields }
        fields["ax"] = .string(facts.axAvailability.rawValue)
        if let role = facts.role { fields["role"] = .string(MetadataText.logToken(role)) }
        if let subrole = facts.subrole { fields["subrole"] = .string(MetadataText.logToken(subrole)) }
        if let editable = facts.editable { fields["editable"] = .string(editable ? "true" : "false") }
        fields["requireTextFocus"] = .string(facts.requireTextFocus.rawValue)
        if let rule = facts.rule { fields["rule"] = .string(rule.rawValue) }
        return fields
    }
}
