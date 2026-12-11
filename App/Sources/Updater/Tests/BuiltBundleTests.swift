// SPDX-License-Identifier: GPL-3.0-or-later
//
// Checks on the app bundle the App scheme just built (it builds the app before running this bundle): Sparkle keys
// in Info.plist (PLT-R1101, PLT-R1102, PRD-R55), Sparkle as the only embedded framework at the pinned version
// (PLT-R104) and the compiled Updates table in both languages (PRD-R62). The app is read, never launched.

#if UPDATER_TESTS
import AppModel
import Foundation
import ShellCore
import Testing

@Suite struct BuiltBundleTests {
    /// The app in the products directory next to this test bundle: the one whose Info.plist has `SUFeedURL`.
    static func builtApp() throws -> Bundle {
        let products = Bundle(for: FakeUpdateDriver.self).bundleURL.deletingLastPathComponent()
        let apps = try FileManager.default.contentsOfDirectory(at: products, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "app" }
        let app = apps.compactMap(Bundle.init(url:)).first {
            $0.object(forInfoDictionaryKey: UpdaterConfiguration.InfoKey.feedURL) != nil
        }
        return try #require(app, "build the App scheme first (xcodebuild -scheme App test builds it)")
    }

    static func info() throws -> [String: Any] { try builtApp().infoDictionary ?? [:] }

    @Test("PLT-R1101: SUFeedURL is https://<AppSiteHost>/appcast.xml, both expanded from Config/Brand.xcconfig")
    func feedURLFromSiteHost() throws {
        let info = try Self.info()
        let siteHost = try #require(info[Brand.InfoKey.siteHost] as? String)
        #expect(!siteHost.isEmpty && !siteHost.contains("$("))
        let feed = try #require(info[UpdaterConfiguration.InfoKey.feedURL] as? String)
        #expect(URL(string: feed) == UpdaterConfiguration.expectedFeedURL(siteHost: siteHost))
    }

    @Test("PRD-R55, PLT-R1102, PLT-R1105: profiling off, 6-hour checks, automatic download, verify before extraction")
    func sparkleKeys() throws {
        let info = try Self.info()
        #expect(info["SUEnableSystemProfiling"] as? Bool == false)
        #expect(info["SUEnableAutomaticChecks"] as? Bool == true)
        #expect(info["SUScheduledCheckInterval"] as? Int == 21_600)
        #expect(info["SUScheduledImpatientCheckInterval"] == nil, "Sparkle's one-week default stays (design 4.1)")
        #expect(info["SUAllowsAutomaticUpdates"] as? Bool == true)
        #expect(info["SUAutomaticallyUpdate"] as? Bool == true)
        #expect(info["SUVerifyUpdateBeforeExtraction"] as? Bool == true)
    }

    /// The built app's Info.plist as the release build would carry it: same keys, release bundle ID.
    static func asRelease(_ info: [String: Any]) throws -> [String: Any] {
        var release = info
        release[Brand.InfoKey.bundleIdentifier] = try #require(
            info[UpdaterConfiguration.InfoKey.releaseBundleIdentifier] as? String)
        return release
    }

    @Test("PLT-R1102: SUPublicEDKey is present; until Pa fills it, it is empty and the updater refuses to start")
    func publicKeyPlaceholderOrValid() throws {
        let info = try Self.asRelease(try Self.info())
        let key = try #require(info[UpdaterConfiguration.InfoKey.publicEDKey] as? String)
        #expect(!key.hasPrefix("$("))
        if key.isEmpty {
            #expect(UpdaterConfiguration.refusal(info: info) == .publicKey)
        } else {
            #expect(UpdaterConfiguration.isEd25519PublicKey(key))
            #expect(UpdaterConfiguration.refusal(info: info) == nil)
        }
    }

    @Test("PLT-R753: AppReleaseBundleIdentifier is expanded from Config/Brand.xcconfig")
    func releaseBundleIdentifierFromBrand() throws {
        let info = try Self.info()
        let release = try #require(info[UpdaterConfiguration.InfoKey.releaseBundleIdentifier] as? String)
        #expect(!release.isEmpty && !release.contains("$("))
    }

    @Test("PLT-R753, PLT-R751: the built bundle starts the updater only when it carries the release bundle ID")
    func updaterFollowsTheIdentity() throws {
        let info = try Self.info()
        let identifier = try #require(info[Brand.InfoKey.bundleIdentifier] as? String)
        let release = try #require(info[UpdaterConfiguration.InfoKey.releaseBundleIdentifier] as? String)
        if identifier == release {
            #expect(UpdaterConfiguration.refusal(info: info) == nil)
        } else {
            #expect(UpdaterConfiguration.refusal(info: info) == .developmentIdentity)
        }
    }

    @Test("PLT-R104: Sparkle is the only embedded framework, at the pinned 2.10.1")
    func sparkleOnly() throws {
        let frameworks = try #require(try Self.builtApp().privateFrameworksURL)
        // Sanitizer builds (`-enableThreadSanitizer YES`) also embed their runtime, which never ships.
        let embedded = try FileManager.default.contentsOfDirectory(atPath: frameworks.path)
            .filter { !$0.hasPrefix("libclang_rt.") }.sorted()
        #expect(embedded == ["Sparkle.framework"])
        let sparkle = try #require(Bundle(url: frameworks.appendingPathComponent("Sparkle.framework")))
        #expect(sparkle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String == "2.10.1")
    }

    @Test("PRD-R62: the Updates table is compiled into vi.lproj and en.lproj and resolves per language")
    func compiledCatalog() throws {
        let app = try Self.builtApp()
        for language in InterfaceLanguage.allCases {
            let localizer = Localizer(language: language, appBundle: app)
            for key in UpdatesText.allCases {
                #expect(localizer.contains(key.rawValue, table: .updates), "\(language.rawValue): \(key.rawValue)")
            }
        }
        #expect(Localizer(language: .vietnamese, appBundle: app).string(UpdatesText.retry) == "Thử lại")
        #expect(Localizer(language: .english, appBundle: app).string(UpdatesText.retry) == "Try Again")
    }

    /// ADR 0006 (GPL-3.0 section 0, Appropriate Legal Notices): the root LICENSE ships in the bundle, so the
    /// Licences panel can show it. Read from the built app, never from the repository (xctest cannot see every
    /// volume).
    @Test("ADR 0006: the root LICENSE (GPL-3.0) is a resource of the built app")
    func licenceIsBundled() throws {
        let app = try Self.builtApp()
        let url = try #require(app.url(forResource: "LICENSE", withExtension: nil), "LICENSE in Contents/Resources")
        let text = try String(contentsOf: url, encoding: .utf8)
        #expect(text.contains("GNU GENERAL PUBLIC LICENSE") && text.contains("Version 3, 29 June 2007"))
        #expect(text.contains("END OF TERMS AND CONDITIONS"), "the full text, not an excerpt")
    }
}
#endif
