import XCTest
@testable import HoardyIOS

@MainActor
final class LibraryStoreTests: XCTestCase {

    private func makeStore() -> (LibraryStore, URL) {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("HoardyStoreTests-" + UUID().uuidString, isDirectory: true)
        let settings = SettingsStore.ephemeral(name: "hoardy.tests.store." + UUID().uuidString)
        let store = LibraryStore(settings: settings, baseDirectory: dir)
        return (store, dir)
    }

    private func makePost(_ url: String, title: String = "Title", author: String = "author") -> Post {
        Post(url: url,
             canonicalURL: URLTools.canonicalize(url),
             title: title,
             summary: "summary",
             author: author,
             siteName: URLTools.displayHost(url))
    }

    func testAddPersistsAndReloads() throws {
        let (store, dir) = makeStore()
        defer { try? FileManager.default.removeItem(at: dir) }

        let added = store.add(makePost("https://example.com/a", title: "First"))
        XCTAssertNotNil(added)
        XCTAssertEqual(store.posts.count, 1)

        let settings = SettingsStore.ephemeral(name: "hoardy.tests.store.reload." + UUID().uuidString)
        let reloaded = LibraryStore(settings: settings, baseDirectory: dir)
        XCTAssertEqual(reloaded.posts.count, 1)
        XCTAssertEqual(reloaded.posts.first?.title, "First")
        XCTAssertEqual(reloaded.posts.first?.canonicalURL, "https://example.com/a")
    }

    func testDuplicateIsRejectedUnlessAllowed() throws {
        let (store, dir) = makeStore()
        defer { try? FileManager.default.removeItem(at: dir) }

        XCTAssertNotNil(store.add(makePost("https://example.com/a")))
        XCTAssertNil(store.add(makePost("https://example.com/a/?utm_source=x")))
        XCTAssertEqual(store.posts.count, 1)

        let forced = store.add(makePost("https://example.com/a"), allowDuplicate: true)
        XCTAssertNotNil(forced)
        XCTAssertEqual(store.posts.count, 2)
    }

    func testDeleteAndUndo() throws {
        let (store, dir) = makeStore()
        defer { try? FileManager.default.removeItem(at: dir) }

        let post = store.add(makePost("https://example.com/a"))!
        store.delete(ids: [post.id])
        XCTAssertTrue(store.posts.isEmpty)
        XCTAssertTrue(store.canUndo)

        store.undoLastDelete()
        XCTAssertEqual(store.posts.count, 1)
        XCTAssertFalse(store.canUndo)
    }

    func testTagRenameCascades() throws {
        let (store, dir) = makeStore()
        defer { try? FileManager.default.removeItem(at: dir) }

        let post = store.add(makePost("https://example.com/a"))!
        store.addTag("摄影", to: post.id)
        store.addTag("灵感", to: post.id)
        XCTAssertEqual(store.post(withID: post.id)?.tags.count, 2)

        store.renameTag(from: "摄影", to: "拍照")
        XCTAssertEqual(store.post(withID: post.id)?.tags.first, "拍照")
        XCTAssertEqual(store.tagCounts().first?.tag, "拍照")
    }

    func testBoardDeleteDetachesPosts() throws {
        let (store, dir) = makeStore()
        defer { try? FileManager.default.removeItem(at: dir) }

        let board = store.createBoard(name: "合集 A")!
        let post = store.add(makePost("https://example.com/a"))!
        store.setBoard(board.id, for: post.id)
        XCTAssertEqual(store.posts(inBoard: board.id).count, 1)

        store.deleteBoard(id: board.id)
        XCTAssertTrue(store.boards.isEmpty)
        XCTAssertNil(store.post(withID: post.id)?.boardID)
        XCTAssertEqual(store.posts.count, 1)
    }

    func testQueryFiltersSearchAndSort() throws {
        let (store, dir) = makeStore()
        defer { try? FileManager.default.removeItem(at: dir) }

        let older = store.add(makePost("https://example.com/1", title: "Alpha", author: "kim"))!
        var newer = makePost("https://example.com/2", title: "Beta 摄影", author: "lee")
        newer.isStarred = true
        let newerStored = store.add(newer)!
        store.mutatePost(id: older.id) { $0.createdAt = Date(timeIntervalSince1970: 1000) }
        store.mutatePost(id: newerStored.id) { $0.createdAt = Date(timeIntervalSince1970: 2000) }

        var query = LibraryQuery()
        query.sort = .newest
        XCTAssertEqual(store.filtered(query).first?.title, "Beta 摄影")

        query.sort = .oldest
        XCTAssertEqual(store.filtered(query).first?.title, "Alpha")

        query.searchText = "摄影"
        XCTAssertEqual(store.filtered(query).count, 1)

        query = LibraryQuery()
        query.filter = .starred
        XCTAssertEqual(store.filtered(query).count, 1)

        query = LibraryQuery()
        query.creator = "kim"
        XCTAssertEqual(store.filtered(query).first?.title, "Alpha")

        store.addTag("摄影", to: newerStored.id)
        query = LibraryQuery()
        query.tag = "摄影"
        XCTAssertEqual(store.filtered(query).count, 1)
        XCTAssertEqual(store.filtered(query).first?.title, "Beta 摄影")

        query = LibraryQuery()
        query.filter = .all
        store.toggleArchive(id: older.id)
        query.filter = .archived
        XCTAssertEqual(store.filtered(query).first?.title, "Alpha")
    }

    func testPrivatePostsAreHiddenFromDefaultQuery() throws {
        let (store, dir) = makeStore()
        defer { try? FileManager.default.removeItem(at: dir) }

        let post = store.add(makePost("https://example.com/private"))!
        store.setPrivate(true, id: post.id)

        var query = LibraryQuery()
        query.filter = .all
        XCTAssertTrue(store.filtered(query).isEmpty)

        query.includePrivate = true
        XCTAssertEqual(store.filtered(query).count, 1)
    }

    func testStudioProjectDraftsAndSlots() throws {
        let (store, dir) = makeStore()
        defer { try? FileManager.default.removeItem(at: dir) }

        let project = store.createProject(name: "选题")!
        let post = store.add(makePost("https://example.com/ref"))!
        store.addReference(postID: post.id, to: project.id)
        XCTAssertEqual(store.references(in: store.project(withID: project.id)!).count, 1)

        var draft = StudioDraft()
        draft.text = "文案"
        store.updateDraft(draft, platform: .x, projectID: project.id)
        XCTAssertEqual(store.project(withID: project.id)?.draft(for: .x).text, "文案")

        let slotID = store.addSlot(projectID: project.id, prompt: "画面", aspect: "1:1")!
        let data = Data([0x01, 0x02, 0x03])
        let version = store.addImageVersion(projectID: project.id,
                                            slotID: slotID,
                                            data: data,
                                            fileExtension: "png",
                                            width: 10,
                                            height: 10)
        XCTAssertNotNil(version)
        let url = store.imageFileURL(projectID: project.id, slotID: slotID, fileName: version!.fileName)
        XCTAssertTrue(FileManager.default.fileExists(atPath: url.path))

        store.deleteSlot(slotID: slotID, projectID: project.id)
        XCTAssertTrue(store.project(withID: project.id)!.slots.isEmpty)
        XCTAssertFalse(FileManager.default.fileExists(atPath: url.path))
    }

    func testNotesPersistAcrossReload() throws {
        let (store, dir) = makeStore()
        defer { try? FileManager.default.removeItem(at: dir) }

        let post = store.add(makePost("https://example.com/notes"))!
        store.mutatePost(id: post.id) { $0.notes = "这条要留着做选题" }

        let settings = SettingsStore.ephemeral(name: "hoardy.tests.store.notes." + UUID().uuidString)
        let reloaded = LibraryStore(settings: settings, baseDirectory: dir)
        XCTAssertEqual(reloaded.post(withID: post.id)?.notes, "这条要留着做选题")
    }

    func testCoverImageStorage() throws {
        let (store, dir) = makeStore()
        defer { try? FileManager.default.removeItem(at: dir) }

        let payload = Data([0xFF, 0xD8, 0xFF, 0x01, 0x02])
        let name = store.storeCoverImage(data: payload, fileExtension: "jpg")
        XCTAssertNotNil(name)

        let url = store.coverImageURL(named: name!)
        XCTAssertTrue(FileManager.default.fileExists(atPath: url.path))
        XCTAssertEqual(try Data(contentsOf: url), payload)

        let post = store.add(makePost("https://example.com/cover"))!
        store.mutatePost(id: post.id) { $0.localImageName = name }
        XCTAssertEqual(store.post(withID: post.id)?.localImageName, name)
    }

    func testWipeAllClearsEverything() throws {        let (store, dir) = makeStore()
        defer { try? FileManager.default.removeItem(at: dir) }

        store.add(makePost("https://example.com/a"))
        store.createBoard(name: "B")
        store.createProject(name: "P")
        store.wipeAll()
        XCTAssertTrue(store.posts.isEmpty)
        XCTAssertTrue(store.boards.isEmpty)
        XCTAssertTrue(store.projects.isEmpty)
    }
}
