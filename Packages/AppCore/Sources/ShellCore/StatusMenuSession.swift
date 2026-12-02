// SPDX-License-Identifier: GPL-3.0-or-later
//
// What the status menu opened with (PRD-R43, PLT-R540). The click on the status item is a mouse-down the tap
// sees, so it asks for focus reads (PLT-R389) while the menu tracks; those reads no longer find the element
// that paused the host and can turn `paused(noTextFocus)` into `ready`. Without this the menu was rebuilt from
// the new state and the one-click "type here anyway" line vanished as soon as the menu opened (owner's check,
// 02/12/2026). The focus core is left as it is: the menu keeps the line, the override and the report use what
// the menu opened with.

public import AppModel
public import CompatRules
public import InputHost

/// The menu as built when it opened, with the host state and focus it was built from.
public struct StatusMenuCapture: Sendable {
    public var model: MenuModel
    public var state: HostState
    public var focus: FocusSnapshot
    /// The resolved rule of `focus` (the report's rule section, PLT-R1202).
    public var decision: ResolvedDecision?

    public init(model: MenuModel, state: HostState, focus: FocusSnapshot, decision: ResolvedDecision?) {
        self.model = model
        self.state = state
        self.focus = focus
        self.decision = decision
    }
}

/// One status menu from open to close, and the capture its items act on.
///
/// While the menu is open, a rebuild (the state changed) keeps the status line and the "Với <App>" submenu
/// it opened with; the other items and the icon follow the live state. The states the menu-open checks report
/// (permission, PLT-R721; secure input, PLT-R395) and fail-open are the exception on either side: their answer
/// updates the open menu (PRD-R13). The capture outlives `close()`, because AppKit sends a chosen item's action
/// after the menu closed; the next `open` replaces it, so every item acts on the menu it was chosen from.
public struct StatusMenuSession: Sendable {
    public private(set) var capture: StatusMenuCapture?
    public private(set) var isOpen = false

    public init() {}

    /// The menu is about to show `capture.model`.
    public mutating func open(_ capture: StatusMenuCapture) -> MenuModel {
        self.capture = capture
        isOpen = true
        return capture.model
    }

    public mutating func close() { isOpen = false }

    /// The model for a rebuild of the open menu, from the live model and state.
    public func refresh(_ live: MenuModel, state: HostState) -> MenuModel {
        guard isOpen, let capture, !Self.followsLiveState(capture.state), !Self.followsLiveState(state) else {
            return live
        }
        var kept = live
        kept.statusLine = capture.model.statusLine
        kept.frontmostApp = capture.model.frontmostApp
        return kept
    }

    /// PLT-R540: the focus whose strategy the "type here anyway" override keeps, when the captured focus belongs
    /// to `bundle` (the app the line names); nil otherwise.
    public func focusForOverride(of bundle: BundleKey) -> FocusSnapshot? {
        guard let focus = capture?.focus, focus.app?.bundle == bundle else { return nil }
        return focus
    }

    /// PRD-R43 "Báo lỗi...", PLT-R1202: the host context of a report started from the menu names the state,
    /// focus and rule the menu opened with; permissions, input sources, secure input, tap and conflicts stay as
    /// read when the report starts. Without a capture the live context is returned.
    public func reportContext(_ live: HostReportContext) -> HostReportContext {
        guard let capture else { return live }
        var bound = live
        bound.state = capture.state
        bound.focus = capture.focus
        bound.decision = capture.decision
        return bound
    }

    /// States the menu-open checks answer (PRD-R13) or that stop typing outright: their line follows the live
    /// state.
    private static func followsLiveState(_ state: HostState) -> Bool {
        switch state {
        case .noPermission, .failOpen, .paused(.secureInput): true
        case .starting, .ready, .paused: false
        }
    }
}
