import SwiftUI
import UIKit

struct DraftEditorView: View {
    @EnvironmentObject var model: AppModel

    let projectID: UUID
    let platform: SocialPlatform

    @State private var showShare = false
    @State private var banner: String?

    private var project: StudioProject? {
        model.store.project(withID: projectID)
    }

    private var draft: StudioDraft {
        project?.draft(for: platform) ?? StudioDraft()
    }

    private var imageCount: Int {
        project?.imageCount(for: platform) ?? 0
    }

    private var issues: [ValidationIssue] {
        PlatformRules.validate(platform: platform, draft: draft, imageCount: imageCount)
    }

    private var limit: Int {
        PlatformRules.characterLimit(for: platform, premium: false)
    }

    var body: some View {
        Form {
            textSections

            if platform == .instagram {
                Section(header: Text(L("drafts.hashtags"))) {
                    TextField("#hashtags", text: hashtagBinding)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                }
            }

            imageSection

            Section(header: Text(L("studio.drafts.check"))) {
                if issues.isEmpty {
                    Label(L("rules.ready"), systemImage: "checkmark.circle.fill")
                        .foregroundColor(.green)
                        .font(.footnote)
                } else {
                    ForEach(issues) { issue in
                        HStack(alignment: .top, spacing: 6) {
                            Image(systemName: issue.severity == .error ? "xmark.octagon.fill" : "exclamationmark.triangle.fill")
                                .font(.caption2)
                                .foregroundColor(issue.severity == .error ? .red : .orange)
                            Text(issue.message)
                                .font(.footnote)
                                .foregroundColor(issue.severity == .error ? .red : .orange)
                        }
                    }
                }
            }

            Section {
                Button {
                    UIPasteboard.general.string = PlatformRules.compose(platform: platform, draft: draft)
                    banner = L("studio.copy.ok")
                } label: {
                    Label(L("studio.drafts.copy"), systemImage: "doc.on.doc")
                }
                Button {
                    showShare = true
                } label: {
                    Label(L("studio.drafts.export"), systemImage: "square.and.arrow.up")
                }
            }
        }
        .navigationTitle(L(platform.titleKey))
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showShare) {
            ActivityView(items: exportItems())
        }
        .alert(isPresented: Binding(get: { banner != nil }, set: { if !$0 { banner = nil } })) {
            Alert(title: Text(banner ?? ""), dismissButton: .default(Text(L("common.ok"))))
        }
    }

    @ViewBuilder
    private var textSections: some View {
        switch platform {
        case .x:
            Section(header: fieldHeader(L("drafts.text"), count: draft.text.count)) {
                TextEditor(text: binding(\.text))
                    .frame(minHeight: 140)
                    .accessibilityIdentifier("draftTextEditor")
            }
            Section(header: Text(L("drafts.hashtags"))) {
                TextField("#hashtags", text: hashtagBinding)
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
            }
        case .instagram:
            Section(header: fieldHeader(L("drafts.text"), count: draft.text.count)) {
                TextEditor(text: binding(\.text))
                    .frame(minHeight: 160)
            }
        case .facebook:
            Section(header: fieldHeader(L("drafts.primaryText"), count: draft.primaryText.count)) {
                TextEditor(text: binding(\.primaryText))
                    .frame(minHeight: 110)
            }
            Section(header: Text(L("drafts.headline"))) {
                TextField(L("drafts.headline"), text: binding(\.headline))
            }
            Section(header: Text(L("drafts.description"))) {
                TextField(L("drafts.description.placeholder"), text: binding(\.description))
            }
            Section(header: Text(L("drafts.link"))) {
                TextField("https://…", text: binding(\.linkURL))
                    .keyboardType(.URL)
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
            }
        case .whatsapp:
            Section(header: fieldHeader(L("drafts.description"), count: draft.description.count)) {
                TextEditor(text: binding(\.description))
                    .frame(minHeight: 90)
            }
            Section(header: Text(L("drafts.headline"))) {
                TextField(L("drafts.headline"), text: binding(\.headline))
            }
            Section(header: Text(L("drafts.link"))) {
                TextField("https://…", text: binding(\.linkURL))
                    .keyboardType(.URL)
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
            }
        }
    }

    private func fieldHeader(_ title: String, count: Int) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(L("drafts.counter", count, limit))
                .font(.caption2)
                .foregroundColor(count > limit ? .red : .secondary)
        }
    }

    @ViewBuilder
    private var imageSection: some View {
        if let project = project, !project.slots.isEmpty {
            Section(header: Text(L("drafts.images"))) {
                ForEach(project.slots) { slot in
                    Button {
                        toggleSlot(slot.id, project: project)
                    } label: {
                        HStack {
                            if let version = slot.selectedVersion {
                                RemoteImage(remoteURLString: nil,
                                            localFileURL: model.store.imageFileURL(projectID: project.id,
                                                                                   slotID: slot.id,
                                                                                   fileName: version.fileName))
                                    .frame(width: 40, height: 40)
                                    .clipped()
                                    .clipShape(RoundedRectangle(cornerRadius: 6))
                            }
                            Text(slot.prompt.isEmpty ? slot.aspect : slot.prompt)
                                .font(.footnote)
                                .foregroundColor(.primary)
                                .lineLimit(1)
                            Spacer()
                            Image(systemName: isSelected(slot.id, project: project) ? "checkmark.circle.fill" : "circle")
                                .foregroundColor(isSelected(slot.id, project: project) ? .accentColor : .secondary)
                        }
                    }
                }
            }
        }
    }

    private func isSelected(_ slotID: UUID, project: StudioProject) -> Bool {
        if draft.selectedSlotIDs.isEmpty { return true }
        return draft.selectedSlotIDs.contains(slotID)
    }

    private func toggleSlot(_ slotID: UUID, project: StudioProject) {
        var updated = draft
        var ids = updated.selectedSlotIDs
        if ids.isEmpty { ids = project.slots.map { $0.id } }
        if let index = ids.firstIndex(of: slotID) {
            ids.remove(at: index)
        } else {
            ids.append(slotID)
        }
        updated.selectedSlotIDs = ids
        model.store.updateDraft(updated, platform: platform, projectID: projectID)
    }

    private func binding(_ keyPath: WritableKeyPath<StudioDraft, String>) -> Binding<String> {
        Binding<String>(get: {
            draft[keyPath: keyPath]
        }, set: { newValue in
            var updated = draft
            updated[keyPath: keyPath] = newValue
            model.store.updateDraft(updated, platform: platform, projectID: projectID)
        })
    }

    private var hashtagBinding: Binding<String> {
        Binding<String>(get: {
            draft.hashtags.joined(separator: " ")
        }, set: { newValue in
            var updated = draft
            updated.hashtags = newValue
                .split(whereSeparator: { $0 == " " || $0 == "," || $0 == "#" || $0 == "，" })
                .map { String($0) }
                .filter { !$0.isEmpty }
            model.store.updateDraft(updated, platform: platform, projectID: projectID)
        })
    }

    private func exportItems() -> [Any] {
        var items: [Any] = []
        let text = PlatformRules.compose(platform: platform, draft: draft)
        if !text.isEmpty { items.append(text) }
        if let project = project {
            for slot in project.slots where isSelected(slot.id, project: project) {
                if let version = slot.selectedVersion {
                    let url = model.store.imageFileURL(projectID: project.id, slotID: slot.id, fileName: version.fileName)
                    if FileManager.default.fileExists(atPath: url.path) {
                        items.append(url)
                    }
                }
            }
        }
        return items
    }
}
