import Foundation
import Combine

/// 用户设置。原版把外观、语言、收藏行为、隐私空间等存在 UserDefaults 里；
/// iOS 版同样落在 UserDefaults，键名带 `hoardy.` 前缀。
final class SettingsStore: ObservableObject {

    enum Key {
        static let appearance = "hoardy.settings.appearance"
        static let language = "hoardy.settings.language"
        static let allowDuplicates = "hoardy.settings.allowDuplicates"
        static let downloadMedia = "hoardy.settings.downloadMedia"
        static let sortMode = "hoardy.settings.sortMode"
        static let privateSpace = "hoardy.settings.privateSpace"
        static let appleLanguages = "AppleLanguages"
    }

    private let defaults: UserDefaults

    @Published var appearance: AppearanceMode {
        didSet {
            defaults.set(appearance.rawValue, forKey: Key.appearance)
            flush()
        }
    }

    @Published var language: AppLanguage {
        didSet {
            defaults.set(language.rawValue, forKey: Key.language)
            if language != .system {
                defaults.set([language.rawValue], forKey: Key.appleLanguages)
            } else {
                defaults.removeObject(forKey: Key.appleLanguages)
            }
            L10n.preferred = language
            flush()
        }
    }

    @Published var allowDuplicates: Bool {
        didSet {
            defaults.set(allowDuplicates, forKey: Key.allowDuplicates)
            flush()
        }
    }

    @Published var downloadMedia: Bool {
        didSet {
            defaults.set(downloadMedia, forKey: Key.downloadMedia)
            flush()
        }
    }

    @Published var sortMode: SortMode {
        didSet {
            defaults.set(sortMode.rawValue, forKey: Key.sortMode)
            flush()
        }
    }

    @Published var privateSpaceEnabled: Bool {
        didSet {
            defaults.set(privateSpaceEnabled, forKey: Key.privateSpace)
            flush()
        }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let appearanceRaw = defaults.string(forKey: Key.appearance) ?? AppearanceMode.system.rawValue
        appearance = AppearanceMode(rawValue: appearanceRaw) ?? .system
        let languageRaw = defaults.string(forKey: Key.language) ?? AppLanguage.system.rawValue
        language = AppLanguage(rawValue: languageRaw) ?? .system
        allowDuplicates = defaults.bool(forKey: Key.allowDuplicates)
        downloadMedia = defaults.object(forKey: Key.downloadMedia) as? Bool ?? true
        let sortRaw = defaults.string(forKey: Key.sortMode) ?? SortMode.newest.rawValue
        sortMode = SortMode(rawValue: sortRaw) ?? .newest
        privateSpaceEnabled = defaults.bool(forKey: Key.privateSpace)
        L10n.preferred = language
    }

    /// 仅供测试：用干净的 UserDefaults 套件构造。
    static func ephemeral(name: String = "hoardy.tests.settings") -> SettingsStore {
        let suite = UserDefaults(suiteName: name) ?? .standard
        suite.removePersistentDomain(forName: name)
        return SettingsStore(defaults: suite)
    }

    /// UserDefaults 的写盘是异步合并的；设置项很少，直接同步落盘，
    /// 保证被杀进程/冷启动之间不会丢设置。
    private func flush() {
        defaults.synchronize()
    }
}
