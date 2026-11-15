import SwiftUI
import UniformTypeIdentifiers

struct LearningBackupDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var data: Data
    init(data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else { throw BackupError.invalid }
        self.data = data
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: data) }
}

struct SettingsView: View {
    @Environment(LearningStore.self) private var store
    @Environment(\.l10n) private var l
    @AppStorage(AppLanguage.storageKey) private var language = AppLanguage.system
    @State private var exportDocument = LearningBackupDocument(data: Data())
    @State private var exporting = false
    @State private var importing = false
    @State private var confirmingReset = false
    @State private var message: String?
    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Overture").font(.system(.title, design: .serif, weight: .semibold)).foregroundStyle(GuideTheme.text)
                    Text(l.t("给每一次聆听，一个新的起点。", "A fresh start for every listen.")).font(.subheadline).foregroundStyle(GuideTheme.dim)
                    Text("\(l.t("版本", "Version")) \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0") · Zhu Hong")
                        .font(.caption).foregroundStyle(GuideTheme.dim)
                }.padding(.vertical, 8)
            }.listRowBackground(Color.clear)
            Section {
                Picker(l.t("界面语言", "Language"), selection: $language) {
                    Text(l.t("跟随系统", "Follow system")).tag(AppLanguage.system)
                    Text("中文").tag(AppLanguage.zh)
                    Text("English").tag(AppLanguage.en)
                }
                .pickerStyle(.inline).labelsHidden()
                .accessibilityIdentifier("languagePicker")
            } header: { Text(l.t("语言 · Language", "Language · 语言")) } footer: {
                Text(l.t("切换后立即生效，包括曲目介绍与聆听指引。主屏幕上的 中 / EN 也可随时切换。",
                         "Changes apply instantly, including piece descriptions and listening guides. You can also switch with 中 / EN on the home screen."))
            }
            .listRowBackground(GuideTheme.card)
            Section {
                if store.needsRecovery {
                    Label(l.t("记录需要恢复。原始数据仍保留，可先导出。", "Your history needs recovery. The original data is kept; you can export it first."), systemImage: "exclamationmark.triangle").foregroundStyle(.orange)
                }
                Button {
                    do { exportDocument = LearningBackupDocument(data: try store.exportData()); exporting = true }
                    catch { message = error.localizedDescription }
                } label: { Label(l.t("导出学习记录", "Export listening history"), systemImage: "square.and.arrow.up") }
                Button { importing = true } label: { Label(l.t("导入备份", "Import backup"), systemImage: "square.and.arrow.down") }
                Button(role: .destructive) { confirmingReset = true } label: { Label(l.t("清除本机学习记录", "Clear history on this device"), systemImage: "trash") }
            } header: { Text(l.t("学习记录", "Listening history")) } footer: {
                Text(l.t("收藏、已听与笔记保存在本机。换机或卸载前请导出备份；导入会合并记录，并保留本机已有的同曲笔记。App 不提供账号或云同步。",
                         "Saved pieces, listening history and notes stay on this device. Export a backup before changing phones or deleting the app. Importing merges records and keeps any note already on this device for the same piece. There are no accounts or cloud sync."))
            }
            .listRowBackground(GuideTheme.card)
            Section(l.t("关于与支持", "About and support")) {
                Link(destination: URL(string: "https://zhuhong.me/classical-guide/privacy/")!) { Label(l.t("隐私政策", "Privacy policy"), systemImage: "hand.raised") }
                Link(destination: URL(string: "mailto:zivzhu@gmail.com?subject=Classical%20Guide%20Support")!) { Label(l.t("联系开发者", "Contact the developer"), systemImage: "envelope") }
                Link(destination: URL(string: "https://zhuhong.me/classical-guide/")!) { Label(l.t("支持与帮助", "Support and help"), systemImage: "globe") }
                Link(destination: URL(string: "https://zhuhong.me/classical-guide/credits/")!) { Label(l.t("内容与版权说明", "Content and credits"), systemImage: "text.book.closed") }
            }
            .listRowBackground(GuideTheme.card)
        }.navigationTitle(l.t("设置", "Settings")).navigationBarTitleDisplayMode(.inline)
            .scrollContentBackground(.hidden).background(GuideTheme.paper)
            .fileExporter(isPresented: $exporting, document: exportDocument, contentType: .json, defaultFilename: l.t("Overture-学习备份", "Overture-backup")) { result in
                if case .failure(let error) = result { message = error.localizedDescription }
            }
            .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
                do {
                    let url = try result.get()
                    let access = url.startAccessingSecurityScopedResource()
                    defer { if access { url.stopAccessingSecurityScopedResource() } }
                    if let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize, size > 2_000_000 { throw BackupError.oversized }
                    try store.importData(Data(contentsOf: url, options: .mappedIfSafe))
                    message = l.t("备份已合并，学习记录已恢复。", "Backup merged. Your listening history is restored.")
                } catch { message = error.localizedDescription }
            }
            .confirmationDialog(l.t("清除全部收藏、已听记录和笔记？此操作无法撤销。", "Clear all saved pieces, listening history and notes? This can't be undone."), isPresented: $confirmingReset, titleVisibility: .visible) {
                Button(l.t("清除全部记录", "Clear everything"), role: .destructive) { store.reset() }
                Button(l.t("取消", "Cancel"), role: .cancel) {}
            }
            .alert(l.t("学习备份", "Backup"), isPresented: Binding(get: { message != nil }, set: { if !$0 { message = nil } })) {
                Button(l.t("好", "OK"), role: .cancel) { message = nil }
            } message: { Text(message ?? "") }
    }
}
