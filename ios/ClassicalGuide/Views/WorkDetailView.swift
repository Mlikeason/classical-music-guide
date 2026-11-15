import SwiftUI

struct WorkDetailView: View {
    let work: Work
    let catalog: Catalog
    @Environment(LearningStore.self) private var store
    @Environment(\.l10n) private var l
    @Environment(\.openURL) private var openURL
    @State private var editingNote = false
    @State private var linkFailed = false
    private var composer: Composer? { catalog.composer(for: work) }
    private var listened: Bool { store.snapshot.listened.contains(work.id) }
    private var favorite: Bool { store.snapshot.favorites.contains(work.id) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(alignment: .top) {
                        ComposerMark(composer: composer, size: 84)
                        Spacer()
                        Text("\(l.minutes(work.minutes))\n\(l.genre(work))")
                            .font(.caption).foregroundStyle(GuideTheme.dim).multilineTextAlignment(.trailing).lineSpacing(5)
                    }
                    Text(l.title(work)).font(GuideTheme.display(32, l, weight: .bold, relativeTo: .largeTitle))
                        .foregroundStyle(GuideTheme.text).fixedSize(horizontal: false, vertical: true)
                    Text(l.fullTitle(work)).font(.system(.subheadline, design: .serif)).foregroundStyle(GuideTheme.dim)
                    Text(l.summary(work)).font(.body).foregroundStyle(GuideTheme.text).lineSpacing(5)
                }
                VStack(spacing: 12) {
                    Button {
                        guard let url = work.musicURL else { linkFailed = true; return }
                        openURL(url) { accepted in if !accepted { linkFailed = true } }
                    } label: {
                        HStack(spacing: 8) {
                            Text(l.t("在 Apple Music 搜索", "Find on Apple Music"))
                            Image(systemName: "arrow.up.right").font(.footnote.weight(.bold))
                        }
                        .font(.headline).foregroundStyle(GuideTheme.ink).frame(maxWidth: .infinity).frame(minHeight: 50)
                        .background(GuideTheme.accent, in: Capsule())
                    }.buttonStyle(.plain)
                    Text(l.t("将在音乐 App 或浏览器中打开。播放条件与曲目供应以当地音乐服务为准。",
                             "Opens in the Music app or your browser. Playback and availability depend on your local music service."))
                        .font(.caption).foregroundStyle(GuideTheme.dim).frame(maxWidth: .infinity, alignment: .leading)
                    Button { store.toggleListened(work.id) } label: {
                        Label(listened ? l.t("已听过 · 点击撤销", "Listened · Tap to undo") : l.t("标记为已听过", "Mark as listened"),
                              systemImage: listened ? "checkmark.circle.fill" : "checkmark.circle")
                            .font(.subheadline.weight(.medium)).foregroundStyle(GuideTheme.text)
                            .frame(maxWidth: .infinity).frame(minHeight: 46)
                            .background(.white.opacity(0.08), in: Capsule())
                            .overlay(Capsule().stroke(.white.opacity(0.16), lineWidth: 0.5))
                    }.buttonStyle(.plain).accessibilityIdentifier("toggleListened")
                }
                VStack(alignment: .leading, spacing: 20) {
                    SectionEyebrow(title: l.t("这一首，听什么", "What to listen for"))
                    ForEach(Array(l.guide(work).enumerated()), id: \.offset) { index, item in
                        HStack(alignment: .top, spacing: 14) {
                            Text(String(format: "%02d", index + 1)).font(.system(.title3, design: .serif)).foregroundStyle(GuideTheme.accent)
                            Text(item).font(.body).foregroundStyle(GuideTheme.text).lineSpacing(5).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .padding(22).frame(maxWidth: .infinity, alignment: .leading)
                .background(GuideTheme.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(GuideTheme.line, lineWidth: 1))
                if let composer {
                    NavigationLink { ComposerView(composer: composer, catalog: catalog) } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 6) {
                                SectionEyebrow(title: l.t("认识作曲家", "About the composer"))
                                Text(l.isEnglish ? l.name(composer) : "\(composer.name) · \(composer.latinName)")
                                    .font(.headline).foregroundStyle(GuideTheme.text)
                            }
                            Spacer()
                            Image(systemName: "chevron.right").foregroundStyle(GuideTheme.faint)
                        }
                    }.buttonStyle(.plain)
                }
                VStack(alignment: .leading, spacing: 12) {
                    SectionEyebrow(title: l.t("版本探索", "Recordings to explore"))
                    Text(l.recommendation(work)).font(.system(.headline, design: .serif)).foregroundStyle(GuideTheme.text)
                    Text(l.performerNote(work)).font(.subheadline).foregroundStyle(GuideTheme.dim).lineSpacing(4)
                    Text(l.t("以上是寻找录音的起点；搜索结果不会固定到某一张专辑，时长也会因演绎而异。",
                             "These are starting points for finding a recording. Search results aren't tied to one album, and timings vary between performances."))
                        .font(.caption).foregroundStyle(GuideTheme.dim)
                }
                Rectangle().fill(GuideTheme.line).frame(height: 1)
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text(l.t("我的聆听笔记", "My listening notes")).font(.headline).foregroundStyle(GuideTheme.text)
                        Spacer()
                        Button(store.snapshot.notes[work.id] == nil ? l.t("写笔记", "Add note") : l.t("编辑", "Edit")) { editingNote = true }
                            .accessibilityIdentifier("editNote")
                    }
                    Text(store.snapshot.notes[work.id] ?? l.t("哪个瞬间让你停下来？留下一个意象、一种情绪，或下次想再听的片段。",
                                                              "Which moment made you stop? Note an image, a feeling, or a passage you want to hear again."))
                        .font(.body).foregroundStyle(store.snapshot.notes[work.id] == nil ? GuideTheme.dim : GuideTheme.text)
                        .lineSpacing(5).textSelection(.enabled)
                    if let date = store.snapshot.completedAt[work.id] {
                        Text(l.t("已听记录：", "Listened on ") + date.formatted(Date.FormatStyle(date: .abbreviated, time: .omitted).locale(l.locale)))
                            .font(.caption).foregroundStyle(GuideTheme.dim)
                    }
                }
            }.padding(24).frame(maxWidth: 720).frame(maxWidth: .infinity)
        }.background(GuideTheme.paper)
            .navigationTitle(composer.map { l.name($0) } ?? l.t("作品导览", "Piece"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button { store.toggleFavorite(work.id) } label: { Image(systemName: favorite ? "bookmark.fill" : "bookmark") }
                        .accessibilityLabel(favorite ? l.t("取消收藏", "Remove from saved") : l.t("收藏作品", "Save piece"))
                        .accessibilityIdentifier("toggleFavorite")
                    ShareLink(item: "\(l.title(work)) — \(l.name(composer))\n\(l.summary(work))\n\(work.musicURL?.absoluteString ?? "https://zhuhong.me")")
                        .accessibilityLabel(l.t("分享作品", "Share piece"))
                }
            }
            .onAppear { store.open(work.id) }
            .sheet(isPresented: $editingNote) { NoteEditor(work: work).environment(\.l10n, l) }
            .alert(l.t("暂时无法打开音乐服务", "Couldn't open the music service"), isPresented: $linkFailed) {
                Button(l.t("好", "OK"), role: .cancel) {}
            } message: { Text(l.t("可以在音乐 App 中搜索：", "Try searching the Music app for: ") + work.searchTerm) }
    }
}

struct NoteEditor: View {
    let work: Work
    @Environment(LearningStore.self) private var store
    @Environment(\.l10n) private var l
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @State private var original = ""
    @State private var discard = false
    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 12) {
                Text(l.title(work)).font(.headline).foregroundStyle(GuideTheme.text)
                Text(l.t("记下你听见的细节，或此刻的感受。", "Write down a detail you heard, or how it made you feel.")).font(.subheadline).foregroundStyle(GuideTheme.dim)
                TextEditor(text: $text).font(.body).accessibilityLabel(l.t("聆听笔记内容", "Note text"))
                    .accessibilityIdentifier("noteText").scrollContentBackground(.hidden)
                    .padding(10).background(GuideTheme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                Text(l.t("\(text.count) / 10000 字 · 仅保存在本机", "\(text.count) / 10,000 characters · Saved on this device only"))
                    .font(.caption).foregroundStyle(GuideTheme.dim)
            }.padding(20).background(GuideTheme.paper)
                .navigationTitle(l.t("聆听笔记", "Listening Note")).navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button(l.t("取消", "Cancel")) { if text != original { discard = true } else { dismiss() } } }
                    ToolbarItem(placement: .confirmationAction) {
                        Button(l.t("保存", "Save")) { store.setNote(text, for: work.id); if !store.needsRecovery { dismiss() } }
                            .disabled(text.count > 10_000).accessibilityIdentifier("saveNote")
                    }
                }
                .confirmationDialog(l.t("放弃这次修改？", "Discard your changes?"), isPresented: $discard, titleVisibility: .visible) {
                    Button(l.t("放弃修改", "Discard changes"), role: .destructive) { dismiss() }
                }
        }
        .interactiveDismissDisabled(text != original)
        .onAppear { text = store.snapshot.notes[work.id] ?? ""; original = text }
    }
}
