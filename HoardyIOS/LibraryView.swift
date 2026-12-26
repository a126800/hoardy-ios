import SwiftUI
import UIKit

struct FilterChip: View {
    let text: String
    var isActive: Bool = false
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(text)
                .font(.footnote.weight(isActive ? .semibold : .regular))
                .lineLimit(1)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(isActive ? Color.accentColor.opacity(0.18) : Color(UIColor.secondarySystemFill))
                .foregroundColor(isActive ? .accentColor : .primary)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

struct PostRow: View {
    let post: Post
    var boardName: String?
    var localImageURL: URL?

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            RemoteImage(remoteURLString: post.imageURL, localFileURL: localImageURL)
                .frame(width: 56, height: 56)
                .clipped()
                .clipShape(RoundedRectangle(cornerRadius: 8))

            VStack(alignment: .leading, spacing: 3) {
                Text(post.title.isEmpty ? post.url : post.title)
                    .font(.subheadline.weight(.medium))
                    .lineLimit(2)
                Text(subtitle)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
                if !post.tags.isEmpty {
                    Text(post.tags.map { "#" + $0 }.joined(separator: " "))
                        .font(.caption2)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 0)
            VStack(alignment: .trailing, spacing: 4) {
                if post.isStarred {
                    Image(systemName: "star.fill").font(.caption).foregroundColor(.orange)
                }
                if post.isArchived {
                    Image(systemName: "archivebox").font(.caption).foregroundColor(.secondary)
                }
                if post.isPrivate {
                    Image(systemName: "lock.fill").font(.caption).foregroundColor(.secondary)
                }
            }
        }
        .padding(.vertical, 4)
        .accessibilityIdentifier("postRow")
        .accessibilityElement(children: .combine)
    }

    private var subtitle: String {
        var parts: [String] = []
        if !post.author.isEmpty { parts.append(post.author) }
        let host = URLTools.displayHost(post.url)
        if !host.isEmpty { parts.append(host) }
        if let boardName = boardName { parts.append(boardName) }
        return parts.joined(separator: " · ")
    }
}

struct LibraryView: View {
    @EnvironmentObject var model: AppModel
    @EnvironmentObject var settings: SettingsStore
    @EnvironmentObject var privacy: PrivacyLock

    @State private var searchText = ""
    @State private var filter: LibraryFilter = .unarchived
    @State private var boardID: UUID?
    @State private var tag: String?
    @State private var creator: String?
    @State private var showAdd = false
    @State private var showPrivate = false
    @State private var showImportPicker = false
    @State private var banner: String?

    private var query: LibraryQuery {
        LibraryQuery(searchText: searchText,
                     filter: filter,
                     boardID: boardID,
                     tag: tag,
                     creator: creator,
                     sort: settings.sortMode,
                     includePrivate: privacy.isUnlocked)
    }

    private var visiblePosts: [Post] {
        model.store.filtered(query)
    }

    private var hasActiveFilters: Bool {
        !searchText.isEmpty || boardID != nil || tag != nil || creator != nil || filter != .unarchived
    }

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                filterBar
                if showPrivate && !privacy.isUnlocked {
                    privateLockedView
                } else if visiblePosts.isEmpty {
                    emptyView
                } else {
                    postList
                }
                if model.store.canUndo {
                    undoBar
                }
            }
            .navigationTitle(L("library.title"))
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $searchText, placement: .navigationBarDrawer(displayMode: .always), prompt: L("library.search"))
            .toolbar { toolbarContent }
            .sheet(isPresented: $showAdd) {
                AddLinkView(onFinish: { showAdd = false })
                    .environmentObject(model)
                    .environmentObject(settings)
            }
            .sheet(isPresented: $showImportPicker) {
                DocumentPicker(onPicked: { url in
                    showImportPicker = false
                    importFile(at: url)
                }, onCancel: {
                    showImportPicker = false
                })
            }
            .alert(isPresented: Binding(get: { banner != nil }, set: { if !$0 { banner = nil } })) {
                Alert(title: Text(banner ?? ""), dismissButton: .default(Text(L("common.ok"))))
            }
            .onAppear { consumePendingBanner() }
            .onChange(of: model.pendingBanner) { _ in consumePendingBanner() }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    // MARK: 子视图

    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                FilterChip(text: L("library.filter.unarchived"), isActive: filter == .unarchived && boardID == nil && tag == nil && creator == nil) {
                    resetFilters(); filter = .unarchived
                }
                FilterChip(text: L("library.filter.starred"), isActive: filter == .starred) {
                    resetFilters(); filter = .starred
                }
                FilterChip(text: L("library.filter.archived"), isActive: filter == .archived) {
                    resetFilters(); filter = .archived
                }
                Menu {
                    Button { boardID = nil } label: { Text(L("common.all")) }
                    ForEach(model.store.boards) { board in
                        Button { boardID = board.id } label: { Text(board.name) }
                    }
                } label: {
                    chipLabel(boardID == nil ? L("library.filter.board") : (model.store.board(withID: boardID)?.name ?? L("library.filter.board")),
                              active: boardID != nil)
                }
                Menu {
                    Button { tag = nil } label: { Text(L("common.all")) }
                    ForEach(model.store.tagCounts()) { item in
                        Button { tag = item.tag } label: { Text("#\(item.tag) · \(item.count)") }
                    }
                } label: {
                    chipLabel(tag == nil ? L("library.filter.tag") : "#\(tag ?? "")", active: tag != nil)
                }
                Menu {
                    Button { creator = nil } label: { Text(L("common.all")) }
                    ForEach(model.store.creators()) { item in
                        Button { creator = item.name } label: { Text("\(item.name) · \(item.count)") }
                    }
                } label: {
                    chipLabel(creator == nil ? L("library.filter.creator") : (creator ?? ""), active: creator != nil)
                }
                Menu {
                    ForEach(SortMode.allCases) { mode in
                        Button {
                            settings.sortMode = mode
                        } label: {
                            if settings.sortMode == mode {
                                Label(L(mode.titleKey), systemImage: "checkmark")
                            } else {
                                Text(L(mode.titleKey))
                            }
                        }
                    }
                } label: {
                    chipLabel(L("library.sort"), active: false)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
    }

    private func chipLabel(_ text: String, active: Bool) -> some View {
        HStack(spacing: 3) {
            Text(text).font(.footnote.weight(active ? .semibold : .regular))
            Image(systemName: "chevron.down").font(.system(size: 9, weight: .semibold))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(active ? Color.accentColor.opacity(0.18) : Color(UIColor.secondarySystemFill))
        .foregroundColor(active ? .accentColor : .primary)
        .clipShape(Capsule())
    }

    private var postList: some View {
        List {
            ForEach(visiblePosts) { post in
                NavigationLink(destination: PostDetailView(postID: post.id)) {
                    PostRow(post: post,
                            boardName: model.store.board(withID: post.boardID)?.name,
                            localImageURL: post.localImageName.map { model.store.coverImageURL(named: $0) })
                }
                .swipeActions(edge: .leading, allowsFullSwipe: true) {
                    Button {
                        model.store.toggleStar(id: post.id)
                    } label: {
                        Label(L("post.actions.star"), systemImage: post.isStarred ? "star.slash" : "star")
                    }
                    .tint(.orange)
                    Button {
                        model.store.toggleArchive(id: post.id)
                    } label: {
                        Label(L("post.actions.archive"), systemImage: post.isArchived ? "tray.and.arrow.up" : "archivebox")
                    }
                    .tint(.gray)
                }
                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                    Button(role: .destructive) {
                        model.store.delete(ids: [post.id])
                    } label: {
                        Label(L("common.delete"), systemImage: "trash")
                    }
                }
            }
        }
        .listStyle(.plain)
    }

    @ViewBuilder
    private var emptyView: some View {
        if hasActiveFilters {
            EmptyStateView(systemImage: "magnifyingglass",
                           title: L("library.search.empty"),
                           message: L("library.empty.body"),
                           actionTitle: nil,
                           action: nil)
        } else {
            EmptyStateView(systemImage: "square.stack.3d.up",
                           title: L("library.empty.title"),
                           message: L("library.empty.body"),
                           actionTitle: L("library.empty.action"),
                           action: { showAdd = true })
        }
    }

    private var privateLockedView: some View {
        VStack(spacing: 14) {
            Image(systemName: "lock.shield")
                .font(.system(size: 40, weight: .light))
                .foregroundColor(.secondary)
            Text(L("lock.locked")).font(.headline)
            Text(L("library.private.hint"))
                .font(.footnote)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            Button {
                Task { await privacy.unlock() }
            } label: {
                Text(L("lock.unlock")).padding(.horizontal, 8)
            }
            .buttonStyle(.borderedProminent)
            .accessibilityIdentifier("unlockPrivateButton")
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var undoBar: some View {
        HStack {
            Text(L("library.undo")).font(.footnote)
            Spacer()
            Button(L("library.undo.action")) {
                model.store.undoLastDelete()
            }
            .font(.footnote.weight(.semibold))
            Button {
                model.store.clearUndoBuffer()
            } label: {
                Image(systemName: "xmark").font(.caption)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color(UIColor.secondarySystemBackground))
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .navigationBarLeading) {
            HStack(spacing: 12) {
                if settings.privateSpaceEnabled {
                    Button {
                        showPrivate.toggle()
                        if showPrivate && !privacy.isUnlocked {
                            Task { await privacy.unlock() }
                        }
                    } label: {
                        Image(systemName: showPrivate ? "lock.open" : "lock")
                    }
                    .accessibilityIdentifier("privateToggle")
                }
            }
        }
        ToolbarItem(placement: .navigationBarTrailing) {
            HStack(spacing: 14) {
                Menu {
                    Button {
                        saveFromClipboard()
                    } label: {
                        Label(L("library.clipboard.save"), systemImage: "doc.on.clipboard")
                    }
                    Button {
                        showImportPicker = true
                    } label: {
                        Label(L("settings.data.import"), systemImage: "square.and.arrow.down")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
                .accessibilityIdentifier("moreMenu")
                Button {
                    showAdd = true
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityIdentifier("addButton")
            }
        }
    }

    // MARK: 动作

    private func resetFilters() {
        boardID = nil
        tag = nil
        creator = nil
    }

    private func consumePendingBanner() {
        guard let pending = model.pendingBanner else { return }
        banner = pending
        model.pendingBanner = nil
    }

    private func saveFromClipboard() {
        guard let text = UIPasteboard.general.string, let url = URLTools.normalize(text) else {
            banner = L("library.clipboard.empty")
            return
        }
        Task {
            var metadata: LinkMetadata?
            do {
                metadata = try await model.fetcher.fetch(url: url)
            } catch {
                metadata = nil
            }
            var post = Post(url: url.absoluteString,
                            canonicalURL: URLTools.canonicalize(metadata?.canonicalURL ?? url.absoluteString),
                            title: metadata?.title ?? URLTools.displayHost(url.absoluteString),
                            summary: metadata?.summary ?? "",
                            author: metadata?.author ?? "",
                            siteName: metadata?.siteName ?? URLTools.displayHost(url.absoluteString),
                            imageURL: metadata?.imageURL,
                            source: "clipboard")
            post.localImageName = await downloadCoverIfNeeded(imageURL: metadata?.imageURL)
            if model.store.add(post) == nil {
                banner = L("add.duplicate")
            }
        }
    }

    private func downloadCoverIfNeeded(imageURL: String?) async -> String? {
        guard settings.downloadMedia, let imageURL = imageURL, let fetcher = model.fetcher as? MetadataFetcher else {
            return nil
        }
        guard let data = try? await fetcher.downloadImage(imageURL) else { return nil }
        let ext = imageURL.lowercased().contains(".png") ? "png" : "jpg"
        return model.store.storeCoverImage(data: data, fileExtension: ext)
    }

    private func importFile(at url: URL) {
        let needsRelease = url.startAccessingSecurityScopedResource()
        defer { if needsRelease { url.stopAccessingSecurityScopedResource() } }
        do {
            let data = try Data(contentsOf: url)
            let outcome = try model.store.importLibrary(data: data)
            banner = L("settings.import.result", outcome.added, outcome.skippedDuplicate, outcome.skippedPrivate)
        } catch {
            banner = L("settings.import.failed") + " " + error.localizedDescription
        }
    }
}
