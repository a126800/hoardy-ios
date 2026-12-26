import XCTest
@testable import HoardyIOS

@MainActor
final class ImportExportTests: XCTestCase {

    private func makeStore() -> (LibraryStore, URL) {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("HoardyImportTests-" + UUID().uuidString, isDirectory: true)
        let settings = SettingsStore.ephemeral(name: "hoardy.tests.import." + UUID().uuidString)
        return (LibraryStore(settings: settings, baseDirectory: dir), dir)
    }

    private func seed(_ store: LibraryStore) -> Board? {
        let board = store.createBoard(name: "灵感库")
        var post = Post(url: "https://example.com/a",
                        canonicalURL: URLTools.canonicalize("https://example.com/a"),
                        title: "第一张照片",
                        summary: "摘要",
                        author: "kim",
                        siteName: "example.com")
        post.tags = ["摄影"]
        post.boardID = board?.id
        store.add(post, allowDuplicate: true)
        return board
    }

    func testExportThenImportRoundTrip() throws {
        let (source, sourceDir) = makeStore()
        defer { try? FileManager.default.removeItem(at: sourceDir) }
        _ = seed(source)
        let data = try source.exportLibrary()
        XCTAssertTrue(String(data: data, encoding: .utf8)!.contains("第一张照片"))

        let (target, targetDir) = makeStore()
        defer { try? FileManager.default.removeItem(at: targetDir) }
        let outcome = try target.importLibrary(data: data)
        XCTAssertEqual(outcome.added, 1)
        XCTAssertEqual(outcome.boardsAdded, 1)
        XCTAssertEqual(outcome.skippedDuplicate, 0)
        XCTAssertEqual(target.posts.count, 1)
        XCTAssertEqual(target.boards.count, 1)
        XCTAssertNotNil(target.posts.first?.boardID)
        XCTAssertEqual(target.posts.first?.tags, ["摄影"])
    }

    func testSinglePostExport() throws {
        let (store, dir) = makeStore()
        defer { try? FileManager.default.removeItem(at: dir) }
        _ = seed(store)
        let post = store.posts.first!
        let data = try store.exportSinglePost(post)
        let text = String(data: data, encoding: .utf8)!
        XCTAssertTrue(text.contains("boardName"))
        XCTAssertTrue(text.contains("第一张照片"))

        let (target, targetDir) = makeStore()
        defer { try? FileManager.default.removeItem(at: targetDir) }
        let outcome = try target.importLibrary(data: data)
        XCTAssertEqual(outcome.added, 1)
        XCTAssertEqual(target.posts.first?.title, "第一张照片")
    }

    func testPrivatePostsAreSkippedOnImport() throws {
        let (source, sourceDir) = makeStore()
        defer { try? FileManager.default.removeItem(at: sourceDir) }
        let post = source.add(Post(url: "https://example.com/secret",
                                   canonicalURL: URLTools.canonicalize("https://example.com/secret"),
                                   title: "隐私"))!
        source.setPrivate(true, id: post.id)
        XCTAssertTrue(source.posts.filter { $0.isPrivate }.count == 1)

        // 导出本身不包含隐私收藏
        let exported = try source.exportLibrary()
        XCTAssertFalse(String(data: exported, encoding: .utf8)!.contains("隐私"))

        // 即使外部文件里带 isPrivate，导入也会跳过
        var hidden = Post(url: "https://example.com/hidden",
                          canonicalURL: URLTools.canonicalize("https://example.com/hidden"),
                          title: "隐藏")
        hidden.isPrivate = true
        let envelope = LibraryExport(posts: [hidden], boards: [], studio: [])
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(envelope)

        let (target, targetDir) = makeStore()
        defer { try? FileManager.default.removeItem(at: targetDir) }
        let outcome = try target.importLibrary(data: data)
        XCTAssertEqual(outcome.skippedPrivate, 1)
        XCTAssertEqual(outcome.added, 0)
    }

    func testDuplicatesSkippedOnImport() throws {
        let (source, sourceDir) = makeStore()
        defer { try? FileManager.default.removeItem(at: sourceDir) }
        _ = seed(source)
        let data = try source.exportLibrary()

        let (target, targetDir) = makeStore()
        defer { try? FileManager.default.removeItem(at: targetDir) }
        _ = try target.importLibrary(data: data)
        let second = try target.importLibrary(data: data)
        XCTAssertEqual(second.added, 0)
        XCTAssertEqual(second.skippedDuplicate, 1)
        XCTAssertEqual(target.posts.count, 1)
    }

    func testMalformedDocumentThrows() {
        let (store, dir) = makeStore()
        defer { try? FileManager.default.removeItem(at: dir) }
        let garbage = Data("not json".utf8)
        XCTAssertThrowsError(try store.importLibrary(data: garbage))
    }

    func testLegacyPayloadWithoutOptionalFieldsImports() throws {
        let json = """
        {"posts":[{"url":"https://example.com/legacy","title":"Legacy"}],"boards":[]}
        """
        let (store, dir) = makeStore()
        defer { try? FileManager.default.removeItem(at: dir) }
        let outcome = try store.importLibrary(data: Data(json.utf8))
        XCTAssertEqual(outcome.added, 1)
        XCTAssertEqual(store.posts.first?.title, "Legacy")
        XCTAssertEqual(store.posts.first?.canonicalURL, "https://example.com/legacy")
        XCTAssertEqual(store.posts.first?.isStarred, false)
    }
}
