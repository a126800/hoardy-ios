import SwiftUI
import UIKit

struct StudioView: View {
    @EnvironmentObject var model: AppModel

    @State private var editorTarget: StudioEditorTarget?
    @State private var deletingProject: StudioProject?

    var body: some View {
        NavigationView {
            Group {
                if model.store.projects.isEmpty {
                    EmptyStateView(systemImage: "wand.and.stars",
                                   title: L("studio.empty.title"),
                                   message: L("studio.empty.body"),
                                   actionTitle: L("studio.new"),
                                   action: { editorTarget = .create })
                } else {
                    List {
                        ForEach(model.store.projects) { project in
                            NavigationLink(destination: StudioProjectView(projectID: project.id)) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(project.name).font(.body)
                                    Text(L("studio.refs") + " \(project.referenceIDs.count) · " + L("studio.slots") + " \(project.slots.count)")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            }
                            .contextMenu {
                                Button {
                                    editorTarget = .rename(project)
                                } label: {
                                    Label(L("studio.rename"), systemImage: "pencil")
                                }
                                Button(role: .destructive) {
                                    deletingProject = project
                                } label: {
                                    Label(L("studio.delete"), systemImage: "trash")
                                }
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle(L("studio.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        editorTarget = .create
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityIdentifier("addProjectButton")
                }
            }
            .sheet(item: $editorTarget) { target in
                StudioEditorSheet(target: target, onFinish: { editorTarget = nil })
                    .environmentObject(model)
            }
            .alert(item: $deletingProject) { project in
                Alert(title: Text(L("studio.delete") + " " + project.name),
                      message: Text(L("studio.delete.confirm", project.name)),
                      primaryButton: .destructive(Text(L("common.delete"))) {
                          model.store.deleteProject(id: project.id)
                      },
                      secondaryButton: .cancel(Text(L("common.cancel"))))
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
}

enum StudioEditorTarget: Identifiable {
    case create
    case rename(StudioProject)

    var id: String {
        switch self {
        case .create: return "create"
        case .rename(let project): return project.id.uuidString
        }
    }

    var existingProject: StudioProject? {
        switch self {
        case .create: return nil
        case .rename(let project): return project
        }
    }
}

struct StudioEditorSheet: View {
    @EnvironmentObject var model: AppModel

    @Environment(\.dismiss) private var dismiss

    let target: StudioEditorTarget
    var onFinish: () -> Void = {}
    @State private var name = ""

    private func close() {
        onFinish()
        dismiss()
    }

    private func commit() {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        if let project = target.existingProject {
            model.store.renameProject(id: project.id, to: trimmed)
        } else if model.store.createProject(name: trimmed) == nil {
            return
        }
        close()
    }

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text(L("studio.name"))) {
                    TextField(L("studio.name"), text: $name)
                        .accessibilityIdentifier("projectNameField")
                }
                Section(footer: Text(L("studio.pro.note")).font(.caption2)) {
                    Button {
                        commit()
                    } label: {
                        Text(L("common.save")).frame(maxWidth: .infinity)
                    }
                    .accessibilityIdentifier("saveProjectButton")
                }
            }
            .navigationTitle(target.existingProject == nil ? L("studio.new") : L("common.rename"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L("common.cancel")) { close() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L("common.save")) { commit() }
                        .accessibilityIdentifier("saveProjectNavButton")
                }
            }
            .onAppear {
                name = target.existingProject?.name ?? ""
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
}

struct StudioProjectView: View {
    @EnvironmentObject var model: AppModel

    let projectID: UUID

    @State private var showReferencePicker = false
    @State private var showPhotoPicker = false

    private var project: StudioProject? {
        model.store.project(withID: projectID)
    }

    var body: some View {
        Group {
            if let project = project {
                content(for: project)
            } else {
                EmptyStateView(systemImage: "questionmark.folder",
                               title: L("studio.empty.title"),
                               message: "",
                               actionTitle: nil,
                               action: nil)
            }
        }
        .navigationTitle(project?.name ?? L("studio.title"))
        .navigationBarTitleDisplayMode(.inline)
    }

    private func content(for project: StudioProject) -> some View {
        List {
            Section(header: Text(L("studio.idea"))) {
                TextEditor(text: Binding<String>(
                    get: { project.analysis },
                    set: { newValue in
                        model.store.mutateProject(id: project.id) { $0.analysis = newValue }
                    }
                ))
                .frame(minHeight: 90)
            }

            Section(header: Text(L("studio.refs"))) {
                if project.referenceIDs.isEmpty {
                    Text(L("studio.refs.empty")).font(.footnote).foregroundColor(.secondary)
                } else {
                    ForEach(model.store.references(in: project)) { post in
                        NavigationLink(destination: PostDetailView(postID: post.id)) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(post.title.isEmpty ? post.url : post.title)
                                    .font(.subheadline)
                                    .lineLimit(2)
                                Text(URLTools.displayHost(post.url))
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }
                        }
                        .swipeActions(edge: .trailing) {
                            Button(role: .destructive) {
                                model.store.removeReference(postID: post.id, from: project.id)
                            } label: {
                                Label(L("studio.refs.remove"), systemImage: "minus.circle")
                            }
                        }
                    }
                }
                Button {
                    showReferencePicker = true
                } label: {
                    Label(L("studio.refs.add"), systemImage: "plus.circle")
                }
                .accessibilityIdentifier("addReferenceButton")
            }

            Section(header: Text(L("studio.drafts"))) {
                ForEach(SocialPlatform.allCases) { platform in
                    NavigationLink(destination: DraftEditorView(projectID: project.id, platform: platform)) {
                        draftRow(platform: platform, project: project)
                    }
                }
            }

            Section(header: Text(L("studio.slots"))) {
                if project.slots.isEmpty {
                    Text(L("studio.slots.empty")).font(.footnote).foregroundColor(.secondary)
                } else {
                    ForEach(project.slots) { slot in
                        slotRow(slot: slot, project: project)
                    }
                }
                Button {
                    showPhotoPicker = true
                } label: {
                    Label(L("studio.slots.add"), systemImage: "photo.badge.plus")
                }
                .accessibilityIdentifier("addSlotButton")
            }

            Section {
                Text(L("studio.pro.note"))
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
        .listStyle(.insetGrouped)
        .sheet(isPresented: $showReferencePicker) {
            ReferencePickerSheet(projectID: project.id, onFinish: { showReferencePicker = false })
                .environmentObject(model)
        }
        .sheet(isPresented: $showPhotoPicker) {
            PhotoPicker(onPicked: { data, ext, width, height in
                showPhotoPicker = false
                if let slotID = model.store.addSlot(projectID: project.id, prompt: "", aspect: "1:1") {
                    _ = model.store.addImageVersion(projectID: project.id,
                                                    slotID: slotID,
                                                    data: data,
                                                    fileExtension: ext,
                                                    width: width,
                                                    height: height)
                }
            }, onCancel: {
                showPhotoPicker = false
            })
        }
    }

    private func draftRow(platform: SocialPlatform, project: StudioProject) -> some View {
        let draft = project.draft(for: platform)
        let issues = PlatformRules.validate(platform: platform,
                                            draft: draft,
                                            imageCount: project.imageCount(for: platform))
        let blocking = PlatformRules.blockingIssues(issues).count
        return HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(L(platform.titleKey)).font(.subheadline)
                Text(PlatformRules.compose(platform: platform, draft: draft).isEmpty
                     ? L("drafts.empty")
                     : String(PlatformRules.compose(platform: platform, draft: draft).prefix(40)))
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }
            Spacer()
            if blocking > 0 {
                Text("\(blocking)")
                    .font(.caption2.weight(.bold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.red)
                    .clipShape(Capsule())
            } else {
                Image(systemName: "checkmark.circle.fill")
                    .font(.caption)
                    .foregroundColor(.green)
            }
        }
    }

    private func slotRow(slot: ImageSlot, project: StudioProject) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            if let version = slot.selectedVersion {
                RemoteImage(remoteURLString: nil,
                            localFileURL: model.store.imageFileURL(projectID: project.id,
                                                                   slotID: slot.id,
                                                                   fileName: version.fileName))
                    .frame(maxWidth: .infinity)
                    .frame(height: 140)
                    .clipped()
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            TextField(L("studio.slots.prompt"), text: Binding<String>(
                get: { slot.prompt },
                set: { newValue in
                    model.store.mutateProject(id: project.id) { project in
                        if let index = project.slots.firstIndex(where: { $0.id == slot.id }) {
                            project.slots[index].prompt = newValue
                        }
                    }
                }
            ))
            .font(.footnote)
            HStack {
                Text("\(slot.versions.count) · \(slot.aspect)")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                Spacer()
                Button(role: .destructive) {
                    model.store.deleteSlot(slotID: slot.id, projectID: project.id)
                } label: {
                    Label(L("studio.slots.delete"), systemImage: "trash")
                        .font(.caption2)
                }
            }
        }
        .padding(.vertical, 2)
    }
}

struct ReferencePickerSheet: View {
    @EnvironmentObject var model: AppModel

    @Environment(\.dismiss) private var dismiss

    let projectID: UUID
    var onFinish: () -> Void = {}
    @State private var searchText = ""

    private func close() {
        onFinish()
        dismiss()
    }

    private var candidates: [Post] {
        model.store.posts.filter { !$0.isPrivate }
            .filter { searchText.isEmpty || $0.title.lowercased().contains(searchText.lowercased()) }
            .sorted { $0.createdAt > $1.createdAt }
    }

    var body: some View {
        NavigationView {
            List(candidates) { post in
                Button {
                    model.store.addReference(postID: post.id, to: projectID)
                    close()
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(post.title.isEmpty ? post.url : post.title)
                            .font(.subheadline)
                            .foregroundColor(.primary)
                        Text(URLTools.displayHost(post.url))
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }
            }
            .listStyle(.plain)
            .searchable(text: $searchText, prompt: L("library.search"))
            .navigationTitle(L("studio.refs.add"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L("common.cancel")) { close() }
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
}
