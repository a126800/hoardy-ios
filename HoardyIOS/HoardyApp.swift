import SwiftUI

@main
struct HoardyApp: App {
    @StateObject private var model = AppModel()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(model)
                .environmentObject(model.settings)
                .environmentObject(model.store)
                .environmentObject(model.privacy)
        }
    }
}

struct RootView: View {
    @EnvironmentObject var model: AppModel
    @EnvironmentObject var settings: SettingsStore

    @State private var languageRevision = 0

    var body: some View {
        TabView {
            LibraryView()
                .tabItem {
                    Label(L("tab.library"), systemImage: "square.stack.3d.up")
                }
            BoardsView()
                .tabItem {
                    Label(L("tab.boards"), systemImage: "square.grid.2x2")
                }
            StudioView()
                .tabItem {
                    Label(L("tab.studio"), systemImage: "wand.and.stars")
                }
            SettingsView()
                .tabItem {
                    Label(L("tab.settings"), systemImage: "gearshape")
                }
        }
        .id(languageRevision)
        .preferredColorScheme(colorScheme)
        .onAppear {
            L10n.preferred = settings.language
        }
        .onChange(of: settings.language) { newValue in
            L10n.preferred = newValue
            languageRevision += 1
        }
    }

    private var colorScheme: ColorScheme? {
        switch settings.appearance {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}
