import Foundation

// MARK: - 平台

enum SocialPlatform: String, Codable, CaseIterable, Identifiable {
    case x
    case instagram
    case facebook
    case whatsapp

    var id: String { rawValue }

    var titleKey: String { "platform.\(rawValue)" }
}

// MARK: - 排序

enum SortMode: String, Codable, CaseIterable, Identifiable {
    case newest
    case oldest
    case title

    var id: String { rawValue }
    var titleKey: String { "sort.\(rawValue)" }
}

// MARK: - 外观

enum AppearanceMode: String, Codable, CaseIterable, Identifiable {
    case system
    case light
    case dark

    var id: String { rawValue }
    var titleKey: String { "appearance.\(rawValue)" }
}

// MARK: - 语言

enum AppLanguage: String, Codable, CaseIterable, Identifiable {
    case system
    case english = "en"
    case chinese = "zh-Hans"

    var id: String { rawValue }
    var titleKey: String { "language.\(rawValue)" }
}

// MARK: - 合集

struct Board: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var name: String = ""
    var createdAt: Date = Date()
    var updatedAt: Date = Date()

    init(id: UUID = UUID(), name: String, createdAt: Date = Date()) {
        self.id = id
        self.name = name
        self.createdAt = createdAt
        self.updatedAt = createdAt
    }
}

struct TagCount: Identifiable, Hashable {
    var id: String { tag }
    let tag: String
    let count: Int
}

struct CreatorCount: Identifiable, Hashable {
    var id: String { name }
    let name: String
    let count: Int
}

// MARK: - 收藏

struct Post: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var url: String = ""
    var canonicalURL: String = ""
    var title: String = ""
    var summary: String = ""
    var author: String = ""
    var authorAvatarURL: String?
    var siteName: String = ""
    var imageURL: String?
    var localImageName: String?
    var notes: String = ""
    var tags: [String] = []
    var boardID: UUID?
    var isStarred: Bool = false
    var isArchived: Bool = false
    var isPrivate: Bool = false
    var source: String = "app"
    var publishedAt: Date?
    var createdAt: Date = Date()
    var updatedAt: Date = Date()

    enum CodingKeys: String, CodingKey {
        case id, url, canonicalURL, title, summary, author, authorAvatarURL, siteName
        case imageURL, localImageName, notes, tags, boardID
        case isStarred, isArchived, isPrivate, source, publishedAt, createdAt, updatedAt
    }

    init() {}

    init(url: String, canonicalURL: String, title: String, summary: String = "",
         author: String = "", siteName: String = "", imageURL: String? = nil,
         tags: [String] = [], boardID: UUID? = nil, source: String = "app") {
        self.url = url
        self.canonicalURL = canonicalURL
        self.title = title
        self.summary = summary
        self.author = author
        self.siteName = siteName
        self.imageURL = imageURL
        self.tags = tags
        self.boardID = boardID
        self.source = source
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.dv(.id, UUID())
        url = c.dv(.url, "")
        canonicalURL = c.dv(.canonicalURL, url)
        title = c.dv(.title, "")
        summary = c.dv(.summary, "")
        author = c.dv(.author, "")
        authorAvatarURL = try? c.decode(String.self, forKey: .authorAvatarURL)
        siteName = c.dv(.siteName, "")
        imageURL = try? c.decode(String.self, forKey: .imageURL)
        localImageName = try? c.decode(String.self, forKey: .localImageName)
        notes = c.dv(.notes, "")
        tags = c.dv(.tags, [])
        boardID = try? c.decode(UUID.self, forKey: .boardID)
        isStarred = c.dv(.isStarred, false)
        isArchived = c.dv(.isArchived, false)
        isPrivate = c.dv(.isPrivate, false)
        source = c.dv(.source, "app")
        publishedAt = try? c.decode(Date.self, forKey: .publishedAt)
        createdAt = c.dv(.createdAt, Date())
        updatedAt = c.dv(.updatedAt, createdAt)
        if canonicalURL.isEmpty { canonicalURL = URLTools.canonicalize(url) }
    }
}

// MARK: - 创作空间

struct ImageVersion: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var fileName: String = ""
    var createdAt: Date = Date()
    var width: Int = 0
    var height: Int = 0
}

struct ImageSlot: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var prompt: String = ""
    var role: String = "image"
    var aspect: String = "1:1"
    var versions: [ImageVersion] = []
    var selectedVersionIndex: Int = 0

    var selectedVersion: ImageVersion? {
        guard !versions.isEmpty else { return nil }
        let index = min(max(selectedVersionIndex, 0), versions.count - 1)
        return versions[index]
    }
}

struct StudioDraft: Codable, Hashable {
    var text: String = ""
    var hashtags: [String] = []
    var primaryText: String = ""
    var headline: String = ""
    var description: String = ""
    var linkURL: String = ""
    var selectedSlotIDs: [UUID] = []

    enum CodingKeys: String, CodingKey {
        case text, hashtags, primaryText, headline, description, linkURL, selectedSlotIDs
    }

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        text = c.dv(.text, "")
        hashtags = c.dv(.hashtags, [])
        primaryText = c.dv(.primaryText, "")
        headline = c.dv(.headline, "")
        description = c.dv(.description, "")
        linkURL = c.dv(.linkURL, "")
        selectedSlotIDs = c.dv(.selectedSlotIDs, [])
    }
}

struct StudioProject: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var name: String = ""
    var analysis: String = ""
    var breakdown: String = ""
    var referenceIDs: [UUID] = []
    var drafts: [String: StudioDraft] = [:]
    var slots: [ImageSlot] = []
    var createdAt: Date = Date()
    var updatedAt: Date = Date()

    enum CodingKeys: String, CodingKey {
        case id, name, analysis, breakdown, referenceIDs, drafts, slots, createdAt, updatedAt
    }

    init(id: UUID = UUID(), name: String, createdAt: Date = Date()) {
        self.id = id
        self.name = name
        self.createdAt = createdAt
        self.updatedAt = createdAt
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.dv(.id, UUID())
        name = c.dv(.name, "")
        analysis = c.dv(.analysis, "")
        breakdown = c.dv(.breakdown, "")
        referenceIDs = c.dv(.referenceIDs, [])
        drafts = c.dv(.drafts, [:])
        slots = c.dv(.slots, [])
        createdAt = c.dv(.createdAt, Date())
        updatedAt = c.dv(.updatedAt, createdAt)
    }

    func draft(for platform: SocialPlatform) -> StudioDraft {
        drafts[platform.rawValue] ?? StudioDraft()
    }

    func imageCount(for platform: SocialPlatform) -> Int {
        let d = draft(for: platform)
        if d.selectedSlotIDs.isEmpty { return slotImages().count }
        return d.selectedSlotIDs.filter { id in slots.contains(where: { $0.id == id && $0.selectedVersion != nil }) }.count
    }

    func slotImages() -> [ImageSlot] {
        slots.filter { $0.selectedVersion != nil }
    }
}

// MARK: - 持久化容器

struct LibraryData: Codable {
    var schemaVersion: Int = 1
    var posts: [Post] = []
    var boards: [Board] = []
    var studio: [StudioProject] = []

    init() {}

    init(posts: [Post], boards: [Board], studio: [StudioProject]) {
        self.posts = posts
        self.boards = boards
        self.studio = studio
    }

    enum CodingKeys: String, CodingKey {
        case schemaVersion, posts, boards, studio
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        schemaVersion = c.dv(.schemaVersion, 1)
        posts = c.dv(.posts, [])
        boards = c.dv(.boards, [])
        studio = c.dv(.studio, [])
    }
}

// MARK: - 导出 / 导入格式

struct LibraryExport: Codable {
    var schemaVersion: Int = 1
    var exportedAt: Date = Date()
    var app: String = "Hoardy"
    var appVersion: String = AppInfo.version
    var boards: [Board] = []
    var posts: [Post] = []
    var studio: [StudioProject] = []

    enum CodingKeys: String, CodingKey {
        case schemaVersion, exportedAt, app, appVersion, boards, posts, studio
    }

    init(posts: [Post], boards: [Board], studio: [StudioProject]) {
        self.posts = posts
        self.boards = boards
        self.studio = studio
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        schemaVersion = c.dv(.schemaVersion, 1)
        exportedAt = c.dv(.exportedAt, Date())
        app = c.dv(.app, "Hoardy")
        appVersion = c.dv(.appVersion, "")
        boards = c.dv(.boards, [])
        posts = c.dv(.posts, [])
        studio = c.dv(.studio, [])
    }
}

struct PostExport: Codable {
    var schemaVersion: Int = 1
    var exportedAt: Date = Date()
    var app: String = "Hoardy"
    var appVersion: String = AppInfo.version
    var boardName: String?
    var post: Post

    init(post: Post, boardName: String?) {
        self.post = post
        self.boardName = boardName
    }
}

struct ImportOutcome: Equatable {
    var added: Int = 0
    var skippedDuplicate: Int = 0
    var skippedPrivate: Int = 0
    var boardsAdded: Int = 0
}

enum ImportError: LocalizedError {
    case unreadable(String)
    case emptyDocument

    var errorDescription: String? {
        switch self {
        case .unreadable(let detail):
            return L("import.error.unreadable") + " " + detail
        case .emptyDocument:
            return L("import.error.empty")
        }
    }
}

// MARK: - 解码容错

extension KeyedDecodingContainer {
    func dv<T: Decodable>(_ key: Key, _ fallback: T) -> T {
        (try? decode(T.self, forKey: key)) ?? fallback
    }
}

// MARK: - URL 规范化

enum URLTools {
    private static let trackingPrefixes = ["utm_", "igshid", "fbclid", "gclid", "mc_cid", "mc_eid", "ref_src", "ref_url", "si", "spm"]

    static func normalize(_ raw: String) -> URL? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        if let url = URL(string: trimmed), url.scheme != nil {
            return url
        }
        if let url = URL(string: "https://" + trimmed), url.host != nil {
            return url
        }
        return nil
    }

    /// 从任意文本里取出第一个链接。
    /// 分享出来的内容常常是「标题 + 链接」或「看这个 https://… 复制打开」，
    /// 只按整串当 URL 解析会直接失败，所以这里退化成正则扫描。
    static func extractURL(from raw: String) -> URL? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        // 1) 文本里带 scheme 的链接：先按「到空白/中文标点为止」截断，
        //    避免把结尾的「。」「）」一起吃进去（URL(string:) 会把它百分号编码）。
        let schemePattern = "https?://[^\\s<>\"'（）【】\\]，,。；;！!、]+"
        if let range = trimmed.range(of: schemePattern, options: .regularExpression),
           let url = normalize(String(trimmed[range])) {
            return url
        }

        // 2) 裸域名：aa.bb/cc，要求 TLD 至少两位字母，且前面不是邮箱/单词内部。
        let barePattern = "(?<![@\\w.])(?:[a-zA-Z0-9][a-zA-Z0-9-]*\\.)+[a-zA-Z]{2,}(?:/[^\\s<>\"'（）【】\\]，,。；;！!、]*)?"
        if let range = trimmed.range(of: barePattern, options: .regularExpression),
           let url = normalize(String(trimmed[range])) {
            return url
        }

        // 3) 整串就是一个干净 URL（没有空白、没有汉字）时才直接采用；
        //    否则「https://」+ 整句中文会被 IDNA 编码成伪域名。
        let hasWhitespace = trimmed.contains { $0.isWhitespace }
        let hasHan = trimmed.range(of: "\\p{Han}", options: .regularExpression) != nil
        if !hasWhitespace, !hasHan, let direct = normalize(trimmed) {
            return direct
        }
        return nil
    }

    static func canonicalize(_ raw: String) -> String {
        guard let url = normalize(raw), var comps = URLComponents(url: url, resolvingAgainstBaseURL: false) else {
            return raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        }
        comps.scheme = "https"
        var host = (comps.host ?? "").lowercased()
        if host.hasPrefix("www.") { host = String(host.dropFirst(4)) }
        comps.host = host
        comps.fragment = nil
        if var items = comps.queryItems {
            items = items.filter { item in
                let name = item.name.lowercased()
                return !trackingPrefixes.contains(where: { name.hasPrefix($0) || name == $0 })
            }
            comps.queryItems = items.isEmpty ? nil : items
        }
        var path = comps.path
        while path.count > 1 && path.hasSuffix("/") {
            path.removeLast()
        }
        if path == "/" { path = "" }
        comps.path = path
        if let port = comps.port, port == 443 || port == 80 { comps.port = nil }
        return comps.string ?? raw
    }

    static func displayHost(_ raw: String) -> String {
        guard let url = normalize(raw), let host = url.host else { return "" }
        var h = host.lowercased()
        if h.hasPrefix("www.") { h = String(h.dropFirst(4)) }
        return h
    }
}

// MARK: - 应用信息

enum AppInfo {
    static var version: String {
        (Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String) ?? "1.0.0"
    }
    static var build: String {
        (Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String) ?? "1"
    }
    static var bundleID: String {
        Bundle.main.bundleIdentifier ?? "io.github.a126800.hoardy"
    }
    static let exportTypeIdentifier = "com.johnsion.seedbox.post"
}
