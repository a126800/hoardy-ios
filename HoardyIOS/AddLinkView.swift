import SwiftUI
import UIKit

struct AddLinkView: View {
    @EnvironmentObject var model: AppModel
    @EnvironmentObject var settings: SettingsStore
    @Environment(\.presentationMode) var presentationMode

    @State private var urlText = ""
    @State private var tagsText = ""
    @State private var boardID: UUID?
    @State private var isSaving = false
    @State private var errorText: String?
    @State private var duplicatePrompt = false
    @State private var previewTitle: String?

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text(L("add.url"))) {
                    TextField(L("add.url.placeholder"), text: $urlText)
                        .keyboardType(.URL)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                        .accessibilityIdentifier("urlField")
                    Button {
                        if let text = UIPasteboard.general.string {
                            urlText = text.trimmingCharacters(in: .whitespacesAndNewlines)
                        }
                    } label: {
                        Label(L("add.paste"), systemImage: "doc.on.clipboard")
                    }
                    if let previewTitle = previewTitle {
                        Text(previewTitle)
                            .font(.footnote)
                            .foregroundColor(.secondary)
                    }
                }

                Section(header: Text(L("add.board"))) {
                    Picker(L("add.board"), selection: $boardID) {
                        Text(L("post.board.none")).tag(UUID?.none)
                        ForEach(model.store.boards) { board in
                            Text(board.name).tag(UUID?.some(board.id))
                        }
                    }
                }

                Section(header: Text(L("add.tags"))) {
                    TextField(L("add.tags.placeholder"), text: $tagsText)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                }

                if isSaving {
                    Section {
                        HStack(spacing: 8) {
                            ProgressView()
                            Text(L("add.fetching")).font(.footnote).foregroundColor(.secondary)
                        }
                    }
                }

                if let errorText = errorText {
                    Section {
                        Text(errorText).font(.footnote).foregroundColor(.red)
                    }
                }
            }
            .navigationTitle(L("add.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L("common.cancel")) { presentationMode.wrappedValue.dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L("add.save")) { performSave(force: false) }
                        .disabled(isSaving || urlText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        .accessibilityIdentifier("saveLinkButton")
                }
            }
            .alert(isPresented: $duplicatePrompt) {
                Alert(title: Text(L("add.duplicate")),
                      primaryButton: .default(Text(L("add.duplicate.allow"))) { performSave(force: true) },
                      secondaryButton: .cancel(Text(L("common.cancel"))))
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private var parsedTags: [String] {
        tagsText
            .split(whereSeparator: { $0 == "," || $0 == "，" || $0 == " " })
            .map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    private func performSave(force: Bool) {
        guard !isSaving else { return }
        guard let url = URLTools.normalize(urlText) else {
            errorText = L("add.invalid")
            return
        }
        if !force && !settings.allowDuplicates && model.store.isDuplicate(url.absoluteString) {
            duplicatePrompt = true
            return
        }
        isSaving = true
        errorText = nil
        Task {
            var metadata: LinkMetadata?
            var fetchFailed = false
            do {
                metadata = try await model.fetcher.fetch(url: url)
            } catch {
                fetchFailed = true
            }

            var post = Post(url: url.absoluteString,
                            canonicalURL: URLTools.canonicalize(metadata?.canonicalURL ?? url.absoluteString),
                            title: metadata?.title ?? URLTools.displayHost(url.absoluteString),
                            summary: metadata?.summary ?? "",
                            author: metadata?.author ?? "",
                            siteName: metadata?.siteName ?? URLTools.displayHost(url.absoluteString),
                            imageURL: metadata?.imageURL,
                            tags: parsedTags,
                            boardID: boardID,
                            source: "app")
            if let image = metadata?.imageURL, settings.downloadMedia {
                if let fetcher = model.fetcher as? MetadataFetcher,
                   let data = try? await fetcher.downloadImage(image) {
                    let ext = image.lowercased().contains(".png") ? "png" : "jpg"
                    post.localImageName = model.store.storeCoverImage(data: data, fileExtension: ext)
                }
            }

            let added = model.store.add(post, allowDuplicate: true)
            isSaving = false
            if added == nil {
                errorText = L("add.duplicate")
            } else if fetchFailed {
                previewTitle = L("add.fetch.failed")
                presentationMode.wrappedValue.dismiss()
            } else {
                presentationMode.wrappedValue.dismiss()
            }
        }
    }
}
