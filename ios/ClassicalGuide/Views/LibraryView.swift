import SwiftUI

struct LibraryView: View {
    let catalog: Catalog
    @Environment(LearningStore.self) private var store
    @Environment(\.l10n) private var l
    @State private var query = ""
    @State private var filter = WorkFilter.all
    @State private var composerID: String?
    private var filtered: [Work] {
        catalog.works.filter {
            l.matches($0, query: query, in: catalog) && filter.includes($0, listened: store.snapshot.listened)
            && (composerID == nil || $0.composerID == composerID)
        }
    }
    private var sortedComposers: [Composer] { catalog.composers.sorted { $0.latinName < $1.latinName } }
    var body: some View {
        List {
            Section {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(WorkFilter.allCases) { item in
                            Button { filter = item } label: {
                                Text(item.label(l)).font(.subheadline.weight(.medium))
                                    .padding(.horizontal, 14).padding(.vertical, 8)
                                    .background(filter == item ? GuideTheme.text : Color.clear, in: Capsule())
                                    .overlay(Capsule().stroke(filter == item ? Color.clear : GuideTheme.line, lineWidth: 1))
                                    .foregroundStyle(filter == item ? GuideTheme.ink : GuideTheme.dim)
                            }.buttonStyle(.plain)
                                .accessibilityAddTraits(filter == item ? [.isSelected] : [])
                        }
                    }.padding(.vertical, 4)
                }
                HStack {
                    Text(l.t("\(filtered.count) 首作品", filtered.count == 1 ? "1 piece" : "\(filtered.count) pieces"))
                        .font(.caption).foregroundStyle(GuideTheme.dim)
                    Spacer()
                    Menu {
                        Button(l.t("全部作曲家", "All composers")) { composerID = nil }
                        ForEach(sortedComposers) { composer in
                            Button(l.name(composer)) { composerID = composer.id }
                        }
                    } label: {
                        Label(catalog.composers.first { $0.id == composerID }.map { l.name($0) } ?? l.t("作曲家", "Composer"),
                              systemImage: "line.3.horizontal.decrease")
                            .font(.subheadline)
                    }
                }
            }.listRowBackground(Color.clear).listRowSeparator(.hidden)
            if filtered.isEmpty {
                ContentUnavailableView {
                    Label(l.t("没有找到作品", "No pieces found"), systemImage: "magnifyingglass")
                } description: { Text(l.t("试试作品名、作曲家、英文标题或演奏者。", "Try a title, composer or performer, in English or Chinese.")) }
                actions: { Button(l.t("清除筛选", "Clear filters")) { query = ""; filter = .all; composerID = nil } }
                    .listRowBackground(Color.clear)
            } else {
                ForEach(filtered) { WorkLink(work: $0, catalog: catalog) }
            }
        }
        .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: l.t("作品、作曲家、演奏者", "Pieces, composers, performers"))
        .scrollContentBackground(.hidden).background(GuideTheme.paper)
        .navigationTitle(l.t("曲库", "Library"))
        .toolbar { ToolbarItem(placement: .topBarTrailing) {
            NavigationLink { ComposersView(catalog: catalog) } label: { Image(systemName: "person.2").accessibilityLabel(l.t("作曲家索引", "Composer index")) }
        } }
    }
}

struct ComposersView: View {
    let catalog: Catalog
    @Environment(\.l10n) private var l
    var body: some View {
        List(catalog.composers.sorted { $0.latinName < $1.latinName }) { composer in
            NavigationLink { ComposerView(composer: composer, catalog: catalog) } label: {
                HStack(spacing: 16) {
                    ComposerMark(composer: composer, size: 44)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(l.name(composer)).font(.headline).foregroundStyle(GuideTheme.text)
                        Text(l.isEnglish ? l.era(composer) : "\(composer.latinName) · \(composer.era)")
                            .font(.caption).foregroundStyle(GuideTheme.dim)
                    }
                }.padding(.vertical, 4)
            }
            .listRowBackground(GuideTheme.card)
        }.navigationTitle(l.t("作曲家", "Composers")).scrollContentBackground(.hidden).background(GuideTheme.paper)
    }
}

struct ComposerView: View {
    let composer: Composer
    let catalog: Catalog
    @Environment(\.l10n) private var l
    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 14) {
                    ComposerMark(composer: composer, size: 96)
                    Text(l.isEnglish ? l.name(composer) : composer.latinName)
                        .font(.system(.title2, design: .serif)).foregroundStyle(GuideTheme.text)
                    Text(l.era(composer)).font(.caption).foregroundStyle(GuideTheme.accent)
                    Text(l.biography(composer)).font(.body).foregroundStyle(GuideTheme.text).lineSpacing(6)
                }.padding(.vertical, 12)
            }.listRowBackground(Color.clear)
            Section(l.t("从这些作品开始", "Start with these")) {
                ForEach(catalog.works.filter { $0.composerID == composer.id }) { WorkLink(work: $0, catalog: catalog) }
            }
        }.navigationTitle(l.name(composer)).navigationBarTitleDisplayMode(.inline)
            .scrollContentBackground(.hidden).background(GuideTheme.paper)
    }
}
