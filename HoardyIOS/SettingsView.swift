import SwiftUI
import UIKit

struct SettingsView: View {
    @EnvironmentObject var model: AppModel
    @EnvironmentObject var settings: SettingsStore
    @EnvironmentObject var privacy: PrivacyLock

    @State private var showImportPicker = false
    @State private var exportURL: URL?
    @State private var showExportShare = false
    @State private var activeAlert: SettingsAlert?

    var body: some View {
        NavigationView {
            Form {
                appearanceSection
                languageSection
                behaviorSection
                privateSection
                dataSection
                desktopSection
                aboutSection
            }
            .navigationTitle(L("settings.title"))
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showImportPicker) {
                DocumentPicker(onPicked: { url in
                    showImportPicker = false
                    importFile(at: url)
                }, onCancel: {
                    showImportPicker = false
                })
            }
            .sheet(isPresented: $showExportShare) {
                if let exportURL = exportURL {
                    ActivityView(items: [exportURL])
                }
            }
            .alert(item: $activeAlert) { alert in
                switch alert {
                case .message(let text):
                    return Alert(title: Text(text), dismissButton: .default(Text(L("common.ok"))))
                case .wipe:
                    return Alert(title: Text(L("settings.data.wipe.confirm")),
                                 primaryButton: .destructive(Text(L("common.delete"))) {
                                     model.store.wipeAll()
                                     activeAlert = .message(L("settings.wiped"))
                                 },
                                 secondaryButton: .cancel(Text(L("common.cancel"))))
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    // MARK: 段落

    private var appearanceSection: some View {
        Section(header: Text(L("settings.appearance"))) {
            Picker(L("settings.appearance"), selection: $settings.appearance) {
                ForEach(AppearanceMode.allCases) { mode in
                    Text(L(mode.titleKey)).tag(mode)
                }
            }
            .pickerStyle(SegmentedPickerStyle())
            .accessibilityIdentifier("appearancePicker")
        }
    }

    private var languageSection: some View {
        Section(header: Text(L("settings.language")), footer: Text(L("settings.language.note"))) {
            Picker(L("settings.language"), selection: $settings.language) {
                ForEach(AppLanguage.allCases) { language in
                    Text(L(language.titleKey)).tag(language)
                }
            }
        }
    }

    private var behaviorSection: some View {
        Section(header: Text(L("settings.behavior"))) {
            Toggle(L("settings.allowDuplicates"), isOn: $settings.allowDuplicates)
                .accessibilityIdentifier("allowDuplicatesToggle")
            Toggle(L("settings.downloadMedia"), isOn: $settings.downloadMedia)
            Picker(L("library.sort"), selection: $settings.sortMode) {
                ForEach(SortMode.allCases) { mode in
                    Text(L(mode.titleKey)).tag(mode)
                }
            }
        }
    }

    private var privateSection: some View {
        Section(header: Text(L("settings.private")), footer: Text(L("settings.private.note"))) {
            Toggle(L("settings.private.enable"), isOn: $settings.privateSpaceEnabled)
                .accessibilityIdentifier("privateSpaceToggle")
            if settings.privateSpaceEnabled {
                Button(L("settings.private.lockNow")) {
                    privacy.lock()
                }
                .disabled(!privacy.isUnlocked)
            }
        }
    }

    private var dataSection: some View {
        Section(header: Text(L("settings.data")), footer: Text(L("settings.data.info")).font(.caption2)) {
            Button {
                exportLibrary()
            } label: {
                Label(L("settings.data.export"), systemImage: "square.and.arrow.up")
            }
            .accessibilityIdentifier("exportButton")
            Button {
                showImportPicker = true
            } label: {
                Label(L("settings.data.import"), systemImage: "square.and.arrow.down")
            }
            Button(role: .destructive) {
                activeAlert = .wipe
            } label: {
                Label(L("settings.data.wipe"), systemImage: "trash")
            }
        }
    }

    private var desktopSection: some View {
        Section(header: Text(L("settings.desktop")), footer: Text(L("settings.desktop.note"))) {
            ForEach(desktopOnlyFeatures, id: \.self) { key in
                HStack(alignment: .top) {
                    Text(L(key))
                        .font(.footnote)
                    Spacer(minLength: 8)
                    Text(L("settings.desktop.status"))
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
        }
    }

    private var desktopOnlyFeatures: [String] {
        [
            "settings.desktop.menubar",
            "settings.desktop.login",
            "settings.desktop.icloud",
            "settings.desktop.cli",
            "settings.desktop.chrome",
            "settings.desktop.telegram",
            "settings.desktop.sparkle",
            "settings.desktop.imagegen"
        ]
    }

    private var aboutSection: some View {
        Section(header: Text(L("settings.about"))) {
            HStack {
                Text(L("settings.about.version"))
                Spacer()
                Text("\(AppInfo.version) (\(AppInfo.build))")
                    .foregroundColor(.secondary)
            }
            HStack {
                Text(L("settings.about.bundle"))
                Spacer()
                Text(AppInfo.bundleID)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            Link(destination: URL(string: "https://github.com/a126800/hoardy-ios")!) {
                Label(L("settings.about.source"), systemImage: "chevron.left.forwardslash.chevron.right")
            }
        }
    }

    // MARK: 动作

    private func exportLibrary() {
        do {
            let data = try model.store.exportLibrary()
            let url = FileManager.default.temporaryDirectory
                .appendingPathComponent("hoardy-backup-\(Int(Date().timeIntervalSince1970)).json")
            try data.write(to: url, options: [.atomic])
            exportURL = url
            showExportShare = true
        } catch {
            activeAlert = .message(L("settings.export.failed") + " " + error.localizedDescription)
        }
    }

    private func importFile(at url: URL) {
        let needsRelease = url.startAccessingSecurityScopedResource()
        defer { if needsRelease { url.stopAccessingSecurityScopedResource() } }
        do {
            let data = try Data(contentsOf: url)
            let outcome = try model.store.importLibrary(data: data)
            activeAlert = .message(L("settings.import.result", outcome.added, outcome.skippedDuplicate, outcome.skippedPrivate))
        } catch {
            activeAlert = .message(L("settings.import.failed") + " " + error.localizedDescription)
        }
    }
}

enum SettingsAlert: Identifiable {
    case message(String)
    case wipe

    var id: String {
        switch self {
        case .message(let text): return "message-" + text
        case .wipe: return "wipe"
        }
    }
}
