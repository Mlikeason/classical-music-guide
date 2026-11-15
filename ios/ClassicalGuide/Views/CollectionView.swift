import SwiftUI

enum CollectionSection: String, CaseIterable, Identifiable {
    case favorites = "收藏", listened = "已听", notes = "笔记"
    var id: String { rawValue }
    func label(_ l: L10n) -> String {
        switch self {
        case .favorites: return l.t("收藏", "Saved")
        case .listened: return l.t("已听", "Listened")
        case .notes: return l.t("笔记", "Notes")
        }
    }
}

struct CollectionView: View {
    let catalog: Catalog
    @Environment(LearningStore.self) private var store
    @Environment(\.l10n) private var l
    @State private var section = CollectionSection.favorites
    private var works: [Work] {
        catalog.works.filter { work in
            switch section {
            case .favorites: return store.snapshot.favorites.contains(work.id)
            case .listened: return store.snapshot.listened.contains(work.id)
            case .notes: return store.snapshot.notes[work.id] != nil
            }
        }
    }
    var body: some View {
        List {
            Section {
                HStack(spacing: 0) {
                    stat(store.snapshot.listened.count, title: l.t("已听作品", "Listened"))
                    stat(store.snapshot.favorites.count, title: l.t("心动收藏", "Saved"))
                    stat(store.snapshot.notes.count, title: l.t("聆听笔记", "Notes"))
                }.padding(.vertical, 16)
                SegmentedProgress(stages: catalog.stages.map { stage in
                    let works = catalog.works(in: stage)
                    return (works.count, works.filter { store.snapshot.listened.contains($0.id) }.count)
                })
                .accessibilityElement()
                .accessibilityLabel(l.t("已听过 \(store.snapshot.listened.count) 首，共 \(catalog.works.count) 首",
                                        "\(store.snapshot.listened.count) of \(catalog.works.count) listened"))
                Text(l.t("每一次认真聆听，都算数。", "Every attentive listen counts.")).font(.subheadline).foregroundStyle(GuideTheme.dim).padding(.vertical, 8)
            }.listRowBackground(Color.clear).listRowSeparator(.hidden)
            if let id = store.snapshot.lastOpenedID, let work = catalog.works.first(where: { $0.id == id }) {
                Section(l.t("最近浏览", "Recently viewed")) { WorkLink(work: work, catalog: catalog) }
            }
            Section {
                Picker(l.t("我的记录", "My records"), selection: $section) {
                    ForEach(CollectionSection.allCases) { Text($0.label(l)).tag($0) }
                }.pickerStyle(.segmented).listRowBackground(Color.clear)
                if works.isEmpty {
                    ContentUnavailableView {
                        Label(emptyTitle, systemImage: section == .notes ? "square.and.pencil" : "bookmark")
                    } description: { Text(l.t("打开一首作品，收藏、标记已听或写下感受，记录就会出现在这里。",
                                              "Open a piece to save it, mark it as listened or write a note, and it will appear here.")) }
                        .listRowBackground(Color.clear)
                } else {
                    ForEach(works) { work in
                        NavigationLink { WorkDetailView(work: work, catalog: catalog) } label: {
                            VStack(alignment: .leading, spacing: 8) {
                                WorkRow(work: work, catalog: catalog)
                                if section == .notes, let note = store.snapshot.notes[work.id] {
                                    Text(note).font(.subheadline).foregroundStyle(GuideTheme.dim).lineLimit(3).padding(.bottom, 8)
                                }
                            }
                        }
                        .listRowBackground(GuideTheme.card)
                    }
                }
            }
        }
        .navigationTitle(l.t("我的聆听", "My Listening"))
        .scrollContentBackground(.hidden).background(GuideTheme.paper)
        .toolbar { ToolbarItem(placement: .topBarTrailing) {
            NavigationLink { SettingsView() } label: { Image(systemName: "gearshape").accessibilityLabel(l.t("设置", "Settings")) }
        } }
    }
    private var emptyTitle: String {
        switch section {
        case .favorites: return l.t("收藏下一次想听的作品", "Save pieces for next time")
        case .listened: return l.t("从第一首开始", "Start with the first piece")
        case .notes: return l.t("为听见的声音留个位置", "Make room for what you hear")
        }
    }
    private func stat(_ value: Int, title: String) -> some View {
        VStack(spacing: 8) {
            Text(value.formatted()).font(.system(.largeTitle, design: .serif)).foregroundStyle(GuideTheme.accent)
            Text(title).font(.caption).foregroundStyle(GuideTheme.dim)
        }.frame(maxWidth: .infinity).accessibilityElement(children: .combine)
    }
}
