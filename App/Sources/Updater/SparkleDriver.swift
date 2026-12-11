// SPDX-License-Identifier: GPL-3.0-or-later
//
// The Sparkle side of the wrapper (PLT-R104, ADR 0304). `SPUUpdater` with Sparkle's standard user driver, which
// is what `SPUStandardUpdaterController` builds internally, except that the user driver is a subclass with two
// changes. The error alert: PRD-R43 needs our own copy with "Thử lại" and "Tải từ trang web", and
// `SPUStandardUpdaterController` offers no way to replace Sparkle's single-button error alert. And, from 1.1.1, the
// prompt of a staged update that the menu's waiting-update line asked for is answered with an install, without a
// window (route E, PRD-R50 and PLT-R1105 amended 2026-11-23, design 6.1). The windows otherwise stay Sparkle's
// standard UI (update found, release notes, progress, "Install and Relaunch"), and so does every prompt the line did
// not ask for.

import Foundation
import Sparkle

/// The part of `SPUUpdater` the controller uses, so tests drive the controller with a fake and never construct a
/// started updater (no network in tests).
@MainActor
protocol UpdateDriving: AnyObject {
    var canCheckForUpdates: Bool { get }
    /// True while an update session runs, for example while Sparkle's update window is on screen.
    var sessionInProgress: Bool { get }
    var automaticallyChecksForUpdates: Bool { get set }
    var automaticallyDownloadsUpdates: Bool { get set }
    var sendsSystemProfile: Bool { get set }
    func start() throws
    func checkForUpdates()
    func resetUpdateCycleAfterShortDelay()
}

extension SPUUpdater: UpdateDriving {}

/// Called with Sparkle's error and the acknowledgement Sparkle waits for before it ends the session.
typealias UpdaterErrorHandler = @MainActor (_ error: NSError, _ acknowledgement: @escaping () -> Void) -> Void

/// Builds the driver once the controller exists (the controller is the updater's delegate). The request is the
/// controller's, shared with the user driver (route E).
typealias UpdateDriverFactory =
    @MainActor (
        _ delegate: any SPUUpdaterDelegate, _ onError: @escaping UpdaterErrorHandler,
        _ directInstall: DirectInstallRequest
    ) -> any UpdateDriving

enum SparkleDriver {
    /// Production factory for the app bundle. Sparkle keeps the user driver; the controller keeps the updater.
    static func factory(bundle: Bundle) -> UpdateDriverFactory {
        { delegate, onError, directInstall in
            SPUUpdater(
                hostBundle: bundle, applicationBundle: bundle,
                userDriver: userDriver(bundle: bundle, onError: onError, directInstall: directInstall),
                delegate: delegate)
        }
    }

    /// The factory's user driver, built here only, so a test pins what route E and PRD-R43 need: `SPUUpdater` takes
    /// its user driver at init and does not expose it (Sparkle 2.10.1).
    @MainActor
    static func userDriver(
        bundle: Bundle, onError: @escaping UpdaterErrorHandler, directInstall: DirectInstallRequest
    ) -> FailureReportingUserDriver {
        let userDriver = FailureReportingUserDriver(hostBundle: bundle, delegate: nil)
        userDriver.onError = onError
        userDriver.directInstall = directInstall
        return userDriver
    }
}

/// Sparkle's standard user driver with the error alert handed to the controller (PRD-R43) and, from 1.1.1, the
/// waiting line's prompt answered with an install (route E).
@MainActor
final class FailureReportingUserDriver: SPUStandardUserDriver {
    var onError: UpdaterErrorHandler?
    var directInstall: DirectInstallRequest?

    override func showUpdaterError(_ error: any Error, acknowledgement: @escaping () -> Void) {
        guard let onError else {
            super.showUpdaterError(error, acknowledgement: acknowledgement)
            return
        }
        onError(error as NSError, acknowledgement)
    }

    /// Route E (PRD-R50, PLT-R1105 amended 2026-11-23; design 4.2 and 6.1). `SPUUserDriver.h`: a reply of
    /// `SPUUserUpdateChoiceInstall` at stage installing "behaves as a fast install and Relaunch". Only the prompt
    /// that follows the menu line's own click is answered so (`DirectInstallRequest.reply`); every other prompt, a
    /// critical update's window included (PRD-R54), is Sparkle's standard window. Sparkle 2.10.1 is pinned (ADR
    /// 0304): a Sparkle update re-checks this override.
    override func showUpdateFound(
        with appcastItem: SUAppcastItem, state: SPUUserUpdateState,
        reply: @escaping (SPUUserUpdateChoice) -> Void
    ) {
        let choice = directInstall?.reply(
            stage: state.stage, userInitiated: state.userInitiated,
            informationOnly: appcastItem.isInformationOnlyUpdate)
        guard let choice else {
            super.showUpdateFound(with: appcastItem, state: state, reply: reply)
            return
        }
        reply(choice)
    }
}
