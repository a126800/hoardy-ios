import Foundation
import Combine

// MARK: - 过滤与排序

enum LibraryFilter: String, CaseIterable, Identifiable {
    case unarchived
    case all
    case starred
    case archived

    var id: String { rawValue }
    var titleKey: String { "library.filter.\(rawValue)" }
}

struct LibraryQuery: Equatable {
    var searchText: String = ""
    var filter: LibraryFilter = .unarchived
    var boardID: UUID?
    var tag: String?
    var creator: String?
    var sort: SortMode = .newest
    var includePrivate: Bool = false

    func matches(_ post: Post) -> Bool {
        if post.isPrivate && !includePrivate { return false }
        switch filter {
        case .all: break
        case .unarchived: if post.isArchived { return false }
        case .starred: if !post.isStarred { return false }
        case .archived: if !post.isArchived { return false }
        }
        if let boardID = boardID, post.boardID != boardID { return false }
        if let tag = tag, !post.tags.contains(where: { $0.caseInsensitiveCompare(tag) == .orderedSame }) { return false }
        if let creator = creator, post.author.caseInsensitiveCompare(creator) != .orderedSame { return false }
        let needle = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if needle.isEmpty { return true }
        let haystack = [post.title, post.summary, post.notes, post.author, post.siteName, post.url, post.tags.joined(separator: " ")]
            .joined(separator: " ")
            .lowercased()
        return haystack.contains(needle)
    }

    func apply(to posts: [Post]) -> [Post] {
        let filtered = posts.filter { matches($0) }
        switch sort {
        case .newest:
            return filtered.sorted { $0.createdAt > $1.createdAt }
        case .oldest:
            return filtered.sorted { $0.createdAt < $1.createdAt }
        case .title:
            return filtered.sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }
        }
    }
}

// MARK: - 库存储

@MainActor
final class LibraryStore: ObservableObject {

    @Published private(set) var posts: [Post] = []
    @Published private(set) var boards: [Board] = []
    @Published private(set) var projects: [StudioProject] = []
    @Published private(set) var lastErrorMessage: String?

    let rootDirectory: URL
    let fileManager: FileManager
    let settings: SettingsStore

    private var undoBuffer: [Post] = []
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    var libraryFileURL: URL { rootDirectory.appendingPathComponent("library.json") }
    var mediaDirectory: URL { rootDirectory.appendingPathComponent("Media", isDirectory: true) }
    var studioDirectory: URL { rootDirectory.appendingPathComponent("Studio", isDirectory: true) }

    init(settings: SettingsStore,
         baseDirectory: URL? = nil,
         fileManager: FileManager = .default) {
        self.settings = settings
        self.fileManager = fileManager
        if let base = baseDirectory {
            self.rootDirectory = base
        } else {
            let support = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
                ?? fileManager.temporaryDirectory
            self.rootDirectory = support.appendingPathComponent("Hoardy", isDirectory: true)
        }
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        enc.dateEncodingStrategy = .iso8601
        self.encoder = enc
        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .iso8601
        self.decoder = dec
        ensureDirectories()
        load()
    }

    // MARK: 目录与持久化

    private func ensureDirectories() {
        for dir in [rootDirectory, mediaDirectory, studioDirectory] {
            if !fileManager.fileExists(atPath: dir.path) {
                try? fileManager.createDirectory(at: dir, withIntermediateDirectories: true, attributes: nil)
            }
        }
    }

    func load() {
        guard fileManager.fileExists(atPath: libraryFileURL.path) else { return }
        do {
            let raw = try Data(contentsOf: libraryFileURL)
            let data = try decodeLibrary(from: raw)
            posts = data.posts
            boards = data.boards
            projects = data.studio
            lastErrorMessage = nil
        } catch {
            lastErrorMessage = error.localizedDescription
        }
    }

    private func decodeLibrary(from raw: Data) throws -> LibraryData {
        if let data = try? decoder.decode(LibraryData.self, from: raw) { return data }
        let fallback = JSONDecoder()
        fallback.dateDecodingStrategy = .deferredToDate
        return try fallback.decode(LibraryData.self, from: raw)
    }

    func save() {
        let data = LibraryData(posts: posts, boards: boards, studio: projects)
        do {
            try ensureDirectoriesForWrite()
            let raw = try encoder.encode(data)
            try raw.write(to: libraryFileURL, options: [.atomic])
        } catch {
            lastErrorMessage = error.localizedDescription
        }
    }

    private func ensureDirectoriesForWrite() throws {
        if !fileManager.fileExists(atPath: rootDirectory.path) {
            try fileManager.createDirectory(at: rootDirectory, withIntermediateDirectories: true, attributes: nil)
        }
    }

    // MARK: 查询

    func post(withID id: UUID) -> Post? {
        posts.first(where: { $0.id == id })
    }

    func board(withID id: UUID?) -> Board? {
        guard let id = id else { return nil }
        return boards.first(where: { $0.id == id })
    }

    func project(withID id: UUID) -> StudioProject? {
        projects.first(where: { $0.id == id })
    }

    func posts(inBoard boardID: UUID) -> [Post] {
        posts.filter { $0.boardID == boardID && !$0.isPrivate }
    }

    func filtered(_ query: LibraryQuery) -> [Post] {
        query.apply(to: posts)
    }

    func tagCounts() -> [TagCount] {
        var counts: [String: Int] = [:]
        for post in posts where !post.isPrivate {
            for tag in post.tags {
                counts[tag, default: 0] += 1
            }
        }
        return counts.map { TagCount(tag: $0.key, count: $0.value) }
            .sorted { $0.tag.localizedCaseInsensitiveCompare($1.tag) == .orderedAscending }
    }

    func creators() -> [CreatorCount] {
        var counts: [String: Int] = [:]
        for post in posts where !post.isPrivate && !post.author.isEmpty {
            counts[post.author, default: 0] += 1
        }
        return counts.map { CreatorCount(name: $0.key, count: $0.value) }
            .sorted { lhs, rhs in
                if lhs.count != rhs.count { return lhs.count > rhs.count }
                return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
            }
    }

    func isDuplicate(_ url: String, ignoring id: UUID? = nil) -> Bool {
        let canonical = URLTools.canonicalize(url)
        return posts.contains { post in
            if let id = id, post.id == id { return false }
            return post.canonicalURL == canonical
        }
    }

    // MARK: 收藏 CRUD

    @discardableResult
    func add(_ post: Post, allowDuplicate: Bool? = nil) -> Post? {
        let allow = allowDuplicate ?? settings.allowDuplicates
        if !allow && isDuplicate(post.url) { return nil }
        var stored = post
        if stored.canonicalURL.isEmpty { stored.canonicalURL = URLTools.canonicalize(stored.url) }
        if stored.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            stored.title = URLTools.displayHost(stored.url)
        }
        stored.tags = normalizedTags(stored.tags)
        posts.insert(stored, at: 0)
        save()
        return stored
    }

    func update(_ post: Post) {
        guard let index = posts.firstIndex(where: { $0.id == post.id }) else { return }
        var updated = post
        updated.updatedAt = Date()
        updated.tags = normalizedTags(updated.tags)
        if updated.canonicalURL.isEmpty { updated.canonicalURL = URLTools.canonicalize(updated.url) }
        posts[index] = updated
        save()
    }

    func mutatePost(id: UUID, _ body: (inout Post) -> Void) {
        guard let index = posts.firstIndex(where: { $0.id == id }) else { return }
        var post = posts[index]
        body(&post)
        post.updatedAt = Date()
        posts[index] = post
        save()
    }

    func delete(ids: [UUID]) {
        let removed = posts.filter { ids.contains($0.id) }
        guard !removed.isEmpty else { return }
        undoBuffer = removed
        posts.removeAll { ids.contains($0.id) }
        save()
    }

    var canUndo: Bool { !undoBuffer.isEmpty }

    func undoLastDelete() {
        guard !undoBuffer.isEmpty else { return }
        posts.append(contentsOf: undoBuffer)
        undoBuffer.removeAll()
        posts.sort { $0.createdAt > $1.createdAt }
        save()
    }

    func clearUndoBuffer() {
        undoBuffer.removeAll()
    }

    func toggleStar(id: UUID) {
        mutatePost(id: id) { $0.isStarred.toggle() }
    }

    func toggleArchive(id: UUID) {
        mutatePost(id: id) { $0.isArchived.toggle() }
    }

    func setPrivate(_ isPrivate: Bool, id: UUID) {
        mutatePost(id: id) { $0.isPrivate = isPrivate }
    }

    func setBoard(_ boardID: UUID?, for postID: UUID) {
        mutatePost(id: postID) { $0.boardID = boardID }
    }

    func addTag(_ tag: String, to postID: UUID) {
        let clean = tag.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        mutatePost(id: postID) { post in
            if !post.tags.contains(where: { $0.caseInsensitiveCompare(clean) == .orderedSame }) {
                post.tags.append(clean)
            }
        }
    }

    func removeTag(_ tag: String, from postID: UUID) {
        mutatePost(id: postID) { post in
            post.tags.removeAll { $0.caseInsensitiveCompare(tag) == .orderedSame }
        }
    }

    func renameTag(from old: String, to new: String) {
        let clean = new.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        for index in posts.indices {
            if let tagIndex = posts[index].tags.firstIndex(where: { $0.caseInsensitiveCompare(old) == .orderedSame }) {
                posts[index].tags[tagIndex] = clean
                posts[index].updatedAt = Date()
            }
        }
        save()
    }

    private func normalizedTags(_ tags: [String]) -> [String] {
        var seen: [String] = []
        for raw in tags {
            let tag = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !tag.isEmpty else { continue }
            if !seen.contains(where: { $0.caseInsensitiveCompare(tag) == .orderedSame }) {
                seen.append(tag)
            }
        }
        return seen
    }

    // MARK: 合集

    @discardableResult
    func createBoard(name: String) -> Board? {
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return nil }
        let board = Board(name: clean)
        boards.append(board)
        save()
        return board
    }

    func renameBoard(id: UUID, to name: String) {
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty, let index = boards.firstIndex(where: { $0.id == id }) else { return }
        boards[index].name = clean
        boards[index].updatedAt = Date()
        save()
    }

    func deleteBoard(id: UUID) {
        boards.removeAll { $0.id == id }
        for index in posts.indices where posts[index].boardID == id {
            posts[index].boardID = nil
        }
        save()
    }

    // MARK: 创作空间

    @discardableResult
    func createProject(name: String) -> StudioProject? {
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return nil }
        let project = StudioProject(name: clean)
        projects.append(project)
        save()
        return project
    }

    func renameProject(id: UUID, to name: String) {
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty, let index = projects.firstIndex(where: { $0.id == id }) else { return }
        projects[index].name = clean
        projects[index].updatedAt = Date()
        save()
    }

    func deleteProject(id: UUID) {
        projects.removeAll { $0.id == id }
        let dir = studioDirectory.appendingPathComponent(id.uuidString, isDirectory: true)
        try? fileManager.removeItem(at: dir)
        save()
    }

    func mutateProject(id: UUID, _ body: (inout StudioProject) -> Void) {
        guard let index = projects.firstIndex(where: { $0.id == id }) else { return }
        var project = projects[index]
        body(&project)
        project.updatedAt = Date()
        projects[index] = project
        save()
    }

    func addReference(postID: UUID, to projectID: UUID) {
        mutateProject(id: projectID) { project in
            if !project.referenceIDs.contains(postID) {
                project.referenceIDs.append(postID)
            }
        }
    }

    func removeReference(postID: UUID, from projectID: UUID) {
        mutateProject(id: projectID) { project in
            project.referenceIDs.removeAll { $0 == postID }
        }
    }

    func references(in project: StudioProject) -> [Post] {
        project.referenceIDs.compactMap { id in posts.first(where: { $0.id == id }) }
    }

    func updateDraft(_ draft: StudioDraft, platform: SocialPlatform, projectID: UUID) {
        mutateProject(id: projectID) { project in
            project.drafts[platform.rawValue] = draft
        }
    }

    // MARK: 配图

    func addSlot(projectID: UUID, prompt: String, aspect: String) -> UUID? {
        let slot = ImageSlot(prompt: prompt, aspect: aspect)
        mutateProject(id: projectID) { project in
            project.slots.append(slot)
        }
        return slot.id
    }

    func deleteSlot(slotID: UUID, projectID: UUID) {
        mutateProject(id: projectID) { project in
            project.slots.removeAll { $0.id == slotID }
            for key in project.drafts.keys {
                project.drafts[key]?.selectedSlotIDs.removeAll { $0 == slotID }
            }
        }
        let dir = studioDirectory
            .appendingPathComponent(projectID.uuidString, isDirectory: true)
            .appendingPathComponent(slotID.uuidString, isDirectory: true)
        try? fileManager.removeItem(at: dir)
    }

    @discardableResult
    func addImageVersion(projectID: UUID,
                         slotID: UUID,
                         data: Data,
                         fileExtension ext: String,
                         width: Int,
                         height: Int) -> ImageVersion? {
        let fileName = UUID().uuidString + "." + ext
        let dir = studioDirectory
            .appendingPathComponent(projectID.uuidString, isDirectory: true)
            .appendingPathComponent(slotID.uuidString, isDirectory: true)
        do {
            if !fileManager.fileExists(atPath: dir.path) {
                try fileManager.createDirectory(at: dir, withIntermediateDirectories: true, attributes: nil)
            }
            try data.write(to: dir.appendingPathComponent(fileName), options: [.atomic])
        } catch {
            lastErrorMessage = error.localizedDescription
            return nil
        }
        let version = ImageVersion(fileName: fileName, width: width, height: height)
        mutateProject(id: projectID) { project in
            if let index = project.slots.firstIndex(where: { $0.id == slotID }) {
                project.slots[index].versions.append(version)
                project.slots[index].selectedVersionIndex = project.slots[index].versions.count - 1
            }
        }
        return version
    }

    func imageFileURL(projectID: UUID, slotID: UUID, fileName: String) -> URL {
        studioDirectory
            .appendingPathComponent(projectID.uuidString, isDirectory: true)
            .appendingPathComponent(slotID.uuidString, isDirectory: true)
            .appendingPathComponent(fileName)
    }

    // MARK: 封面媒体

    func storeCoverImage(data: Data, fileExtension ext: String) -> String? {
        ensureDirectories()
        let name = UUID().uuidString + "." + ext
        do {
            try data.write(to: mediaDirectory.appendingPathComponent(name), options: [.atomic])
            return name
        } catch {
            lastErrorMessage = error.localizedDescription
            return nil
        }
    }

    func coverImageURL(named name: String) -> URL {
        mediaDirectory.appendingPathComponent(name)
    }

    // MARK: 导入 / 导出 / 清空

    func exportLibrary() throws -> Data {
        // 隐私空间收藏不进入导出，与原版一致。
        let publicPosts = posts.filter { !$0.isPrivate }
        let payload = LibraryExport(posts: publicPosts, boards: boards, studio: projects)
        return try encoder.encode(payload)
    }

    func exportSinglePost(_ post: Post) throws -> Data {
        let payload = PostExport(post: post, boardName: board(withID: post.boardID)?.name)
        return try encoder.encode(payload)
    }

    @discardableResult
    func importLibrary(data raw: Data, allowDuplicate: Bool? = nil) throws -> ImportOutcome {
        let allow = allowDuplicate ?? settings.allowDuplicates
        var outcome = ImportOutcome()

        var incomingPosts: [Post] = []
        var incomingBoards: [Board] = []
        var incomingProjects: [StudioProject] = []

        // 顺序很重要：LibraryExport 的解码是容错的（缺字段走默认值），
        // 所以先用结构更严格的 PostExport / Post 判定，最后才当成整库备份。
        if let single = try? decoder.decode(PostExport.self, from: raw), !single.post.url.isEmpty {
            incomingPosts = [single.post]
        } else if let envelope = try? decoder.decode(LibraryExport.self, from: raw),
                  !(envelope.posts.isEmpty && envelope.boards.isEmpty && envelope.studio.isEmpty) {
            incomingPosts = envelope.posts
            incomingBoards = envelope.boards
            incomingProjects = envelope.studio
        } else if let post = try? decoder.decode(Post.self, from: raw), !post.url.isEmpty {
            incomingPosts = [post]
        } else if let data = try? decodeLibrary(from: raw),
                  !(data.posts.isEmpty && data.boards.isEmpty && data.studio.isEmpty) {
            incomingPosts = data.posts
            incomingBoards = data.boards
            incomingProjects = data.studio
        } else {
            throw ImportError.unreadable("JSON")
        }

        guard !incomingPosts.isEmpty || !incomingBoards.isEmpty else {
            throw ImportError.emptyDocument
        }

        var boardMap: [UUID: UUID] = [:]
        for board in incomingBoards {
            if let existing = boards.first(where: { $0.name == board.name }) {
                boardMap[board.id] = existing.id
            } else {
                var copy = board
                copy.id = UUID()
                boardMap[board.id] = copy.id
                boards.append(copy)
                outcome.boardsAdded += 1
            }
        }

        var idMap: [UUID: UUID] = [:]
        for post in incomingPosts {
            if post.isPrivate {
                outcome.skippedPrivate += 1
                continue
            }
            if !allow && isDuplicate(post.url) {
                outcome.skippedDuplicate += 1
                continue
            }
            var copy = post
            copy.id = UUID()
            if let oldBoard = post.boardID, let mapped = boardMap[oldBoard] {
                copy.boardID = mapped
            }
            idMap[post.id] = copy.id
            posts.append(copy)
            outcome.added += 1
        }

        for var project in incomingProjects {
            project.id = UUID()
            project.referenceIDs = project.referenceIDs.compactMap { idMap[$0] }
            projects.append(project)
        }

        posts.sort { $0.createdAt > $1.createdAt }
        save()
        return outcome
    }

    func wipeAll() {
        posts = []
        boards = []
        projects = []
        undoBuffer = []
        try? fileManager.removeItem(at: libraryFileURL)
        try? fileManager.removeItem(at: mediaDirectory)
        try? fileManager.removeItem(at: studioDirectory)
        ensureDirectories()
        save()
    }
}
