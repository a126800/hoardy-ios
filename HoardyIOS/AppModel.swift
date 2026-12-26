import Foundation
import Combine

enum LaunchFlags {
    static var arguments: [String] { ProcessInfo.processInfo.arguments }

    static var isUITesting: Bool { arguments.contains("-HoardyUITest") }
    static var stubMetadata: Bool { arguments.contains("-HoardyUITestStubMetadata") }
    static var resetState: Bool { arguments.contains("-HoardyUITestReset") }
    static var seedData: Bool { arguments.contains("-HoardyUITestSeed") }
    static var stubAuth: Bool { arguments.contains("-HoardyUITestAuthPass") }
    static var stubAuthDeny: Bool { arguments.contains("-HoardyUITestAuthDeny") }

    static var baseDirectory: URL? {
        guard isUITesting else { return nil }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("HoardyUITestStore", isDirectory: true)
        if resetState {
            try? FileManager.default.removeItem(at: url)
        }
        return url
    }
}

@MainActor
final class AppModel: ObservableObject {

    let settings: SettingsStore
    let store: LibraryStore
    let fetcher: MetadataFetching
    let privacy: PrivacyLock

    /// 一次性提示（剪贴板无链接、抓取元信息失败等），由 LibraryView 消费后清空。
    @Published var pendingBanner: String?

    /// `store` 是独立 ObservableObject，视图读的是 `model.store`；
    /// 这里把它的变更转发到 AppModel，保证收藏/合集/创作项目变化时界面刷新。
    private var storeObservation: AnyCancellable?

    init() {
        let settings = SettingsStore()
        let store = LibraryStore(settings: settings, baseDirectory: LaunchFlags.baseDirectory)
        self.settings = settings
        self.store = store
        if LaunchFlags.stubMetadata {
            self.fetcher = StubMetadataFetcher()
        } else {
            self.fetcher = MetadataFetcher()
        }
        if LaunchFlags.stubAuthDeny {
            self.privacy = PrivacyLock(authenticator: StubAuthenticator(result: false))
        } else if LaunchFlags.stubAuth {
            self.privacy = PrivacyLock(authenticator: StubAuthenticator(result: true))
        } else {
            self.privacy = PrivacyLock()
        }
        if LaunchFlags.seedData {
            seedIfNeeded()
        }
        storeObservation = store.objectWillChange.sink { [weak self] _ in
            self?.objectWillChange.send()
        }
    }

    /// 仅用于 UI 测试与截图：写入确定性的样本收藏，普通启动不会执行。
    func seedIfNeeded() {
        guard store.posts.isEmpty else { return }
        let board = store.createBoard(name: "灵感库")
        var first = Post(url: "https://example.com/photo",
                         canonicalURL: URLTools.canonicalize("https://example.com/photo"),
                         title: "街头摄影的三种构图",
                         summary: "关于光影、留白与人物关系的笔记。",
                         author: "hoardy-demo",
                         siteName: "example.com")
        first.tags = ["摄影", "构图"]
        first.boardID = board?.id
        store.add(first, allowDuplicate: true)

        var second = Post(url: "https://example.org/thread",
                          canonicalURL: URLTools.canonicalize("https://example.org/thread"),
                          title: "长线程：如何整理收藏",
                          summary: "把收藏当素材库，而不是回收站。",
                          author: "threader",
                          siteName: "example.org")
        second.tags = ["方法"]
        second.isStarred = true
        store.add(second, allowDuplicate: true)

        var third = Post(url: "https://example.net/case",
                         canonicalURL: URLTools.canonicalize("https://example.net/case"),
                         title: "一个广告案例拆解",
                         summary: "钩子、画面与转化路径。",
                         author: "casebook",
                         siteName: "example.net")
        third.tags = ["广告"]
        third.isArchived = true
        store.add(third, allowDuplicate: true)

        if let project = store.createProject(name: "本周选题") {
            if let post = store.posts.first {
                store.addReference(postID: post.id, to: project.id)
            }
            store.mutateProject(id: project.id) { project in
                project.analysis = "用三条收藏拼一个关于整理的选题。"
            }
            var draft = StudioDraft()
            draft.text = "收藏不是囤积，是给下一次创作留的线索。"
            store.updateDraft(draft, platform: .x, projectID: project.id)
        }
    }
}
