// SPDX-License-Identifier: GPL-3.0-or-later
//
// Menu-bar icon states (PRD-R10), menu model (PRD-R11) and status lines (PRD-R43). Pure functions of host
// state, testable without AppKit.

public import AppModel
public import CompatRules
public import Diagnostics
public import Foundation
public import SettingsStore

/// PRD-R10 glyph states; every case has a VoiceOver label key in the `Menu` table. The glyphs are Pa's KV mark
/// (S7): the letters are solid or dimmed and a badge sits in the dot's place, so no state relies on colour alone
/// (PRD-R67). The missing permission has its own warning badge, the one state that needs the user (decision 0005,
/// 15/11/2026: the menu's status line alone was too easy to miss).
public enum StatusIconState: String, Sendable, Hashable, CaseIterable {
    case vietnamese  // solid KV, emerald dot
    case english  // dimmed KV, grey dot
    case ignoredApp  // dimmed KV, ring
    case secureInputVietnamese  // solid KV, lock badge
    case secureInputEnglish  // dimmed KV, lock badge
    case paused  // faint KV, pause bars (non-Latin source and other pauses)
    case notWorking  // faint KV with a slash (fail-open for another reason: tap failed, posting broken, watchdog)
    case permissionMissing  // faint KV with a warning badge, an exclamation mark in a filled circle (no permission)
    case capturing  // solid KV, recording ring while a typing trace records (PLT-R905)

    public var accessibilityLabelKey: String { "icon.\(rawValue).accessibilityLabel" }
    /// Asset catalog image set with light, dark and high-contrast variants; not a template.
    public var imageName: String { "StatusIcon-\(rawValue)" }
}

public enum StatusPresentation {
    /// Precedence: capturing (PLT-R905 requires the changed icon for the whole recording) > host state.
    /// `ignored` is the frontmost app's "Bỏ qua" rule; `mode` picks V or E for the lock badge.
    public static func iconState(state: HostState, mode: TypingMode, ignored: Bool, capturing: Bool)
        -> StatusIconState
    {
        if capturing { return .capturing }
        switch state {
        case .noPermission, .failOpen(.permissionRevoked): return .permissionMissing
        case .failOpen: return .notWorking
        case .starting: return .paused
        case .ready(let readyMode):
            if ignored { return .ignoredApp }
            return readyMode == .vietnamese ? .vietnamese : .english
        case .paused(let reason):
            return pausedIcon(reason, mode: mode)
        }
    }

    /// The `capturing` input of `iconState`: true while a trace session runs, including the gaps in which secure
    /// input or a secure field stops the recording (`isRecording` is false then and stays the tap's record gate).
    /// PLT-R905: "changed menu-bar icon for the whole duration".
    public static func isCapturing(_ capture: CaptureController, now: Date) -> Bool {
        capture.remaining(now: now) != nil
    }

    private static func pausedIcon(_ reason: PauseReason, mode: TypingMode) -> StatusIconState {
        switch reason {
        case .secureInput, .secureField:
            return mode == .vietnamese ? .secureInputVietnamese : .secureInputEnglish
        case .passThroughRule:
            return .ignoredApp
        case .nonLatinInputSource, .builtInVietnameseSource, .sessionInactive, .userDisabled, .noTextFocus,
            .diagnosticsTest:
            return .paused
        }
    }

    /// VoiceOver label key for the status item (PLT-R211: the label is truthful about the reason). PRD-R10
    /// labels are used where they fit; the dimmed glyph, which covers several states, gets a reason-specific label
    /// otherwise, so every pause reason is said in plain words even without a status line. The slash means fail-open
    /// for a reason other than permission and its own label says that (the permission has its own badge).
    public static func accessibilityLabelKey(icon: StatusIconState, state: HostState) -> String {
        switch (icon, state) {
        case (.paused, .starting):
            return MenuText.iconStarting.rawValue
        case (.paused, .paused(.noTextFocus)):
            return MenuText.iconPausedNoTextFocus.rawValue
        case (.paused, .paused(.userDisabled)):
            return MenuText.iconPausedUserDisabled.rawValue
        case (.paused, .paused(.sessionInactive)):
            return MenuText.iconPausedSessionInactive.rawValue
        case (.paused, .paused(.diagnosticsTest)):
            return MenuText.iconPausedDiagnosticsTest.rawValue
        default:
            return icon.accessibilityLabelKey
        }
    }
}

/// One status line (PRD-R11 item 1, PRD-R43): message key, arguments and a single concrete action.
public struct StatusLine: Sendable, Hashable {
    public enum Action: Sendable, Hashable {
        case grantPermission, resumeOnboarding
        case showHolderApp(pid: Int32)
        case secureInputHelp, reportProblem
        case learnMore(URL)
        case none
        /// "paused: no text field detected" (02-platform.md section 6, custom text views): one click writes a
        /// user override with `requireTextFocus: never` for this app (PLT-R540).
        case overrideTextFocus(bundle: BundleKey)
        /// `failOpen(callbackStuck)`: only reopening the app recovers (ADR 0309).
        case reopenApp
        /// Crash-loop safe mode (PLT-R1009): the safe-mode choices (reset, use the saved settings, report).
        case safeModeChoices
        /// Settings not being saved (PLT-R1006, PLT-R1007): the Settings window, whose notice explains it and
        /// offers the fix.
        case openSettings
        /// A downloaded update waits to install (PRD-R50, PLT-R1105, amended 2026-11-23 for 1.1.1): a
        /// user-initiated check that resumes the staged install (route E installs at once; the fallback, route A,
        /// shows Sparkle's window with "Install and Relaunch").
        case installWaitingUpdate
        /// The version just installed (PRD-R52, 1.1.1): its changelog section in the browser; ends the line.
        case showWhatsNew(URL)
    }

    public var key: String  // in the `Status` table
    public var arguments: [String]  // app names, source names, never typed content
    public var action: Action
    /// Optional second line in the `Status` table: the data-driven secure-input hint (PLT-R397, PLT-R398C) or
    /// the honest built-in fallback while permission is missing (PLT-R206).
    public var hintKey: String?
    /// Label of the action item (`Status` table) and its arguments; nil when the action is `.none`.
    public var actionLabelKey: String?
    public var actionLabelArguments: [String]

    public init(
        key: String, arguments: [String], action: Action, hintKey: String? = nil, actionLabelKey: String? = nil,
        actionLabelArguments: [String] = []
    ) {
        self.key = key
        self.arguments = arguments
        self.action = action
        self.hintKey = hintKey
        self.actionLabelKey = actionLabelKey
        self.actionLabelArguments = actionLabelArguments
    }

    /// Precedence: host state lines (permission, secure input with holder and hint, fail-open, non-Latin
    /// source, built-in Vietnamese source, no text focus with override action) > crash-loop safe mode
    /// (PLT-R1009) > settings not being saved (`storeNotices`, PLT-R1006, PLT-R1007) > tap re-enabled notice >
    /// "App in Known limitation list" for the frontmost app (PRD-R43) > the update line (`update`, PRD-R50,
    /// PRD-R52, amended 2026-11-23 for 1.1.1: never above a problem) > nil.
    /// While a host-state line hides the safe-mode line, the report item still opens the safe-mode choices
    /// (`DiagnosticsNavigation.destination(reportProblemFor:lastFrontmost:safeMode:)`).
    /// `onboardingCompleted == false` turns the permission action into "resume onboarding at screen 2"
    /// (PRD-R41). `safeMode` is `SettingsState.safeMode`.
    public static func forState(
        _ state: HostState, holderHintKey: String?, appName: String, frontmostApp: FrontmostAppStatus?,
        tapRecentlyReenabled: Bool, onboardingCompleted: Bool = true, safeMode: Bool = false,
        storeNotices: [StoreNotice] = [], update: UpdateStatus? = nil
    ) -> StatusLine? {
        let context = StatusLineBuilder(
            appName: appName, holderHintKey: holderHintKey, frontmostApp: frontmostApp,
            onboardingCompleted: onboardingCompleted)
        if let line = context.hostLine(for: state) { return line }
        if safeMode { return context.safeModeLine() }
        if let line = storeNotices.lazy.compactMap(context.unsavedSettingsLine).first { return line }
        if tapRecentlyReenabled { return context.tapReenabledLine() }
        if let line = context.knownLimitationLine() { return line }
        return update.map(context.updateLine)
    }
}

/// PRD-R50, PRD-R52 (amended 2026-11-23, 1.1.1): the update state the status line shows when no other line applies.
public enum UpdateStatus: Sendable, Hashable {
    /// A downloaded update waits to install at quit; the version is the one Sparkle staged.
    case readyToInstall(version: String)
    /// The first 24 hours after an update: the version now running and its changelog section.
    case updated(version: String, whatsNew: URL)

    /// The waiting update wins; an empty version shows no line; while the updater is busy (`updaterIdle` false,
    /// Sparkle's `canCheckForUpdates`) the waiting line is left out, so its action is never a silent no-op (design
    /// 7.1). `updatedLineShowing` is `UpdatedNotice.isShowing`; the "updated" line names the running version.
    public static func current(
        waitingVersion: String?, updaterIdle: Bool, updatedLineShowing: Bool, runningVersion: String, siteURL: URL,
        language: InterfaceLanguage
    ) -> UpdateStatus? {
        if let waitingVersion, !waitingVersion.isEmpty, updaterIdle {
            return .readyToInstall(version: waitingVersion)
        }
        guard updatedLineShowing, !runningVersion.isEmpty else { return nil }
        let page = ChangelogPage.url(siteURL: siteURL, language: language, version: runningVersion)
        return .updated(version: runningVersion, whatsNew: page)
    }
}

/// The site's changelog, built from the changelog files: the paths are those of site/lib/routes.mjs
/// (`changelog`), each release heading has the id `v<version>` (site/lib/pages/simple.mjs, ADR 0504), and the host
/// comes from the brand.
public enum ChangelogPage {
    /// `nhat-ky-thay-doi/#v<version>` (Vietnamese) or `en/changelog/#v<version>` (English) on the site.
    public static func url(siteURL: URL, language: InterfaceLanguage, version: String) -> URL {
        let path = language == .vietnamese ? "nhat-ky-thay-doi/" : "en/changelog/"
        return URL(string: path + "#v" + version, relativeTo: siteURL)?.absoluteURL ?? siteURL
    }
}

/// What the status line needs to know about the frontmost app (PRD-R43 "App in Known limitation list").
public struct FrontmostAppStatus: Sendable, Hashable {
    public var bundle: BundleKey
    public var displayName: String
    /// From `compat-matrix.json` through `MatrixStatusResolver.displayStatus`.
    public var matrixStatus: MatrixStatus?
    /// The matrix entry's one-line note in the interface language (data, not code).
    public var limitationNote: String?
    public var learnMore: URL?

    public init(
        bundle: BundleKey, displayName: String, matrixStatus: MatrixStatus?, limitationNote: String?, learnMore: URL?
    ) {
        self.bundle = bundle
        self.displayName = displayName
        self.matrixStatus = matrixStatus
        self.limitationNote = limitationNote
        self.learnMore = learnMore
    }

    /// PRD-R43 "App in Known limitation list", PRD-R35: the matrix row that stands for the whole app, after the
    /// 120-day rule (QA-R19); its note in the interface language; "Tìm hiểu thêm" opens the site's compatibility
    /// page, which lists the app with its note (the matrix has no per-entry link).
    public init(
        bundle: BundleKey, displayName: String, matrix: MatrixDocument?, today: Date, language: InterfaceLanguage,
        siteURL: URL
    ) {
        let entry = matrix?.appEntry(for: bundle)
        self.init(
            bundle: bundle, displayName: displayName,
            matrixStatus: entry.map { MatrixStatusResolver.displayStatus($0, today: today) },
            limitationNote: entry?.note.map { language == .vietnamese ? $0.vi : $0.en },
            learnMore: entry == nil ? nil : CompatibilityPage.url(siteURL: siteURL, language: language))
    }
}

/// The site's compatibility matrix page; the paths are those of site/lib/routes.mjs (`compat`), the host comes
/// from the brand.
public enum CompatibilityPage {
    public static func url(siteURL: URL, language: InterfaceLanguage) -> URL {
        let path = language == .vietnamese ? "tuong-thich/" : "en/compatibility/"
        return URL(string: path, relativeTo: siteURL)?.absoluteURL ?? siteURL
    }
}

/// PRD-R11 menu, top to bottom. Built when the menu opens (within 100 ms, PRD-R13).
public struct MenuModel: Sendable, Hashable {
    public var statusLine: StatusLine?
    public var mode: TypingMode
    public var toggleHotkeyDisplay: String
    public var method: TypingMethod
    public var frontmostApp: FrontmostAppMenu?
    public var appName: String
    public var updateCheckEnabled: Bool

    public struct FrontmostAppMenu: Sendable, Hashable {
        public var bundle: BundleKey
        public var displayName: String
        public var rule: PerAppRule  // checked item of the submenu

        public init(bundle: BundleKey, displayName: String, rule: PerAppRule) {
            self.bundle = bundle
            self.displayName = displayName
            self.rule = rule
        }
    }

    public init(
        statusLine: StatusLine?, mode: TypingMode, toggleHotkeyDisplay: String, method: TypingMethod,
        frontmostApp: FrontmostAppMenu?, appName: String, updateCheckEnabled: Bool
    ) {
        self.statusLine = statusLine
        self.mode = mode
        self.toggleHotkeyDisplay = toggleHotkeyDisplay
        self.method = method
        self.frontmostApp = frontmostApp
        self.appName = appName
        self.updateCheckEnabled = updateCheckEnabled
    }

    /// The menu in PRD-R11 order; `StatusItemController` renders it item by item.
    public var entries: [MenuEntry] { MenuEntry.entries(for: self) }
}

public enum HotkeyDisplay {
    /// "⌃⇧" for the Control+Shift tap, "⌥⌘K" for combos, in the selected language for words.
    public static func string(for binding: HotkeyBinding, localizer: Localizer) -> String {
        switch binding {
        case .modifierTap(let chord): chordString(chord, localizer: localizer)
        case .keyCombo(let modifiers, let keyCode):
            modifierSymbols(modifiers) + HotkeyKeyNames.name(for: keyCode, localizer: localizer)
        case .key(let keyCode): HotkeyKeyNames.name(for: keyCode, localizer: localizer)
        }
    }

    private static func chordString(_ chord: ModifierTapChord, localizer: Localizer) -> String {
        switch chord {
        case .rightCommand: localizer.format(MenuText.hotkeyRight, "⌘")
        case .rightOption: localizer.format(MenuText.hotkeyRight, "⌥")
        case .controlShift, .commandShift, .optionShift, .controlOption: modifierSymbols(chord.modifiers)
        }
    }

    /// Apple's display order: fn, Control, Option, Shift, Command.
    static func modifierSymbols(_ modifiers: ModifierKeys) -> String {
        var symbols = ""
        if modifiers.contains(.function) { symbols += "fn" }
        if modifiers.contains(.control) { symbols += "⌃" }
        if modifiers.contains(.option) { symbols += "⌥" }
        if modifiers.contains(.shift) { symbols += "⇧" }
        if modifiers.contains(.command) { symbols += "⌘" }
        return symbols
    }
}
