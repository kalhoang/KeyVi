// SPDX-License-Identifier: GPL-3.0-or-later
//
// PRD-R50, PLT-R1105 (amended 2026-11-23, 1.1.1): whether a downloaded update waits to install at quit, so the menu
// status line can say so and offer to install it now. Fed by the Sparkle delegate (design 4.2 and 7.1 of the 1.1.1
// update UX): it starts when `RelaunchGate` hands an automatically downloaded update back to Sparkle, or when the
// user dismisses Sparkle's window for a staged update ("Install on Quit" or the close button); it ends when Sparkle
// starts the install, when the user skips that version (Sparkle cancels the staged install), when a later session
// fails, or when a check fetches the appcast, which Sparkle does only when no staged installer answers its probe (the
// installer is gone). In memory only: after a relaunch the update was installed, or Sparkle offers it again itself.

/// PRD-R50 (amended 2026-11-23, 1.1.1): whether a downloaded update waits to install at quit.
struct WaitingUpdate: Sendable, Hashable {
    enum Event: Sendable, Hashable {
        /// `RelaunchGate` said `installOnQuit`: the delegate returned false and Sparkle keeps the staged update.
        case handedBackForQuit(version: String)
        /// `userDidMake` `.dismiss` at stage `.installing`: "Install on Quit" or the window's close button.
        case userChoseInstallOnQuit(version: String)
        /// `updater(_:willInstallUpdate:)`: at quit, after "Install and Relaunch", or right after the line's click.
        case installStarting
        /// `userDidMake` `.skip` at stage `.installing`: Sparkle cancels the staged install.
        case userSkipped
        /// `updater(_:didAbortWithError:)` with a failure code (`UpdateFailureFilter.isFailure`), such as 1004.
        case sessionFailed
        /// `updater(_:didFinishLoading:)`: a check read the appcast, which Sparkle never does while a staged installer
        /// answers its probe (SPUUpdater.m:904-906), so nothing installs at quit any more. Sent only for a real
        /// fetch (SUAppcastDriver.m:201), never for a resume; `updater(_:didFindValidUpdate:)` is sent for a resume too
        /// (SPUBasicUpdateDriver.m:87-98), so it cannot tell the two apart. An automatic session fetches before it
        /// downloads and hands back, so its own line is set after this event.
        case appcastFetched
    }

    /// nil: nothing waits. An empty string still waits (only Sparkle's empty test item has no version; a real item
    /// always has its short version or its build, SUAppcastItem.m:746-749), and `UpdateStatus.current` shows no line.
    private(set) var version: String?

    init() { version = nil }

    private init(version: String) { self.version = version }

    func applying(_ event: Event) -> WaitingUpdate {
        switch event {
        case .handedBackForQuit(let version), .userChoseInstallOnQuit(let version): WaitingUpdate(version: version)
        case .installStarting, .userSkipped, .sessionFailed, .appcastFetched: WaitingUpdate()
        }
    }
}
