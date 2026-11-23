// SPDX-License-Identifier: GPL-3.0-or-later
//
// PRD-R52 (amended 2026-11-23, 1.1.1): for 24 hours after an update the menu status line names the version now
// installed. Two numbers in the app's user defaults carry it across relaunches: the build of the previous launch,
// which tells an update from a downgrade (`UpdateSelfCheck` keeps only a fingerprint of the version), and the
// wall-clock start of the line. The line starts only when the QA-R42 self-check of the update launch passed, so an
// update after which the permission screen opens (PRD-R42) shows nothing. Versions, a build and a time: nothing the
// user typed (PLT-R901).

public import Foundation
public import SettingsStore

/// PRD-R52 (amended 2026-11-23, 1.1.1): the "updated" line of the menu for 24 hours after an update.
public struct UpdatedNotice: Sendable {
    public static let lastBuildKey = "launch.lastBuild"
    public static let sinceKey = "launch.updatedNoticeSince"
    public static let duration: Double = 86_400

    private let store: any KeyValueStore

    public init(store: any KeyValueStore) { self.store = store }

    /// Records `build` for the next launch. True when this launch follows an update: the version changed and the
    /// stored build is absent (1.1.0 and earlier never wrote one) or not higher than `build` (an equal build means
    /// an older version ran in between and left the key alone). Any version change ends the previous version's
    /// line; the new one waits for its own self-check.
    public func noteLaunch(_ kind: UpdateSelfCheck.LaunchKind, build: Int) -> Bool {
        let previousBuild = store.integer(forKey: Self.lastBuildKey)
        store.set(build, forKey: Self.lastBuildKey)
        guard kind == .versionChanged else { return false }
        end()
        return previousBuild == 0 || previousBuild <= build
    }

    /// Called once the QA-R42 self-check of this launch has decided: starts the line only for an update launch whose
    /// check passed; the permission screen (PRD-R42) means no line for this update. `isUpdate` is `noteLaunch`'s
    /// answer for this launch.
    public func selfCheckDecided(isUpdate: Bool, verdict: UpdateSelfCheck.Verdict, now: Date) {
        guard isUpdate, verdict == .passed else { return }
        start(now: now)
    }

    public func start(now: Date) { store.set(now.timeIntervalSince1970, forKey: Self.sinceKey) }

    public func end() { store.set(0.0, forKey: Self.sinceKey) }

    /// The line's "Xem có gì mới": opens the version's changelog section with `open`, and the line ends (design 5
    /// item 9).
    public func openWhatsNew(_ url: URL, using open: (URL) -> Void) {
        open(url)
        end()
    }

    /// 0 <= now - start < `duration`. Not a pure read: a `now` before the start ends the line (`end()`), so neither
    /// a clock set back after the start nor a start taken while the clock ran ahead brings it back later.
    public func isShowing(now: Date) -> Bool {
        let since = store.double(forKey: Self.sinceKey)
        guard since > 0 else { return false }
        let elapsed = now.timeIntervalSince1970 - since
        guard elapsed >= 0 else {
            end()
            return false
        }
        return elapsed < Self.duration
    }
}
