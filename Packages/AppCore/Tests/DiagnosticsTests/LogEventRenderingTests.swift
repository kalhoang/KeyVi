// SPDX-License-Identifier: GPL-3.0-or-later
//
// Typed LogEvent rendering (PLT-R902): every case maps to a stable code, a category and metadata fields.

import AppModel
import Foundation
import Testing

@testable import Diagnostics
@testable import TestSupport

/// One value of every `LogEvent` case and sub-case, with the code each must render to.
enum LogEventCatalog {
    static let bundle = BundleKey(rawValue: "com.example.Editor")!
    static let rule = RuleID(rawValue: "editor.default")!
    static let salt = RedactionSalt(bytes: Array(repeating: 9, count: 32))

    /// `metadataText` fills every free String the event types still carry (bundle metadata, appcast build).
    static func all(metadataText: String = "1.0") -> [(LogEvent, String)] {
        let identity = AppIdentity(
            displayName: metadataText, slug: metadataText, bundleIdentifier: metadataText, version: metadataText,
            build: metadataText, channel: .stable)
        return [
            (.lifecycle(.launched(identity)), "lifecycle.launched"),
            (.lifecycle(.safeModeEntered(recentCrashes: 3)), "lifecycle.safeModeEntered"),
            (.lifecycle(.terminating), "lifecycle.terminating"), (.lifecycle(.tapCreated), "lifecycle.tapCreated"),
            (.lifecycle(.tapRemoved), "lifecycle.tapRemoved"),
            (.health(HealthEvent(kind: .flush, at: DiagnosticsFixtures.generatedAt, bundle: bundle)), "health.flush"),
            (.hostState(from: .starting, to: .paused(.secureInput)), "host.state"),
            (
                .hostState(
                    from: .readyVietnamese, to: .paused(.noTextFocus),
                    context: HostStateContext(
                        bundle: bundle,
                        textFocus: TextFocusFacts(
                            axAvailability: .available, role: metadataText, subrole: metadataText, editable: false,
                            requireTextFocus: .whenKnown, rule: rule))),
                "host.state"
            ),
            (.permission(.accessibility, .granted), "permission.state"),
            (.settings(.loaded(schemaVersion: 2, migratedFrom: 1)), "settings.loaded"),
            (.settings(.loaded(schemaVersion: 2, migratedFrom: nil)), "settings.loaded"),
            (.settings(.recoveredFromBackup(file: .macros)), "settings.recoveredFromBackup"),
            (.settings(.corruptFileQuarantined(file: .appModes)), "settings.corruptFileQuarantined"),
            (.settings(.newerSchemaReadOnly(file: .settings, schemaVersion: 9)), "settings.newerSchemaReadOnly"),
            (.settings(.writeFailed(file: .ruleOverrides, errno: 28)), "settings.writeFailed"),
            (.settings(.imported(macros: 4, appEntries: 2, overrides: 1)), "settings.imported"),
            (.settings(.exported), "settings.exported"),
            (.rules(.loaded(rules: 40, overrides: 2)), "rules.loaded"),
            (.rules(.invalidShippedFileUsingEmbeddedDefaults), "rules.invalidShippedFileUsingEmbeddedDefaults"),
            (.rules(.tie(winner: rule, loser: RuleID(rawValue: "editor.other")!)), "rules.tie"),
            (.rules(.resolved(bundle: bundle, rule: rule, strategy: .paste, source: .shipped)), "rules.resolved"),
            (
                .rules(.resolved(bundle: bundle, rule: nil, strategy: .backspaceReplace, source: .default)),
                "rules.resolved"
            ),
            (.update(.checkStarted(manual: true)), "update.checkStarted"),
            (.update(.updateFound(build: metadataText)), "update.updateFound"),
            (.update(.installScheduledOnQuit), "update.installScheduledOnQuit"),
            (.update(.installingNow), "update.installingNow"),
            (.update(.failed(code: -1)), "update.failed"),
            (
                .focus(
                    .lateFocusChange(kept: true, sinceLastKeyMicroseconds: 80_000, sinceWordStartMicroseconds: 90_000)),
                "focus.lateFocusKept"
            ),
            (
                .focus(.lateFocusChange(kept: false, sinceLastKeyMicroseconds: 1, sinceWordStartMicroseconds: nil)),
                "focus.lateFocusRefused"
            ),
            (.focus(.lateFocusCheckFailed), "focus.lateFocusCheckFailed"),
            (.focus(.observerAttempt(pid: 42, attempt: 3, result: .refused)), "focus.observerAttempt"),
            (.note("tap re-created", category: .tap), "note"),
            (
                .redacted("unexpected role", Redacted.hashed(metadataText, salt: salt), category: .focus),
                "note.redacted"
            ),
        ]
    }
}

@Suite struct LogEventRenderingTests {
    @Test func everyCaseHasItsStableCode() {
        for (event, code) in LogEventCatalog.all() {
            #expect(LogRecord(event: event, level: .info, at: DiagnosticsFixtures.generatedAt).code == code)
        }
    }

    @Test func fieldsCarryTypedMetadata() {
        let resolved = LogRecord(
            event: .rules(
                .resolved(bundle: LogEventCatalog.bundle, rule: LogEventCatalog.rule, strategy: .paste, source: .user)),
            level: .notice, at: .distantPast)
        #expect(resolved.category == .rules)
        #expect(resolved.fields["bundle"] == .string("com.example.Editor"))
        #expect(resolved.fields["rule"] == .string("editor.default"))
        #expect(resolved.fields["strategy"] == .string("paste"))
        #expect(resolved.fields["source"] == .string("user"))
        let state = LogRecord(
            event: .hostState(from: .readyEnglish, to: .failOpen(.watchdog)), level: .error, at: .distantPast)
        #expect(state.fields["to"] == .string("failOpen.watchdog"))
        let loaded = LogRecord(
            event: .settings(.loaded(schemaVersion: 2, migratedFrom: 1)), level: .info, at: .distantPast)
        #expect(loaded.fields["migratedFrom"]?.intValue == 1)
    }

    /// PLT-R340, PLT-R380, PLT-R901: the focus records carry integers and codes only, so a VM run's diagnostics
    /// show why a word was kept or ended and how an app's observer was installed without any typed content.
    @Test func focusRecordsCarryIntegersAndCodesOnly() {
        let kept = LogRecord(
            event: .focus(
                .lateFocusChange(kept: true, sinceLastKeyMicroseconds: 120_500, sinceWordStartMicroseconds: 480_250)),
            level: .info, at: .distantPast)
        #expect(kept.category == .focus)
        #expect(kept.fields == ["sinceLastKeyUs": .number(120_500), "sinceWordStartUs": .number(480_250)])
        let unknownStart = LogRecord(
            event: .focus(.lateFocusChange(kept: false, sinceLastKeyMicroseconds: 7, sinceWordStartMicroseconds: nil)),
            level: .info, at: .distantPast)
        #expect(unknownStart.fields == ["sinceLastKeyUs": .number(7)])
        // PLT-R340 amendment of 19/11/2026: the check that decided, as a fixed code.
        let refused = LogRecord(
            event: .focus(
                .lateFocusChange(
                    kept: false, sinceLastKeyMicroseconds: 300_000, sinceWordStartMicroseconds: 660_000,
                    reason: .firstKeyWindow)),
            level: .info, at: .distantPast)
        #expect(
            refused.fields == [
                "sinceLastKeyUs": .number(300_000), "sinceWordStartUs": .number(660_000),
                "reason": .string("firstKeyWindow"),
            ])
        #expect(
            LateFocusReason.allCases.map(\.logCode) == [
                "window", "trigger", "unreadable", "sameElement", "otherProcess", "noElement", "axUnavailable",
                "paused", "variant", "lastKeyWindow", "firstKeyWindow", "backFromNoElement",
            ])
        #expect(
            LateFocusReason.allCases.filter(\.keeps) == [
                .window, .trigger, .unreadable, .sameElement, .backFromNoElement,
            ])
        #expect(LateFocusReason.firstKeyWindow.rawValue == 11 && LateFocusReason.backFromNoElement.rawValue == 12)
        let attempt = LogRecord(
            event: .focus(.observerAttempt(pid: 4_242, attempt: 9, result: .installedBestEffort)), level: .info,
            at: .distantPast)
        #expect(attempt.category == .focus)
        #expect(
            attempt.fields == [
                "pid": .number(4_242), "attempt": .number(9), "result": .string("installedBestEffort"),
            ])
        let failed = LogRecord(event: .focus(.lateFocusCheckFailed), level: .info, at: .distantPast)
        #expect(failed.category == .focus && failed.fields.isEmpty)
    }

    @Test func launchKeepsBundleMetadataButNotTheDisplayName() {
        let identity = DiagnosticsFixtures.identity
        let record = LogRecord(event: .lifecycle(.launched(identity)), level: .notice, at: .distantPast)
        #expect(record.fields["bundleId"] == .string(identity.bundleIdentifier))
        #expect(record.fields["version"] == .string("0.1.0"))
        #expect(record.fields["displayName"] == nil)
    }

    @Test func freeTextInMetadataFieldsIsDropped() {
        let record = LogRecord(
            event: .update(.updateFound(build: "build 7\nnext line")), level: .info, at: .distantPast)
        #expect(record.fields["build"] == .string("<dropped>"))
    }

    @Test func healthEventsGetCategoryLevelAndDetailFields() {
        let event = HealthEvent(
            kind: .permissionTransition, at: DiagnosticsFixtures.generatedAt,
            detail: .permission(.accessibility, from: .granted, to: .denied))
        let record = LogRecord(event: .health(event), level: event.kind.logLevel, at: .distantPast)
        #expect(record.category == .permissions)
        #expect(record.fields["from"] == .string("granted"))
        #expect(record.fields["eventAt"] == .string("2027-01-15T08:00:00Z"))
        #expect(HealthEvent.Kind.tapTimeout.logLevel == .error)
        #expect(HealthEvent.Kind.flush.logLevel == .notice)
        // PLT-R330: the recovery after a system disable is a tap notice; the disable itself is the error.
        #expect(HealthEvent.Kind.tapRecovered.logLevel == .notice)
        #expect(HealthEvent.Kind.tapRecovered.logCategory == .tap)
        for kind in HealthEvent.Kind.allCases {
            #expect(
                LogRecord(event: .health(HealthEvent(kind: kind, at: .distantPast)), level: .info, at: .distantPast)
                    .code == "health." + kind.rawValue)
        }
    }

    @Test func healthDetailsRenderAsPairs() {
        let at = DiagnosticsFixtures.generatedAt
        let details: [(HealthEvent.Detail, String)] = [
            (.count(3), "count=3"), (.durationMicroseconds(250), "durationUs=250"),
            (.fallback(from: .axReplace, to: .paste), "fromStrategy=axReplace toStrategy=paste"),
            (
                .secureInput(holder: LogEventCatalog.bundle, holderKind: .application, durationMilliseconds: 9),
                "holder=com.example.Editor holderKind=application durationMs=9"
            ),
            (.failOpen(.postingBroken), "failOpen=postingBroken"),
            (.tapRecovery(milliseconds: 1_820), "recoveryMs=1820"),  // PLT-R330, run 20261119T011514Z
        ]
        for (detail, expected) in details {
            #expect(
                HealthEvent(kind: .flush, at: at, detail: detail).summaryLine == "2027-01-15T08:00:00Z flush "
                    + expected)
        }
    }

    @Test func levelsMapToUnifiedLogTypes() {
        #expect(LogLevel.debug.osLogType == .debug)
        #expect(LogLevel.info.osLogType == .info)
        #expect(LogLevel.notice.osLogType == .default)
        #expect(LogLevel.error.osLogType == .error)
        #expect(LogLevel.fault.osLogType == .fault)
        #expect(LogLevel.debug < LogLevel.fault)
    }
}
