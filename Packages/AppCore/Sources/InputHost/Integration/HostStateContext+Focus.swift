// SPDX-License-Identifier: GPL-3.0-or-later
//
// The metadata of a `host.state` line from the focus snapshot the main thread resolved the state from (PLT-R1206
// amendment of 02/12/2026). Built on the main thread when the state changes or a pause for no text focus moves to
// another owner or element, never on the tap (PLT-R304, PLT-R305).

internal import AppModel
internal import Diagnostics

extension HostStateContext {
    /// The focus owner's bundle key when known; for a change into `paused.noTextFocus` also the AX facts the PLT-R386
    /// gate (`TextFocusGate`) decided on and the rule's concrete `requireTextFocus`. Only role, subrole, the editable
    /// flag and AX availability leave the field context: its identifier and DOM classes stay out (PLT-R901).
    static func line(to state: HostStateCode, focus: FocusSnapshot) -> HostStateContext {
        let bundle = focus.app?.bundle
        guard state == .paused(.noTextFocus) else { return HostStateContext(bundle: bundle) }
        let field = focus.field
        let facts = TextFocusFacts(
            axAvailability: field.axAvailability, role: field.role, subrole: field.subrole, editable: field.editable,
            requireTextFocus: focus.decision.requireTextFocus, rule: focus.decision.rule)
        return HostStateContext(bundle: bundle, textFocus: facts)
    }
}
