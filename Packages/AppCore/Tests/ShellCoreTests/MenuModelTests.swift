// SPDX-License-Identifier: GPL-3.0-or-later
//
// PRD-R11 menu order, PRD-R57 single donation entry, PRD-R66 hints of the update lines (1.1.1), PRD-R50 the one
// item that installs a waiting update, HotkeyDisplay.

import AppModel
import Foundation
import Testing

@testable import ShellCore

@Suite struct MenuModelTests {
    let app = MenuModel.FrontmostAppMenu(
        bundle: BundleKey(rawValue: "com.example.Chat")!, displayName: "Chat", rule: .alwaysVietnamese)

    func model(status: StatusLine? = nil, frontmost: MenuModel.FrontmostAppMenu? = nil) -> MenuModel {
        MenuModel(
            statusLine: status, mode: .english, toggleHotkeyDisplay: "⌃⇧", method: .vni, frontmostApp: frontmost,
            appName: "Example", updateCheckEnabled: false)
    }

    @Test func fullMenuMatchesPRDR11Order() throws {
        let status = try #require(
            StatusLine.forState(
                .noPermission, holderHintKey: nil, appName: "Example", frontmostApp: nil, tapRecentlyReenabled: false))
        let entries = model(status: status, frontmost: app).entries
        #expect(
            entries == [
                .status(status), .statusAction(status), .separator,
                .mode(.vietnamese, isSelected: false, hotkey: "⌃⇧"), .mode(.english, isSelected: true, hotkey: "⌃⇧"),
                .separator,
                .method(.telex, isSelected: false), .method(.vni, isSelected: true),
                .perApp(app),
                .separator, .macros, .settings,
                .separator, .reportProblem, .checkForUpdates(enabled: false),
                .donate, .quit,
            ])
    }

    @Test func conditionalItemsDisappear() {
        let entries = model().entries
        #expect(!entries.contains { if case .status = $0 { true } else { false } })
        #expect(!entries.contains { if case .perApp = $0 { true } else { false } })
        #expect(entries.first == .mode(.vietnamese, isSelected: false, hotkey: "⌃⇧"))
        #expect(entries.last == .quit)
    }

    @Test func statusLineWithoutActionHasNoActionItem() {
        let line = StatusLine(key: StatusText.builtInVietnamese.rawValue, arguments: ["Example"], action: .none)
        let entries = model(status: line).entries
        #expect(Array(entries.prefix(2)) == [.status(line), .separator])
    }

    @Test func exactlyOneDonationEntryWithoutBadge() {
        // PRD-R57, PRD-R58
        let entries = model(frontmost: app).entries
        #expect(entries.filter { $0 == .donate }.count == 1)
        #expect(MenuEntry.donate.titleKey == .donate)
    }

    @Test func everyEntryHasTitleAndHintKeys() {
        let status = StatusLine(key: "k", arguments: [], action: .reportProblem, actionLabelKey: "a")
        for entry in model(status: status, frontmost: app).entries {
            switch entry {
            case .separator:
                #expect(entry.titleKey == nil && entry.accessibilityHintKey == nil)
            case .status, .statusAction:
                #expect(entry.titleKey == nil)
                #expect(entry.accessibilityHintKey == .statusHint)
            default:
                #expect(entry.titleKey != nil, "\(entry)")
                #expect(entry.accessibilityHintKey != nil, "\(entry)")
            }
        }
        #expect(MenuEntry.settings.commandKeyEquivalent == ",")
        #expect(MenuEntry.quit.commandKeyEquivalent == "q")
        #expect(MenuEntry.macros.commandKeyEquivalent == nil)
    }

    @Test func updateLinesHaveTheirOwnHints() throws {
        // PRD-R66: "Bấm để khắc phục." does not fit a line that is not a problem (design section 8).
        let site = URL(string: "https://example.invalid/")!
        let updates: [(UpdateStatus, MenuText)] = [
            (.readyToInstall(version: "1.1.2"), .statusUpdateInstallHint),
            (.updated(version: "1.1.1", whatsNew: site), .statusUpdateWhatsNewHint),
        ]
        for (update, hint) in updates {
            let line = try #require(
                StatusLine.forState(
                    .ready(.english), holderHintKey: nil, appName: "Example", frontmostApp: nil,
                    tapRecentlyReenabled: false, update: update))
            let entries = model(status: line).entries
            #expect(Array(entries.prefix(2)) == [.status(line), .statusAction(line)])
            #expect(MenuEntry.statusAction(line).accessibilityHintKey == hint)
        }
        #expect(MenuText.statusUpdateInstallHint.rawValue == "menu.status.update.install.accessibilityHint")
        #expect(MenuText.statusUpdateWhatsNewHint.rawValue == "menu.status.update.whatsNew.accessibilityHint")
        let permission = try #require(
            StatusLine.forState(
                .noPermission, holderHintKey: nil, appName: "Example", frontmostApp: nil, tapRecentlyReenabled: false))
        #expect(MenuEntry.status(permission).accessibilityHintKey == .statusHint)
        #expect(MenuEntry.statusAction(permission).accessibilityHintKey == .statusHint)
    }

    @Test func onlyTheLabelledActionInstallsTheWaitingUpdate() throws {
        // PRD-R50 (amended 2026-12-11): the waiting line's sentence says the update installs at quit or restart, so
        // clicking it must not quit and install; `Cài ngay và mở lại` is the one item that installs at once. The
        // sentence runs nothing and has no hint (a hint would promise an action it does not run).
        let site = URL(string: "https://example.invalid/")!
        func line(_ update: UpdateStatus) throws -> StatusLine {
            try #require(
                StatusLine.forState(
                    .ready(.english), holderHintKey: nil, appName: "Example", frontmostApp: nil,
                    tapRecentlyReenabled: false, update: update))
        }
        let waiting = try line(.readyToInstall(version: "1.1.2"))
        #expect(MenuEntry.status(waiting).statusItemAction == nil)
        #expect(MenuEntry.status(waiting).accessibilityHintKey == nil)
        #expect(MenuEntry.statusAction(waiting).statusItemAction == .installWaitingUpdate)
        #expect(MenuEntry.statusAction(waiting).accessibilityHintKey == .statusUpdateInstallHint)

        // PRD-R11 item 1: every other sentence stays clickable to its action.
        let updated = try line(.updated(version: "1.1.1", whatsNew: site))
        #expect(MenuEntry.status(updated).statusItemAction == .showWhatsNew(site))
        #expect(MenuEntry.status(updated).accessibilityHintKey == .statusUpdateWhatsNewHint)
        let permission = try #require(
            StatusLine.forState(
                .noPermission, holderHintKey: nil, appName: "Example", frontmostApp: nil, tapRecentlyReenabled: false))
        #expect(MenuEntry.status(permission).statusItemAction == permission.action)
        #expect(MenuEntry.statusAction(permission).statusItemAction == permission.action)
        let plain = StatusLine(key: StatusText.builtInVietnamese.rawValue, arguments: ["Example"], action: .none)
        #expect(MenuEntry.status(plain).statusItemAction == nil)
        #expect(MenuEntry.quit.statusItemAction == nil)
    }

    @Test func updateHintsAreVerbatim() throws {
        // Design section 8 with the route E install hint (settled 23/11/2026, question 3).
        let bundle = try TemporaryAppBundle(catalogs: [.menu])
        let vi = Localizer(language: .vietnamese, appBundle: bundle.bundle)
        let en = Localizer(language: .english, appBundle: bundle.bundle)
        #expect(vi.string(MenuText.statusUpdateInstallHint) == "Cài bản mới ngay rồi mở lại ứng dụng.")
        #expect(en.string(MenuText.statusUpdateInstallHint) == "Installs the new version now and reopens the app.")
        #expect(vi.string(MenuText.statusUpdateWhatsNewHint) == "Mở nhật ký thay đổi của bản này trong trình duyệt.")
        #expect(en.string(MenuText.statusUpdateWhatsNewHint) == "Opens the changelog of this version in your browser.")
    }

    @Test func perAppRulesInSubmenuOrder() {
        #expect(PerAppRule.allCases == [.remember, .alwaysEnglish, .alwaysVietnamese, .ignore])
        #expect(
            PerAppRule.allCases.map(\.menuTitleKey) == [
                .ruleRemember, .ruleAlwaysEnglish, .ruleAlwaysVietnamese, .ruleIgnore,
            ])
    }

    @Test func menuCopyIsVerbatim() throws {
        let bundle = try TemporaryAppBundle(catalogs: [.menu])
        let vi = Localizer(language: .vietnamese, appBundle: bundle.bundle)
        #expect(vi.format(MenuText.perAppTitle, "Zalo") == "Với Zalo")
        #expect(vi.string(MenuText.perAppReport) == "Báo lỗi với ứng dụng này...")
        #expect(vi.string(MenuText.reportProblem) == "Báo lỗi...")
        #expect(vi.string(MenuText.checkForUpdates) == "Kiểm tra cập nhật...")
        #expect(vi.format(MenuText.donate, "Example") == "Ủng hộ Example...")
        #expect(vi.format(MenuText.quit, "Example") == "Thoát Example")
        #expect(vi.string(MenuText.ruleIgnore) == "Bỏ qua ứng dụng này")
    }
}

@Suite struct HotkeyDisplayTests {
    let bundle: TemporaryAppBundle
    let vi: Localizer
    let en: Localizer

    init() throws {
        bundle = try TemporaryAppBundle(catalogs: [.menu])
        vi = Localizer(language: .vietnamese, appBundle: bundle.bundle)
        en = Localizer(language: .english, appBundle: bundle.bundle)
    }

    @Test func modifierTaps() {
        #expect(HotkeyDisplay.string(for: .defaultToggle, localizer: vi) == "⌃⇧")
        #expect(HotkeyDisplay.string(for: .modifierTap(.commandShift), localizer: vi) == "⇧⌘")
        #expect(HotkeyDisplay.string(for: .modifierTap(.optionShift), localizer: vi) == "⌥⇧")
        #expect(HotkeyDisplay.string(for: .modifierTap(.controlOption), localizer: vi) == "⌃⌥")
        #expect(HotkeyDisplay.string(for: .modifierTap(.rightCommand), localizer: vi) == "⌘ phải")
        #expect(HotkeyDisplay.string(for: .modifierTap(.rightOption), localizer: en) == "Right ⌥")
    }

    @Test func combosUseAppleModifierOrder() {
        let combo = HotkeyBinding.keyCombo(modifiers: [.command, .option], keyCode: KeyCode(rawValue: 0x28))
        #expect(HotkeyDisplay.string(for: combo, localizer: vi) == "⌥⌘K")
        let all = HotkeyBinding.keyCombo(modifiers: [.command, .shift, .option, .control, .function], keyCode: .space)
        #expect(HotkeyDisplay.string(for: all, localizer: en) == "fn⌃⌥⇧⌘Space")
        #expect(HotkeyDisplay.string(for: all, localizer: vi) == "fn⌃⌥⇧⌘Phím cách")
    }

    @Test func singleKeysAndUnknownCodes() {
        #expect(HotkeyDisplay.string(for: .key(.escape), localizer: vi) == "⎋")
        #expect(HotkeyDisplay.string(for: .key(KeyCode(rawValue: 0x7A)), localizer: vi) == "F1")
        #expect(HotkeyDisplay.string(for: .key(KeyCode(rawValue: 0x5A)), localizer: vi) == "F20")
        #expect(HotkeyDisplay.string(for: .key(KeyCode(rawValue: 0x12)), localizer: vi) == "1")
        #expect(HotkeyDisplay.string(for: .key(KeyCode(rawValue: 0xA0)), localizer: en) == "Key 160")
        #expect(HotkeyDisplay.string(for: .key(KeyCode(rawValue: 0xA0)), localizer: vi) == "Phím 160")
        for code in [
            KeyCode.returnKey, .tab, .delete, .forwardDelete, .home, .end, .pageUp, .pageDown, .leftArrow,
            .rightArrow, .upArrow, .downArrow, .keypadEnter,
        ] {
            #expect(HotkeyDisplay.string(for: .key(code), localizer: vi).count == 1)
        }
    }
}
