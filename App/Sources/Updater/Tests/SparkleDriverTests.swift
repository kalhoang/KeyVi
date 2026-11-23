// SPDX-License-Identifier: GPL-3.0-or-later
//
// The Sparkle adapter without starting Sparkle: the production factory builds an unstarted `SPUUpdater` for the
// given bundle, the user driver hands errors to the controller (PRD-R43) and answers the waiting line's prompt with
// an install (route E, PRD-R50, 1.1.1), and the live wiring follows the interface language (D18). Nothing here
// checks for updates, touches the network or opens a Sparkle window: the user driver's fallback to Sparkle's
// standard window is exercised by the real-session check of the release (plan Task 11).

#if UPDATER_TESTS
import AppModel
import Foundation
import ShellCore
import Sparkle
import Testing

@MainActor
@Suite struct SparkleDriverTests {
    final class NullDelegate: NSObject, SPUUpdaterDelegate {}

    @Test("The production factory builds an SPUUpdater for the given bundle without starting it")
    func factoryBuildsUnstartedUpdater() throws {
        let bundle = TestResources.bundle
        let delegate = NullDelegate()
        let driver = SparkleDriver.factory(bundle: bundle)(
            delegate, { _, acknowledgement in acknowledgement() }, DirectInstallRequest())
        let updater = try #require(driver as? SPUUpdater)
        #expect(updater.hostBundle == bundle)
        #expect(!updater.sessionInProgress)
        #expect(!driver.sessionInProgress)
    }

    /// The factory builds its user driver only through `SparkleDriver.userDriver`, so this pins the wiring that route
    /// E and PRD-R43 depend on (`SPUUpdater` does not expose its user driver). Each `#require` stops the test before
    /// a missing value would make the driver fall back to a Sparkle window in the test run.
    @Test("Route E, PRD-R43: the production user driver carries the controller's request and error handler")
    func productionUserDriverCarriesTheRequestAndTheErrorHandler() throws {
        let request = DirectInstallRequest()
        var errors: [Int] = []
        let userDriver = SparkleDriver.userDriver(
            bundle: TestResources.bundle,
            onError: { error, acknowledgement in
                errors.append(error.code)
                acknowledgement()
            }, directInstall: request)
        try #require(userDriver.directInstall === request, "the controller's own one-shot request")
        let onError = try #require(userDriver.onError)
        var acknowledged = 0
        onError(NSError(domain: "SUSparkleErrorDomain", code: 2001)) { acknowledged += 1 }
        #expect(errors == [2001] && acknowledged == 1, "the controller's handler, not Sparkle's alert")
    }

    @Test("Route E: the armed request answers the prompt of a staged update with an install, without a window")
    func userDriverAnswersTheArmedPromptWithAnInstall() throws {
        let userDriver = FailureReportingUserDriver(hostBundle: TestResources.bundle, delegate: nil)
        let request = DirectInstallRequest()
        userDriver.directInstall = request
        request.arm()
        var replies: [SPUUserUpdateChoice] = []
        userDriver.showUpdateFound(
            with: try UpdaterFixtures.appcastItem(version: "1.1.2"),
            state: try UpdaterFixtures.userUpdateState(stage: .installing, userInitiated: true)
        ) { replies.append($0) }
        #expect(replies == [.install])
        #expect(!request.isArmed && request.isInstallingDirectly)
    }

    @Test("PRD-R43: the user driver hands Sparkle's error and acknowledgement to the controller")
    func userDriverForwardsErrors() {
        let userDriver = FailureReportingUserDriver(hostBundle: TestResources.bundle, delegate: nil)
        var received: [Int] = []
        var acknowledged = 0
        userDriver.onError = { error, acknowledgement in
            received.append(error.code)
            acknowledgement()
        }
        userDriver.showUpdaterError(NSError(domain: "SUSparkleErrorDomain", code: 2001)) { acknowledged += 1 }
        #expect(received == [2001])
        #expect(acknowledged == 1)
    }

    @Test("Live wiring reads the bundle and follows the selected interface language")
    func liveDependencies() {
        let bundle = TestResources.bundle
        let language = InterfaceLanguageModel(language: .english, appBundle: bundle)
        let live = UpdaterDependencies.live(bundle: bundle, language: language)
        #expect((live.info["CFBundleIdentifier"] as? String) == bundle.bundleIdentifier)
        #expect(live.localizer().language == .english)
        language.select(.vietnamese)
        #expect(live.localizer().language == .vietnamese)
        #expect(live.presenter is AlertUpdateFailurePresenter)
        #expect(UpdaterDependencies.live(bundle: bundle).localizer().language == .vietnamese)
    }
}
#endif
