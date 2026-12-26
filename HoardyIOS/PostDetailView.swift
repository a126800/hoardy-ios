import SwiftUI
import UIKit

struct PostDetailView: View {
    @EnvironmentObject var model: AppModel
    @EnvironmentObject var settings: SettingsStore
    @Environment(\.presentationMode) var presentationMode

    let postID: UUID

    @State private var notes = ""
    @State private var newTag = ""
    @State private var showSafari = false
    @State private var showShare = false
    @State private var showStudioPicker = false
    @State private var notesLoaded = false
    @State private var activeAlert: PostAlert?

    enum PostAlert: Identifiable {
        case delete
        case banner(String)

        var id: String {
            switch self {
            case .delete: return "delete"
            case .banner(let text): return "banner-" + text
            }
        }
    }

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter
    }()

    var body: some View {
        Group {
            if let post = model.store.post(withID: postID) {
                content(for: post)
            } else {
                EmptyStateView(systemImage: "questionmark.folder",
                               title: L("post.notfound"),
                               message: "",
                               actionTitle: nil,
                               action: nil)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
    }

    private func content(for post: Post) -> some View {
        List {
            Section {
                header(for: post)
            }
            Section {
                actionRow(for: post)
            }
            Section(header: Text(L("post.notes"))) {
                TextEditor(text: $notes)
                    .frame(minHeight: 110)
                    .accessibilityIdentifier("notesEditor")
                    .onChange(of: notes) { newValue in
                        model.store.mutatePost(id: post.id) { $0.notes = newValue }
                    }
            }
            Section(header: Text(L("post.tags"))) {
                tagSection(for: post)
            }
            Section(header: Text(L("post.board"))) {
                Picker(L("post.board"), selection: Binding<UUID?>(
                    get: { post.boardID },
                    set: { model.store.setBoard($0, for: post.id) }
                )) {
                    Text(L("post.board.none")).tag(UUID?.none)
                    ForEach(model.store.boards) { board in
                        Text(board.name).tag(UUID?.some(board.id))
                    }
                }
            }
            Section {
                Button {
                    showStudioPicker = true
                } label: {
                    Label(L("post.actions.studio"), systemImage: "wand.and.stars")
                }
                Button {
                    model.store.setPrivate(true, id: post.id)
                    presentationMode.wrappedValue.dismiss()
                } label: {
                    Label(L("post.actions.private"), systemImage: "lock")
                }
                Button(role: .destructive) {
                    activeAlert = .delete
                } label: {
                    Label(L("common.delete"), systemImage: "trash")
                }
                .accessibilityIdentifier("deletePostButton")
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(post.title.isEmpty ? URLTools.displayHost(post.url) : post.title)
        .onAppear {
            if !notesLoaded {
                notes = post.notes
                notesLoaded = true
                if settings.privateSpaceEnabled && post.isPrivate && !model.privacy.isUnlocked {
                    Task { await model.privacy.unlock() }
                }
            }
        }
        .sheet(isPresented: $showSafari) {
            if let url = URLTools.normalize(post.url) {
                SafariView(url: url).ignoresSafeArea()
            }
        }
        .sheet(isPresented: $showShare) {
            ActivityView(items: shareItems(for: post))
        }
        .sheet(isPresented: $showStudioPicker) {
            StudioPickerSheet(postID: post.id)
                .environmentObject(model)
        }
        .alert(item: $activeAlert) { alert in
            switch alert {
            case .delete:
                return Alert(title: Text(L("common.delete") + " " + post.title),
                             message: nil,
                             primaryButton: .destructive(Text(L("common.delete"))) {
                                 model.store.delete(ids: [post.id])
                                 presentationMode.wrappedValue.dismiss()
                             },
                             secondaryButton: .cancel(Text(L("common.cancel"))))
            case .banner(let text):
                return Alert(title: Text(text), dismissButton: .default(Text(L("common.ok"))))
            }
        }
    }

    private func header(for post: Post) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            if let imageURL = post.localImageName {
                RemoteImage(remoteURLString: post.imageURL,
                            localFileURL: model.store.coverImageURL(named: imageURL))
                    .frame(maxWidth: .infinity)
                    .frame(height: 180)
                    .clipped()
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            } else if post.imageURL != nil {
                RemoteImage(remoteURLString: post.imageURL, localFileURL: nil)
                    .frame(maxWidth: .infinity)
                    .frame(height: 180)
                    .clipped()
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }

            Text(post.title.isEmpty ? post.url : post.title)
                .font(.title3.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)

            if !post.summary.isEmpty {
                Text(post.summary)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack(spacing: 6) {
                if !post.author.isEmpty {
                    Text(post.author).font(.caption).foregroundColor(.secondary)
                    Text("·").font(.caption).foregroundColor(.secondary)
                }
                Text(URLTools.displayHost(post.url)).font(.caption).foregroundColor(.secondary)
            }

            Text(L("post.meta.saved", PostDetailView.dateFormatter.string(from: post.createdAt)))
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 4)
    }

    private func actionRow(for post: Post) -> some View {
        HStack(spacing: 4) {
            actionButton("safari", L("post.actions.open")) { showSafari = true }
                .accessibilityIdentifier("openActionButton")
            actionButton("square.and.arrow.up", L("post.actions.share")) { showShare = true }
                .accessibilityIdentifier("shareActionButton")
            actionButton("doc.on.doc", L("post.actions.copy")) {
                UIPasteboard.general.string = post.url
                activeAlert = .banner(L("post.copied"))
            }
            .accessibilityIdentifier("copyActionButton")
            actionButton(post.isStarred ? "star.fill" : "star", post.isStarred ? L("post.actions.unstar") : L("post.actions.star")) {
                model.store.toggleStar(id: post.id)
            }
            actionButton(post.isArchived ? "tray.and.arrow.up" : "archivebox",
                         post.isArchived ? L("post.actions.unarchive") : L("post.actions.archive")) {
                model.store.toggleArchive(id: post.id)
            }
        }
    }

    private func actionButton(_ systemImage: String, _ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: systemImage).font(.system(size: 17))
                Text(title)
                    .font(.system(size: 9))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
        .foregroundColor(.accentColor)
    }

    private func tagSection(for post: Post) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            if post.tags.isEmpty {
                Text(L("post.tags")).font(.footnote).foregroundColor(.secondary)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(post.tags, id: \.self) { tag in
                            TagChip(text: tag) {
                                model.store.removeTag(tag, from: post.id)
                            }
                        }
                    }
                }
            }
            HStack {
                TextField(L("post.tags.add"), text: $newTag)
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
                Button(L("common.add")) {
                    model.store.addTag(newTag, to: post.id)
                    newTag = ""
                }
                .disabled(newTag.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
    }

    private func shareItems(for post: Post) -> [Any] {
        var items: [Any] = []
        if let url = URLTools.normalize(post.url) { items.append(url) }
        if !post.title.isEmpty { items.append(post.title) }
        return items.isEmpty ? [post.url] : items
    }
}

struct StudioPickerSheet: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.presentationMode) var presentationMode

    let postID: UUID
    @State private var newProjectName = ""

    var body: some View {
        NavigationView {
            List {
                Section {
                    HStack {
                        TextField(L("studio.name"), text: $newProjectName)
                        Button(L("common.create")) {
                            if let project = model.store.createProject(name: newProjectName) {
                                model.store.addReference(postID: postID, to: project.id)
                                presentationMode.wrappedValue.dismiss()
                            }
                        }
                        .disabled(newProjectName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }
                Section {
                    ForEach(model.store.projects) { project in
                        Button {
                            model.store.addReference(postID: postID, to: project.id)
                            presentationMode.wrappedValue.dismiss()
                        } label: {
                            HStack {
                                Text(project.name)
                                Spacer()
                                Text(L("studio.refs") + " \(project.referenceIDs.count)")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                }
            }
            .navigationTitle(L("post.actions.studio"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L("common.cancel")) { presentationMode.wrappedValue.dismiss() }
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
}
