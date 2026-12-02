// SPDX-License-Identifier: GPL-3.0-or-later
//
// Menu-bar status item and menu (PRD-R9-R13), switch HUD (PRD-R12) and capture HUD (PLT-R905).
// Workstream W1-G.

import AppKit
import AppModel
import Combine
import RealtimeSupport
import ShellCore

/// Actions the menu triggers; implemented by AppEnvironment.
@MainActor
protocol StatusMenuActions: AnyObject {
    func setMode(_ mode: TypingMode)
    func setMethod(_ method: TypingMethod)
    func setRule(_ rule: PerAppRule, for bundle: BundleKey)
    func reportProblem(for bundle: BundleKey?)
    func openMacros()
    func openSettings()
    func checkForUpdates()
    func openDonation()
    func performStatusAction(_ action: StatusLine.Action)
    /// The menu closed; the next state change no longer rebuilds it (`StatusMenuSession`).
    func statusMenuDidClose()
}

/// Why the controller asks for the menu model (PRD-R43, PLT-R540, `StatusMenuSession`).
enum StatusMenuRequest {
    /// The menu is about to open: build it and capture what it shows.
    case open
    /// The open menu's state changed: rebuild it, keeping the status line it opened with.
    case rebuild
    /// The live model without opening the menu (click to toggle reads the mode).
    case current
}

@MainActor
final class StatusItemController: NSObject, NSMenuDelegate {
    private let statusItem: NSStatusItem
    private let menu = NSMenu()
    private let language: InterfaceLanguageModel
    private let menuModel: @MainActor (StatusMenuRequest) -> MenuModel
    private weak var actions: (any StatusMenuActions)?
    private var iconState: StatusIconState = .notWorking
    private var labelKey: String?
    private var appName: String?
    private var clickToToggle = false
    private var menuIsOpen = false
    private var languageObservation: AnyCancellable?
    #if DEV_RECORDER
    /// PLT-R904A: the dev recorder's badge and menu items.
    var devRecorder: DevRecorderController? {
        didSet {
            devRecorder?.indicatorChanged = { [weak self] in self?.applyIcon() }
            devRecorder?.announce = { [weak self] text in self?.announce(text) }
            applyIcon()
        }
    }
    #endif

    /// `menuModel` is called from `menuNeedsUpdate(_:)` so the menu is rebuilt on every open (PRD-R13); it only
    /// reads state and starts the open-time checks off the main thread (PLT-R721). `appName` is the brand's
    /// display name for the icon's hint, so an icon update never builds the menu model.
    init(
        language: InterfaceLanguageModel, actions: any StatusMenuActions, appName: String,
        menuModel: @escaping @MainActor (StatusMenuRequest) -> MenuModel
    ) {
        self.language = language
        self.actions = actions
        self.appName = appName
        self.menuModel = menuModel
        // PRD-R9: always visible; the default behavior does not allow the user to remove it.
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        super.init()
        menu.delegate = self
        menu.autoenablesItems = false
        statusItem.menu = menu
        statusItem.button?.target = self
        statusItem.button?.action = #selector(statusButtonClicked(_:))
        applyIcon()
        observeLanguage()
    }

    /// Catalog image `StatusIconState.imageName` (via `StatusGlyph`) plus `accessibilityLabel` from the Menu table.
    func show(_ state: StatusIconState) {
        show(state, accessibilityLabelKey: nil)
    }

    /// `accessibilityLabelKey` from `StatusPresentation.accessibilityLabelKey(icon:state:)` keeps the VoiceOver
    /// label truthful for states that share a glyph (PLT-R211). The warning badge of a missing permission shows on
    /// the next draw (decision 0005, 15/11/2026); while the menu is open its items follow the new state too, except
    /// the status line it opened with (`StatusMenuRequest.rebuild`, PRD-R43, PLT-R540).
    func show(_ state: StatusIconState, accessibilityLabelKey: String?) {
        let changed = state != iconState || accessibilityLabelKey != labelKey
        iconState = state
        labelKey = accessibilityLabelKey
        applyIcon()
        if changed, menuIsOpen { rebuildItems(menuModel(.rebuild)) }
    }

    /// D16: primary click toggles when enabled; the menu then opens on secondary click.
    func setClickToToggle(_ enabled: Bool) {
        clickToToggle = enabled
        statusItem.menu = enabled ? nil : menu
        statusItem.button?.sendAction(on: enabled ? [.leftMouseUp, .rightMouseUp] : [.leftMouseUp])
    }

    func menuNeedsUpdate(_ menu: NSMenu) { rebuildItems(menuModel(.open)) }

    func menuWillOpen(_ menu: NSMenu) { menuIsOpen = true }

    func menuDidClose(_ menu: NSMenu) {
        menuIsOpen = false
        actions?.statusMenuDidClose()
    }

    /// Reads the model only (PRD-R13: no waiting on main while the menu tracks keyboard and mouse).
    private func rebuildItems(_ model: MenuModel) {
        appName = model.appName
        menu.removeAllItems()
        #if DEV_RECORDER
        if let devRecorder {
            for item in DevRecorderMenu.items(for: devRecorder, localizer: language.localizer) { menu.addItem(item) }
        }
        #endif
        let builder = StatusMenuBuilder(localizer: language.localizer, target: self)
        for entry in model.entries { menu.addItem(builder.item(for: entry, model: model)) }
    }

    // MARK: - Icon and language

    private func applyIcon() {
        guard let button = statusItem.button else { return }
        // Not a template: the variant follows the button's effective appearance (StatusGlyph).
        button.image = StatusGlyph.image(for: iconState)
        let localizer = language.localizer
        button.setAccessibilityLabel(localizer.string(labelKey ?? iconState.accessibilityLabelKey, table: .menu))
        #if DEV_RECORDER
        if let devRecorder, devRecorder.isRecording, let image = button.image {
            button.image = DevRecorderBadge.image(over: image, flashing: devRecorder.isFlashing)
            let label = localizer.string(labelKey ?? iconState.accessibilityLabelKey, table: .menu)
            button.setAccessibilityLabel(label + ", " + localizer.string(DevRecorderText.badgeLabel))
        }
        #endif
        if let appName { button.setAccessibilityHelp(localizer.format(MenuText.statusItemHint, appName)) }
    }

    #if DEV_RECORDER
    /// PRD-R66: the marker confirmation is spoken, from the status item's window, without taking focus.
    private func announce(_ text: String) {
        guard let window = statusItem.button?.window else { return }
        NSAccessibility.post(
            element: window, notification: .announcementRequested,
            userInfo: [.announcement: text, .priority: NSAccessibilityPriorityLevel.high.rawValue])
    }
    #endif

    /// PRD-R63: the status item's label follows a language change at once; the menu is rebuilt on next open.
    private func observeLanguage() {
        languageObservation = language.afterChange { [weak self] in self?.applyIcon() }
    }

    // MARK: - Actions (targets of the menu items built by StatusMenuBuilder)

    @objc private func statusButtonClicked(_ sender: Any?) {
        guard clickToToggle else { return }
        let event = NSApp.currentEvent
        let secondary = event?.type == .rightMouseUp || event?.modifierFlags.contains(.control) == true
        if secondary {
            statusItem.menu = menu
            statusItem.button?.performClick(nil)
            statusItem.menu = nil
        } else {
            actions?.setMode(menuModel(.current).mode.toggled)
        }
    }

    @objc func selectMode(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String, let mode = TypingMode(rawValue: raw) else { return }
        actions?.setMode(mode)
    }

    @objc func selectMethod(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String, let method = TypingMethod(rawValue: raw) else { return }
        actions?.setMethod(method)
    }

    @objc func selectRule(_ sender: NSMenuItem) {
        guard let choice = sender.representedObject as? RuleChoice else { return }
        actions?.setRule(choice.rule, for: choice.bundle)
    }

    @objc func reportForApp(_ sender: NSMenuItem) {
        actions?.reportProblem(for: (sender.representedObject as? BundleChoice)?.bundle)
    }

    @objc func reportProblem(_ sender: NSMenuItem) { actions?.reportProblem(for: nil) }
    @objc func openMacros(_ sender: NSMenuItem) { actions?.openMacros() }
    @objc func openSettings(_ sender: NSMenuItem) { actions?.openSettings() }
    @objc func checkForUpdates(_ sender: NSMenuItem) { actions?.checkForUpdates() }
    @objc func openDonation(_ sender: NSMenuItem) { actions?.openDonation() }

    @objc func performStatusAction(_ sender: NSMenuItem) {
        guard let action = (sender.representedObject as? StatusActionBox)?.action else { return }
        actions?.performStatusAction(action)
    }
}

/// Non-activating panel near the bottom centre showing V or E for 600 ms; respects Reduce Motion; posts an
/// accessibility announcement; never shown for automatic per-app switches (PRD-R12, PRD-R66).
@MainActor
final class SwitchHUDController {
    private let language: InterfaceLanguageModel
    private let panel = HUDPanelFactory.switchPanel()
    private var indicator: SwitchIndicator?

    convenience init(language: InterfaceLanguageModel) {
        self.init(language: language, scheduler: DispatchTimerScheduler(queue: .main))
    }

    /// `scheduler` must deliver on the main queue; timing lives in ShellCore's `SwitchIndicator`.
    init(language: InterfaceLanguageModel, scheduler: any TimerScheduler) {
        self.language = language
        indicator = SwitchIndicator(scheduler: scheduler) { [weak self] change in self?.apply(change) }
    }

    /// Callers pass only manual toggles with D14 on (`SwitchIndicator.shouldShow`); automatic per-app switches
    /// never reach here (PRD-R12).
    func show(_ mode: TypingMode) {
        indicator?.show(mode)
    }

    private func apply(_ change: SwitchIndicator.Change) {
        switch change {
        case .show(let mode):
            let localizer = language.localizer
            let glyph = localizer.string(mode == .vietnamese ? MenuText.hudVietnameseGlyph : MenuText.hudEnglishGlyph)
            let announcement = localizer.string(
                mode == .vietnamese ? MenuText.hudVietnameseAnnouncement : MenuText.hudEnglishAnnouncement)
            HUDPanelFactory.present(panel, content: SwitchHUDView(glyph: glyph, label: announcement))
            HUDPanelFactory.announce(announcement, from: panel)  // PRD-R66
        case .hide:
            HUDPanelFactory.dismiss(panel)
        }
    }
}

/// Floating countdown with a Stop button on all Spaces and above full-screen apps while a typing trace
/// records (PLT-R905).
@MainActor
final class CaptureHUDController {
    private let language: InterfaceLanguageModel
    private let stop: @MainActor () -> Void
    private let panel = HUDPanelFactory.capturePanel()

    init(language: InterfaceLanguageModel, stop: @escaping @MainActor () -> Void) {
        self.language = language
        self.stop = stop
    }

    func show(remaining: TimeSpan) {
        let localizer = language.localizer
        let content = CaptureHUDView(
            title: localizer.string(MenuText.captureTitle),
            remaining: localizer.format(MenuText.captureRemaining, localizer.formatCountdown(remaining)),
            stopTitle: localizer.string(MenuText.captureStop),
            stopLabel: localizer.string(MenuText.captureStopLabel),
            stopHint: localizer.string(MenuText.captureStopHint),
            stop: { [weak self] in self?.stop() })
        HUDPanelFactory.presentCapture(panel, content: content)
    }

    func hide() {
        panel.orderOut(nil)
    }
}
