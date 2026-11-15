import SwiftUI

@main struct ClassicalGuideApp: App {
    private let catalogResult = Result { try Catalog.load() }
    var body: some Scene {
        WindowGroup {
            switch catalogResult {
            case .success(let catalog): AppRoot(catalog: catalog)
            case .failure(let error):
                ContentUnavailableView(Lang.t("曲库暂时无法打开", "The catalogue can't be opened right now"), systemImage: "music.note.list", description: Text(error.localizedDescription))
            }
        }
    }
}

struct AppRoot: View {
    let catalog: Catalog
    @State private var store: LearningStore
    @AppStorage(AppLanguage.storageKey) private var language = AppLanguage.system
    private var l10n: L10n { L10n(lang: language.resolved) }
    init(catalog: Catalog) {
        self.catalog = catalog
        var defaults = UserDefaults.standard
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-ui-testing") {
            let suite = "me.zhuhong.classicalguide.ui-testing"
            defaults = UserDefaults(suiteName: suite) ?? .standard
            if ProcessInfo.processInfo.arguments.contains("-reset-ui-testing") {
                defaults.removePersistentDomain(forName: suite)
                UserDefaults.standard.removeObject(forKey: AppLanguage.storageKey)
            }
        }
        #endif
        let store = LearningStore(catalog: catalog, defaults: defaults)
        #if DEBUG
        // Screenshot helper: `-seed-listened 7` marks the first seven pieces as listened (UI-testing store only).
        let args = ProcessInfo.processInfo.arguments
        if args.contains("-ui-testing"), let i = args.firstIndex(of: "-seed-listened"), i + 1 < args.count, let n = Int(args[i + 1]) {
            for work in catalog.works.prefix(n) where !store.snapshot.listened.contains(work.id) { store.toggleListened(work.id) }
        }
        #endif
        _store = State(initialValue: store)
    }
    var body: some View {
        let l = l10n
        TabView {
            NavigationStack { JourneyView(catalog: catalog) }
                .tabItem { Label(l.t("听见", "Listen"), systemImage: "sparkles") }
            NavigationStack { LibraryView(catalog: catalog) }
                .tabItem { Label(l.t("曲库", "Library"), systemImage: "music.note.list") }
            NavigationStack { CollectionView(catalog: catalog) }
                .tabItem { Label(l.t("我的", "My Listening"), systemImage: "bookmark") }
        }
        .tint(GuideTheme.accent)
        .preferredColorScheme(.dark)
        .environment(store)
        .environment(\.l10n, l)
        .environment(\.locale, l.locale)
        .alert(l.t("学习记录", "Listening history"), isPresented: Binding(get: { store.errorMessage != nil }, set: { if !$0 { store.errorMessage = nil } })) {
            Button(l.t("知道了", "OK"), role: .cancel) { store.errorMessage = nil }
        } message: { Text(store.errorMessage ?? "") }
    }
}
