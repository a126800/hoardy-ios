import XCTest
@testable import HoardyIOS

@MainActor
final class SettingsTests: XCTestCase {

    func testDefaultsAndPersistence() {
        let suiteName = "hoardy.tests.settings." + UUID().uuidString
        let settings = SettingsStore.ephemeral(name: suiteName)
        XCTAssertEqual(settings.appearance, .system)
        XCTAssertEqual(settings.language, .system)
        XCTAssertEqual(settings.sortMode, .newest)
        XCTAssertFalse(settings.allowDuplicates)
        XCTAssertTrue(settings.downloadMedia)

        settings.appearance = .dark
        settings.allowDuplicates = true
        settings.sortMode = .title
        settings.downloadMedia = false

        let reloaded = SettingsStore(defaults: UserDefaults(suiteName: suiteName)!)
        XCTAssertEqual(reloaded.appearance, .dark)
        XCTAssertTrue(reloaded.allowDuplicates)
        XCTAssertEqual(reloaded.sortMode, .title)
        XCTAssertFalse(reloaded.downloadMedia)

        UserDefaults(suiteName: suiteName)?.removePersistentDomain(forName: suiteName)
    }

    func testLanguageSwitchUpdatesLocalization() {
        let suiteName = "hoardy.tests.lang." + UUID().uuidString
        let settings = SettingsStore.ephemeral(name: suiteName)
        settings.language = .english
        XCTAssertEqual(L10n.resolvedCode, "en")
        XCTAssertEqual(L("tab.library"), "Library")

        settings.language = .chinese
        XCTAssertEqual(L10n.resolvedCode, "zh-Hans")
        XCTAssertEqual(L("tab.library"), "收藏")

        UserDefaults(suiteName: suiteName)?.removePersistentDomain(forName: suiteName)
    }

    func testAppearanceMapsToColorScheme() {
        XCTAssertEqual(AppearanceMode.allCases.count, 3)
        XCTAssertEqual(AppearanceMode.dark.titleKey, "appearance.dark")
        XCTAssertEqual(AppLanguage.allCases.count, 3)
    }
}

final class LocalizationTests: XCTestCase {

    func testTablesHaveIdenticalKeys() {
        let zh = Set(L10n.zh.keys)
        let en = Set(L10n.en.keys)
        let missingInEn = zh.subtracting(en).sorted()
        let missingInZh = en.subtracting(zh).sorted()
        XCTAssertEqual(missingInEn, [], "keys missing in en table")
        XCTAssertEqual(missingInZh, [], "keys missing in zh table")
    }

    func testInterpolation() {
        L10n.preferred = .chinese
        XCTAssertEqual(L("boards.count", 3), "3 条收藏")
        L10n.preferred = .english
        XCTAssertEqual(L("boards.count", 3), "3 saves")
        L10n.preferred = .system
    }

    func testUnknownKeyReturnsKey() {
        XCTAssertEqual(L("does.not.exist"), "does.not.exist")
    }
}

@MainActor
final class PrivacyLockTests: XCTestCase {

    func testUnlockWithPassingAuthenticator() async {
        let lock = PrivacyLock(authenticator: StubAuthenticator(result: true))
        XCTAssertFalse(lock.isUnlocked)
        await lock.unlock()
        XCTAssertTrue(lock.isUnlocked)
        XCTAssertNil(lock.lastError)
        lock.lock()
        XCTAssertFalse(lock.isUnlocked)
    }

    func testUnlockFailureSetsError() async {
        let lock = PrivacyLock(authenticator: StubAuthenticator(result: false))
        await lock.unlock()
        XCTAssertFalse(lock.isUnlocked)
        XCTAssertNotNil(lock.lastError)
    }
}
