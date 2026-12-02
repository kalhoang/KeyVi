// SPDX-License-Identifier: GPL-3.0-or-later
//
// The metadata of a `host.state` line from the focus snapshot the main thread resolved the state from (PLT-R1206
// amendment of 02/12/2026). Built on the main thread when the state changes, or when a pause for no text focus or a
// relaxed gate moves to another owner or element, never on the tap (PLT-R304, PLT-R305).

internal import AppModel
internal import Diagnostics

extension HostStateContext {
    /// The focus owner's bundle key when known; for a change into `paused.noTextFocus`, or a ready line whose gate a
    /// rule relaxed (`relaxedGate`), also the AX facts the PLT-R386 gate (`TextFocusGate`) decided on and the rule's
    /// concrete `requireTextFocus`. Only role, subrole, the editable flag and AX availability leave the field
    /// context: its identifier and DOM classes stay out (PLT-R901).
    static func line(to state: HostStateCode, focus: FocusSnapshot) -> HostStateContext {
        let bundle = focus.app?.bundle
        guard state == .paused(.noTextFocus) || relaxedGate(state: state, focus: focus) else {
            return HostStateContext(bundle: bundle)
        }
        let field = focus.field
        let facts = TextFocusFacts(
            axAvailability: field.axAvailability, role: field.role, subrole: field.subrole, editable: field.editable,
            requireTextFocus: focus.decision.requireTextFocus, rule: focus.decision.rule)
        return HostStateContext(bundle: bundle, textFocus: facts)
    }

    /// PLT-R1206 amendment of 02/12/2026 (1.0.2): KeyVi is ready only because the decision says `never` where the
    /// owner's engine defaults to `whenKnown` (native, Catalyst, PLT-R386), and `whenKnown` would block this element.
    /// Ready is the state reached past every earlier pause, so `whenKnown` would have given `paused.noTextFocus`.
    /// Engines whose default is `never` (web engines, Electron, Java) never qualify, so their lines stay as they were.
    static func relaxedGate(state: HostStateCode, focus: FocusSnapshot) -> Bool {
        guard state == .readyVietnamese || state == .readyEnglish, focus.decision.requireTextFocus == .never,
            let engine = focus.app?.engine,
            HostDecisionMapping.concrete(.byEngine, engine: engine) == .whenKnown
        else { return false }
        return TextFocusGate.blocks(.whenKnown, field: focus.field)
    }
}
