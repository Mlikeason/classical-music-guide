import SwiftUI

/// The language the user picked in Settings. `system` follows the device language.
enum AppLanguage: String, CaseIterable, Identifiable, Sendable {
    case system, zh, en
    static let storageKey = "appLanguage"
    var id: String { rawValue }
    var resolved: Lang {
        switch self {
        case .zh: return .zh
        case .en: return .en
        case .system:
            let first = Locale.preferredLanguages.first ?? "zh-Hans"
            return first.hasPrefix("zh") ? .zh : .en
        }
    }
}

enum Lang: Sendable { case zh, en }

/// English text for catalog content. The Chinese source of truth stays in catalog.json.
struct EnglishCatalog: Decodable, Sendable {
    struct Stage: Decodable, Sendable { let title: String; let subtitle: String }
    struct Person: Decodable, Sendable { let name: String; let era: String; let biography: String }
    struct Piece: Decodable, Sendable {
        let title: String; let fullTitle: String; let summary: String; let recommendation: String
        let performerNote: String; let genre: String; let listeningGuide: [String]
    }
    let stages: [String: Stage]
    let composers: [String: Person]
    let works: [String: Piece]

    static let shared: EnglishCatalog = load()
    static func load(bundle: Bundle = .main) -> EnglishCatalog {
        guard let url = bundle.url(forResource: "catalog-en", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let value = try? JSONDecoder().decode(EnglishCatalog.self, from: data) else {
            return EnglishCatalog(stages: [:], composers: [:], works: [:])
        }
        return value
    }
}

/// Everything a view needs to show text in the current language. Switching the
/// language replaces this value in the environment, so every view updates at once.
struct L10n: Sendable {
    var lang: Lang
    var english: EnglishCatalog = .shared
    var isEnglish: Bool { lang == .en }
    func t(_ zh: String, _ en: String) -> String { lang == .zh ? zh : en }
    var locale: Locale { Locale(identifier: lang == .zh ? "zh-Hans" : "en") }

    // Catalog
    func title(_ w: Work) -> String { isEnglish ? english.works[w.id]?.title ?? w.subtitle : w.title }
    /// The standard full title (always Latin script), shown under the title.
    func fullTitle(_ w: Work) -> String { english.works[w.id]?.fullTitle ?? w.subtitle }
    func summary(_ w: Work) -> String { isEnglish ? english.works[w.id]?.summary ?? w.summary : w.summary }
    func recommendation(_ w: Work) -> String { isEnglish ? english.works[w.id]?.recommendation ?? w.recommendation : w.recommendation }
    func performerNote(_ w: Work) -> String { isEnglish ? english.works[w.id]?.performerNote ?? w.performerNote : w.performerNote }
    func genre(_ w: Work) -> String { isEnglish ? english.works[w.id]?.genre ?? w.genre : w.genre }
    func guide(_ w: Work) -> [String] { isEnglish ? english.works[w.id]?.listeningGuide ?? w.listeningGuide : w.listeningGuide }
    func name(_ c: Composer?) -> String {
        guard let c else { return "" }
        return isEnglish ? english.composers[c.id]?.name ?? c.latinName : c.name
    }
    func era(_ c: Composer) -> String { isEnglish ? english.composers[c.id]?.era ?? c.era : c.era }
    func biography(_ c: Composer) -> String { isEnglish ? english.composers[c.id]?.biography ?? c.biography : c.biography }
    func title(_ s: LearningStage) -> String { isEnglish ? english.stages[String(s.id)]?.title ?? s.title : s.title }
    func subtitle(_ s: LearningStage) -> String { isEnglish ? english.stages[String(s.id)]?.subtitle ?? s.subtitle : s.subtitle }

    func minutes(_ m: Int) -> String { isEnglish ? "\(m) min" : "约 \(m) 分钟" }

    /// Search across both languages, so either script finds the work.
    func matches(_ work: Work, query: String, in catalog: Catalog) -> Bool {
        let words = query.split(whereSeparator: \.isWhitespace).map(String.init)
        guard !words.isEmpty else { return true }
        let composer = catalog.composer(for: work)
        let en = english.works[work.id]
        let haystack = [work.title, work.subtitle, work.searchTerm, work.genre, work.recommendation,
                        composer?.name ?? "", composer?.latinName ?? "", composer?.era ?? "",
                        en?.title ?? "", en?.fullTitle ?? "", en?.genre ?? "",
                        composer.flatMap { english.composers[$0.id]?.name } ?? ""].joined(separator: " ")
        return words.allSatisfy { haystack.range(of: $0, options: [.caseInsensitive, .diacriticInsensitive]) != nil }
    }
}

private struct L10nKey: EnvironmentKey {
    static let defaultValue = L10n(lang: .zh)
}

extension EnvironmentValues {
    var l10n: L10n {
        get { self[L10nKey.self] }
        set { self[L10nKey.self] = newValue }
    }
}

extension WorkFilter {
    func label(_ l: L10n) -> String {
        switch self {
        case .all: return l.t("全部", "All")
        case .short: return l.t("不足 10 分钟", "Under 10 min")
        case .long: return l.t("30 分钟起", "30 min or more")
        case .unlistened: return l.t("未听过", "Not yet heard")
        }
    }
}

extension Lang {
    /// For model-layer messages that are created outside the view tree.
    static var current: Lang {
        let raw = UserDefaults.standard.string(forKey: AppLanguage.storageKey) ?? AppLanguage.system.rawValue
        return (AppLanguage(rawValue: raw) ?? .system).resolved
    }
    static func t(_ zh: String, _ en: String) -> String { current == .zh ? zh : en }
}
