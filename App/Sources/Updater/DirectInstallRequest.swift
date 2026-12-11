// SPDX-License-Identifier: GPL-3.0-or-later
//
// Route E of the 1.1.1 update UX (PRD-R50, PLT-R1105, amended 2026-11-23; design 6.1;
// docs/decisions/0011-pa-decisions-2026-11-23.md item 5): the menu's waiting-update line asks that the prompt of its
// own user-initiated check install the staged update at once. Sparkle documents that a reply of "install" at stage
// installing "behaves as a fast install and Relaunch" (SPUUserDriver.h). Only that prompt is answered: a manual
// "Kiểm tra cập nhật...", the About pane button, a scheduled check, Sparkle's reminder and the window that Sparkle
// shows by itself for a critical update (PRD-R54, a scheduled session) never arm the request or are not
// user-initiated, so they always show Sparkle's standard window.

import Sparkle

/// PRD-R50, PLT-R1105 (amended 2026-11-23, 1.1.1), design 6.1 E: the waiting line asked that the next update prompt
/// of this session install at once. Shared by the controller (arms it) and `FailureReportingUserDriver` (consumes it).
@MainActor
final class DirectInstallRequest {
    private(set) var isArmed = false
    /// From a direct install reply until the session ends: the delegate fetches no release notes for a window that
    /// never shows.
    private(set) var isInstallingDirectly = false

    func arm() { isArmed = true }

    /// `.install` only when armed, user-initiated, at stage `.installing` and not information-only; nil means "show
    /// the standard window" (`super`). Every call disarms, so the request never answers a second prompt.
    func reply(stage: SPUUserUpdateStage, userInitiated: Bool, informationOnly: Bool) -> SPUUserUpdateChoice? {
        let wasArmed = isArmed
        isArmed = false
        guard wasArmed, userInitiated, stage == .installing, !informationOnly else { return nil }
        isInstallingDirectly = true
        return .install
    }

    /// Called from `updater(_:didFinishUpdateCycleFor:error:)` and `didAbortWithError`: disarms, ends the direct
    /// install.
    func sessionEnded() {
        isArmed = false
        isInstallingDirectly = false
    }
}
