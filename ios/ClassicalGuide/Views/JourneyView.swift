import SwiftUI

/// Home. Folded (cover screen): one column, portrait hero on top, listening path below.
/// Unfolded (inner screen, landscape): two panes split exactly at the vertical fold —
/// the next piece on the left, the listening path on the right. Nothing crosses the fold.
struct JourneyView: View {
    let catalog: Catalog
    @Environment(LearningStore.self) private var store
    @Environment(\.l10n) private var l
    @Environment(\.openURL) private var openURL
    @State private var isWide = false
    @State private var narrow = false
    @State private var expanded: Set<Int> = []
    @State private var touchedStages = false
    @State private var linkFailed = false

    private var listened: Set<String> { store.snapshot.listened }
    private var allDone: Bool { listened.count == catalog.works.count }
    private var nextWork: Work? { catalog.works.first { !listened.contains($0.id) } ?? catalog.works.first }
    private var openStages: Set<Int> {
        if touchedStages { return expanded }
        return nextWork.map { [$0.stageID] } ?? []
    }

    var body: some View {
        GeometryReader { geo in
            let wide = geo.size.width > geo.size.height && geo.size.width >= 540
            let insets = geo.safeAreaInsets
            // Measured inside the safe area, then extended to the full window so the
            // portrait can bleed to the edges while text keeps clear of system UI.
            let full = CGSize(width: geo.size.width + insets.leading + insets.trailing,
                              height: geo.size.height + insets.top + insets.bottom)
            Group {
                if wide { wideLayout(full, insets) } else { compactLayout(full, insets) }
            }
            .frame(width: full.width, height: full.height)
            .offset(x: -insets.leading, y: -insets.top)
            .onAppear { isWide = wide; narrow = !wide && geo.size.width < 420 }
            .onChange(of: geo.size) { _, value in narrow = !(value.width > value.height && value.width >= 540) && value.width < 420 }
            .onChange(of: wide) { _, value in isWide = value }

        }
        .background(GuideTheme.ink.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .toolbar(isWide ? .hidden : .visible, for: .tabBar)
        .alert(l.t("暂时无法打开音乐服务", "Couldn't open the music service"), isPresented: $linkFailed) {
            Button(l.t("好", "OK"), role: .cancel) {}
        } message: { Text(l.t("可以在音乐 App 中搜索：", "Try searching the Music app for: ") + (nextWork?.searchTerm ?? "")) }
    }

    // MARK: Layouts

    private func wideLayout(_ size: CGSize, _ insets: EdgeInsets) -> some View {
        let half = (size.width / 2).rounded()   // the fold sits at the centre of the window
        return HStack(spacing: 0) {
            // Left pane: the next piece.
            ZStack(alignment: .topLeading) {
                if let work = nextWork {
                    portrait(work, width: half, height: size.height * 0.78)
                    VStack(alignment: .leading, spacing: 0) {
                        Spacer(minLength: insets.top + 12)
                        heroText(work, titleSize: 32)
                        Spacer(minLength: 22).frame(maxHeight: 30)
                        heroButtons(work)
                    }
                    .padding(.leading, max(30, insets.leading + 14))
                    .padding(.trailing, 24)
                    .padding(.bottom, max(24, insets.bottom + 10))
                }
            }
            .frame(width: half, height: size.height, alignment: .topLeading)
            .background(GuideTheme.ink)
            .clipped()

            // Right pane: the path.
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    header(compact: false)
                    progressBlock.padding(.top, 12)
                    stageList.padding(.top, 14)
                    footerLinks.padding(.top, 22)
                }
                .padding(.leading, 24)
                .padding(.trailing, max(26, insets.trailing + 14))
                .padding(.top, insets.top + 14)
                .padding(.bottom, insets.bottom + 24)
            }
            .scrollIndicators(.hidden)
            .ignoresSafeArea()
            .frame(width: size.width - half, height: size.height)
            .background(GuideTheme.panel)
            .clipped()
        }
    }

    private func compactLayout(_ size: CGSize, _ insets: EdgeInsets) -> some View {
        let portraitHeight = min(size.width * 0.86, 440) + insets.top
        return ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 0) {
                    header(compact: true).padding(.top, insets.top + 8)
                    Spacer(minLength: 96)
                    if let work = nextWork { heroText(work, titleSize: 28) }
                }
                .padding(.leading, insets.leading + 24).padding(.trailing, insets.trailing + 20)
                .frame(width: size.width, alignment: .leading)
                .frame(minHeight: portraitHeight + 4, alignment: .top)
                .background(alignment: .top) {
                    if let work = nextWork { portrait(work, width: size.width, height: portraitHeight) }
                }
                if let work = nextWork { heroButtons(work).padding(.leading, insets.leading + 24).padding(.trailing, insets.trailing + 20).padding(.top, 22) }
                VStack(alignment: .leading, spacing: 0) {
                    Text(l.t("聆听路线", "Listening path"))
                        .font(GuideTheme.display(19, l, weight: .bold, relativeTo: .title3)).foregroundStyle(GuideTheme.text)
                        .accessibilityAddTraits(.isHeader)
                    progressBlock.padding(.top, 8)
                    stageList.padding(.top, 12)
                    footerLinks.padding(.top, 22)
                }
                .padding(.leading, insets.leading + 22).padding(.trailing, insets.trailing + 20).padding(.top, 32)
            }
            .padding(.bottom, insets.bottom + 20)
        }
        .scrollIndicators(.hidden)
        .ignoresSafeArea()
    }

    // MARK: Pieces

    private func portrait(_ work: Work, width: CGFloat, height: CGFloat) -> some View {
        Image("hero-\(work.composerID)")
            .resizable().scaledToFill()
            .frame(width: width, height: height, alignment: .top)
            .clipped()
            .overlay {
                LinearGradient(stops: [.init(color: GuideTheme.ink.opacity(0), location: 0.42),
                                       .init(color: GuideTheme.ink.opacity(0.74), location: 0.72),
                                       .init(color: GuideTheme.ink, location: 1)],
                               startPoint: .top, endPoint: .bottom)
            }
            .overlay(alignment: .top) {
                LinearGradient(colors: [GuideTheme.ink.opacity(0.55), GuideTheme.ink.opacity(0)], startPoint: .top, endPoint: .bottom)
                    .frame(height: 120)
            }
            .accessibilityHidden(true)
    }

    private func header(compact: Bool) -> some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Overture")
                    .font(.system(size: compact ? 24 : 26, weight: .semibold, design: .serif))
                    .foregroundStyle(GuideTheme.text)
                    .accessibilityAddTraits(.isHeader)
                Text(l.t("听更长的音乐", "Time for longer music"))
                    .font(.caption).foregroundStyle(GuideTheme.dim)
            }
            .shadow(color: .black.opacity(compact ? 0.45 : 0), radius: 8, y: 1)
            Spacer(minLength: 8)
            LanguageToggle()
            NavigationLink { LibraryView(catalog: catalog) } label: { GlassIcon(systemName: "magnifyingglass") }
                .buttonStyle(.plain)
                .accessibilityLabel(l.t("曲库与搜索", "Library and search")).accessibilityIdentifier("openLibrary")
            if isWide {
                NavigationLink { CollectionView(catalog: catalog) } label: { GlassIcon(systemName: "bookmark") }
                    .buttonStyle(.plain)
                    .accessibilityLabel(l.t("我的聆听", "My listening")).accessibilityIdentifier("openCollection")
            }
            NavigationLink { SettingsView() } label: { GlassIcon(systemName: "gearshape") }
                .buttonStyle(.plain)
                .accessibilityLabel(l.t("设置", "Settings")).accessibilityIdentifier("openSettings")
        }
    }

    private func eyebrow(for work: Work) -> String {
        if allDone { return l.t("全部听完了 · 再听一遍", "All done · Listen again") }
        let stageWorks = catalog.works.filter { $0.stageID == work.stageID }
        let index = (stageWorks.firstIndex(of: work) ?? 0) + 1
        if listened.isEmpty {
            return l.t("从这里开始 · 第 \(work.stageID) 站第 \(index) 首", "Start here · Stage \(work.stageID), piece \(index)")
        }
        return l.t("接着听 · 第 \(work.stageID) 站第 \(index) 首", "Up next · Stage \(work.stageID), piece \(index)")
    }

    private func heroText(_ work: Work, titleSize: CGFloat) -> some View {
        let composer = catalog.composer(for: work)
        return VStack(alignment: .leading, spacing: 0) {
            NavigationLink { WorkDetailView(work: work, catalog: catalog) } label: {
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 6) {
                        Text(eyebrow(for: work))
                        Image(systemName: "chevron.right").font(.caption2.weight(.semibold))
                    }
                    .font(.footnote).foregroundStyle(GuideTheme.dim)
                    Text(l.title(work))
                        .font(GuideTheme.display(titleSize, l, weight: .bold, relativeTo: .largeTitle))
                        .foregroundStyle(GuideTheme.text)
                        .lineLimit(2).minimumScaleFactor(0.75)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 8)
                    Text(l.fullTitle(work))
                        .font(.system(size: 15, design: .serif)).foregroundStyle(GuideTheme.dim)
                        .lineLimit(2).padding(.top, 4)
                    (Text(l.name(composer)).foregroundColor(GuideTheme.text)
                     + Text("  ·  \(l.minutes(work.minutes))  ·  \(l.summary(work))").foregroundColor(GuideTheme.dim))
                        .font(.subheadline).lineLimit(2).padding(.top, 10)
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("nextWork")

            Rectangle().fill(GuideTheme.line).frame(height: 1).padding(.top, 12)
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(l.t("推荐版本", "Recommended")).font(.footnote).foregroundStyle(GuideTheme.dim)
                Text(l.recommendation(work).replacingOccurrences(of: " / ", with: " · "))
                    .font(.system(size: 15, design: .serif)).foregroundStyle(GuideTheme.text).lineLimit(2)
            }
            .padding(.top, 11)
            .accessibilityElement(children: .combine)
        }
    }

    private func heroButtons(_ work: Work) -> some View {
        let done = listened.contains(work.id)
        let music = Button {
            guard let url = work.musicURL else { linkFailed = true; return }
            openURL(url) { accepted in if !accepted { linkFailed = true } }
        } label: {
            HStack(spacing: 7) {
                Text(l.t("在 Apple Music 搜索", "Find on Apple Music"))
                Image(systemName: "arrow.up.right").font(.footnote.weight(.bold))
            }
            .font(.subheadline.weight(.semibold)).foregroundStyle(GuideTheme.ink)
            .padding(.horizontal, 20).frame(minHeight: 46)
            .background(GuideTheme.accent, in: Capsule())
        }
        .buttonStyle(.plain).accessibilityIdentifier("heroMusic")
        let mark = Button { store.toggleListened(work.id) } label: {
            HStack(spacing: 7) {
                Image(systemName: done ? "checkmark.circle.fill" : "checkmark").font(.footnote.weight(.semibold))
                Text(done ? l.t("已听过", "Listened") : l.t("标为已听", "Mark as listened"))
            }
            .font(.subheadline.weight(.medium)).foregroundStyle(GuideTheme.text)
            .padding(.horizontal, 18).frame(minHeight: 46)
            .background(.white.opacity(0.10), in: Capsule())
            .overlay(Capsule().stroke(.white.opacity(0.18), lineWidth: 0.5))
        }
        .buttonStyle(.plain).accessibilityIdentifier("heroListened")
        return ViewThatFits(in: .horizontal) {
            HStack(spacing: 10) { music; mark }.fixedSize()
            VStack(alignment: .leading, spacing: 10) { music; mark }
        }
        .lineLimit(1)
    }

    private var progressBlock: some View {
        let total = catalog.works.count, count = listened.count
        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(l.t("\(total) 首经典，从零开始，循序渐进", "\(total) classics, one step at a time"))
                    .font(.footnote).foregroundStyle(GuideTheme.dim).lineLimit(1)
                Spacer(minLength: 8)
                Group {
                    if l.isEnglish {
                        Text("\(count)").font(.system(size: 17, weight: .semibold, design: .serif)).foregroundColor(GuideTheme.text)
                        + Text(" of \(total) listened").font(.footnote).foregroundColor(GuideTheme.dim)
                    } else {
                        Text("已听 ").font(.footnote).foregroundColor(GuideTheme.dim)
                        + Text("\(count)").font(.system(size: 17, weight: .semibold, design: .serif)).foregroundColor(GuideTheme.text)
                        + Text(" / \(total)").font(.footnote).foregroundColor(GuideTheme.dim)
                    }
                }
                .monospacedDigit()
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(l.t("已听过 \(count) 首，共 \(total) 首", "\(count) of \(total) listened"))
            .accessibilityIdentifier("progressSummary")
            SegmentedProgress(stages: catalog.stages.map { stage in
                let works = catalog.works(in: stage)
                return (works.count, works.filter { listened.contains($0.id) }.count)
            })
            .accessibilityHidden(true)
        }
    }

    private var stageList: some View {
        VStack(spacing: 0) {
            ForEach(catalog.stages) { stage in
                let works = catalog.works(in: stage)
                let isOpen = openStages.contains(stage.id)
                Button {
                    if !touchedStages { expanded = openStages; touchedStages = true }
                    withAnimation(.snappy(duration: 0.25)) {
                        if expanded.contains(stage.id) { expanded.remove(stage.id) } else { expanded.insert(stage.id) }
                    }
                } label: {
                    StageRow(stage: stage, works: works, catalog: catalog,
                             isCurrent: stage.id == nextWork?.stageID && !allDone, isOpen: isOpen, showFaces: !narrow)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("stage-\(stage.id)")
                if isOpen {
                    VStack(spacing: 0) {
                        ForEach(works) { work in
                            NavigationLink { WorkDetailView(work: work, catalog: catalog) } label: {
                                StageWorkRow(work: work, catalog: catalog, isNext: work.id == nextWork?.id && !allDone)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.bottom, 6)
                    .transition(.opacity)
                }
            }
            Rectangle().fill(GuideTheme.line).frame(height: 1)
        }
    }

    private var footerLinks: some View {
        VStack(alignment: .leading, spacing: 18) {
            NavigationLink { ListeningGuideView() } label: {
                HStack(spacing: 14) {
                    Image(systemName: "book.closed").font(.title3).foregroundStyle(GuideTheme.accent)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(l.t("不懂乐理，也能开始", "No theory needed to begin")).font(.headline).foregroundStyle(GuideTheme.text)
                        Text(l.t("聆听建议与速度术语", "Listening tips and tempo terms")).font(.subheadline).foregroundStyle(GuideTheme.dim)
                    }
                    Spacer()
                    Image(systemName: "chevron.right").font(.caption).foregroundStyle(GuideTheme.faint)
                }
                .padding(18)
                .background(.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(GuideTheme.line, lineWidth: 1))
            }
            .buttonStyle(.plain).accessibilityIdentifier("openGuide")
            Text(l.t("不用急着听懂。\n先找到让你想再听一遍的声音。", "No need to understand it all at once.\nFirst, find a sound you want to hear again."))
                .font(GuideTheme.display(15, l, weight: .regular, relativeTo: .body)).foregroundStyle(GuideTheme.dim).lineSpacing(5)
                .frame(maxWidth: .infinity).multilineTextAlignment(.center).padding(.vertical, 8)
        }
    }
}

/// Five segments, one per stage, sized by how many pieces each stage holds.
struct SegmentedProgress: View {
    let stages: [(total: Int, done: Int)]
    var body: some View {
        GeometryReader { geo in
            let gap: CGFloat = 4
            let all = max(1, stages.reduce(0) { $0 + $1.total })
            let usable = geo.size.width - gap * CGFloat(max(0, stages.count - 1))
            HStack(spacing: gap) {
                ForEach(Array(stages.enumerated()), id: \.offset) { _, s in
                    let w = usable * CGFloat(s.total) / CGFloat(all)
                    Capsule().fill(GuideTheme.text.opacity(0.14))
                        .overlay(alignment: .leading) {
                            Capsule().fill(GuideTheme.accent)
                                .frame(width: s.total == 0 ? 0 : w * CGFloat(s.done) / CGFloat(s.total))
                        }
                        .frame(width: w)
                }
            }
        }
        .frame(height: 4)
    }
}

struct StageRow: View {
    let stage: LearningStage
    let works: [Work]
    let catalog: Catalog
    let isCurrent: Bool
    let isOpen: Bool
    var showFaces = true
    @Environment(LearningStore.self) private var store
    @Environment(\.l10n) private var l
    private var count: Int { works.filter { store.snapshot.listened.contains($0.id) }.count }
    private var complete: Bool { count == works.count }
    private var faces: [Composer] {
        var seen = Set<String>(), result: [Composer] = []
        for w in works where !seen.contains(w.composerID) {
            seen.insert(w.composerID)
            if let c = catalog.composer(for: w) { result.append(c) }
            if result.count == 3 { break }
        }
        return result
    }
    var body: some View {
        HStack(spacing: 14) {
            Text("\(stage.id)")
                .font(.system(size: 24, weight: .semibold, design: .serif))
                .foregroundStyle(isCurrent ? GuideTheme.accent : GuideTheme.faint)
                .frame(width: 22)
            VStack(alignment: .leading, spacing: 2) {
                Text(l.title(stage))
                    .font(GuideTheme.display(16.5, l, weight: .bold, relativeTo: .headline))
                    .lineLimit(1).minimumScaleFactor(0.85)
                    .foregroundStyle(complete && !isCurrent ? GuideTheme.dim : GuideTheme.text)
                Text(l.subtitle(stage)).font(.caption).foregroundStyle(GuideTheme.dim).lineLimit(1)
            }
            Spacer(minLength: 6)
            if !isOpen && showFaces {
                HStack(spacing: -7) { ForEach(faces) { PortraitDot(composer: $0) } }
            }
            Group {
                if complete {
                    Label("\(works.count)", systemImage: "checkmark").labelStyle(CompactCheck())
                } else {
                    Text("\(count) / \(works.count)").foregroundStyle(GuideTheme.dim)
                }
            }
            .font(.footnote.monospacedDigit())
            .frame(minWidth: 34, alignment: .trailing)
        }
        .padding(.vertical, 10)
        .frame(minHeight: 56)
        .overlay(alignment: .top) { Rectangle().fill(GuideTheme.line).frame(height: 1) }
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(l.t("第 \(stage.id) 站", "Stage \(stage.id)")) \(l.title(stage))，\(l.t("已听 \(count) / \(works.count)", "\(count) of \(works.count) listened"))")
        .accessibilityAddTraits(.isButton)
        .accessibilityValue(isOpen ? l.t("已展开", "Expanded") : l.t("已收起", "Collapsed"))
    }
}

private struct CompactCheck: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 4) {
            configuration.icon.foregroundStyle(GuideTheme.accent)
            configuration.title.foregroundStyle(GuideTheme.dim)
        }
    }
}

struct StageWorkRow: View {
    let work: Work
    let catalog: Catalog
    let isNext: Bool
    @Environment(LearningStore.self) private var store
    @Environment(\.l10n) private var l
    var body: some View {
        let done = store.snapshot.listened.contains(work.id)
        HStack(spacing: 12) {
            ComposerMark(composer: catalog.composer(for: work), size: 36)
            VStack(alignment: .leading, spacing: 2) {
                Text(l.title(work))
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(done ? GuideTheme.dim : GuideTheme.text).lineLimit(1)
                Text("\(l.name(catalog.composer(for: work))) · \(l.recommendation(work))")
                    .font(.caption).foregroundStyle(GuideTheme.dim).lineLimit(1)
            }
            Spacer(minLength: 6)
            if done {
                Image(systemName: "checkmark").font(.caption.weight(.semibold)).foregroundStyle(GuideTheme.accent)
            } else if isNext {
                Text(l.t("下一首", "Up next")).font(.caption.weight(.semibold)).foregroundStyle(GuideTheme.accent)
            } else {
                Text("\(work.minutes) min").font(.caption.monospacedDigit()).foregroundStyle(GuideTheme.dim)
            }
        }
        .padding(.leading, 36).padding(.vertical, 7)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}
