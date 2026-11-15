import SwiftUI
import UIKit

enum GuideTheme {
    static let accent = Color("AccentColor")      // ochre #C9933F
    static let paper = Color("Paper")             // ink #12100E
    static let card = Color("Card")               // panel #1A1714
    static let ink = Color(red: 18 / 255, green: 16 / 255, blue: 14 / 255)
    static let panel = Color(red: 26 / 255, green: 23 / 255, blue: 20 / 255)
    static let text = Color(red: 237 / 255, green: 232 / 255, blue: 223 / 255)
    static let dim = text.opacity(0.60)
    static let faint = text.opacity(0.38)
    static let line = text.opacity(0.11)
    static let oak = Color(red: 123 / 255, green: 85 / 255, blue: 49 / 255)

    /// Display serif for headings. Chinese uses Songti (bundled with iOS); Latin uses New York.
    static func display(_ size: CGFloat, _ l: L10n, weight: Font.Weight = .bold, relativeTo style: Font.TextStyle = .title) -> Font {
        if l.isEnglish { return .system(size: size, weight: weight, design: .serif) }
        let name = weight == .regular ? "STSongti-SC-Regular" : "STSongti-SC-Bold"
        return .custom(name, size: size, relativeTo: style)
    }

    static func hasPortrait(_ composer: Composer?) -> Bool {
        guard let composer else { return false }
        return UIImage(named: "thumb-\(composer.id)") != nil
    }
}

/// A small oak-toned print portrait of the composer, with the old monogram as a fallback.
struct ComposerMark: View {
    let composer: Composer?
    var size: CGFloat = 56
    var body: some View {
        Group {
            if let composer, GuideTheme.hasPortrait(composer) {
                Image("thumb-\(composer.id)").resizable().scaledToFill()
            } else {
                ZStack {
                    GuideTheme.oak.opacity(0.35)
                    Text(composer?.initial ?? "♪").font(.system(size: size * 0.5, design: .serif)).foregroundStyle(GuideTheme.accent)
                }
            }
        }
        .frame(width: size, height: size * 1.12)
        .clipShape(RoundedRectangle(cornerRadius: max(5, size * 0.12), style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: max(5, size * 0.12), style: .continuous).stroke(GuideTheme.line, lineWidth: 0.5))
        .accessibilityHidden(true)
    }
}

/// Round portrait used in stacks on the stage list.
struct PortraitDot: View {
    let composer: Composer?
    var size: CGFloat = 24
    var body: some View {
        Group {
            if let composer, GuideTheme.hasPortrait(composer) {
                Image("thumb-\(composer.id)").resizable().scaledToFill()
            } else { GuideTheme.oak }
        }
        .frame(width: size, height: size).clipShape(Circle())
        .overlay(Circle().stroke(GuideTheme.ink, lineWidth: 1.5))
        .accessibilityHidden(true)
    }
}

struct WorkRow: View {
    let work: Work
    let catalog: Catalog
    @Environment(LearningStore.self) private var store
    @Environment(\.l10n) private var l
    var body: some View {
        HStack(spacing: 14) {
            ComposerMark(composer: catalog.composer(for: work), size: 44)
            VStack(alignment: .leading, spacing: 4) {
                Text(l.title(work)).font(.headline).foregroundStyle(GuideTheme.text).fixedSize(horizontal: false, vertical: true)
                Text("\(l.name(catalog.composer(for: work))) · \(l.minutes(work.minutes))")
                    .font(.caption).foregroundStyle(GuideTheme.dim)
            }
            Spacer(minLength: 4)
            if store.snapshot.listened.contains(work.id) {
                Image(systemName: "checkmark").font(.caption.weight(.semibold)).foregroundStyle(GuideTheme.accent)
                    .accessibilityLabel(l.t("已听过", "Listened"))
            } else if store.snapshot.favorites.contains(work.id) {
                Image(systemName: "bookmark.fill").font(.caption).foregroundStyle(GuideTheme.accent)
                    .accessibilityLabel(l.t("已收藏", "Saved"))
            }
        }
        .padding(.vertical, 5)
        .accessibilityElement(children: .combine)
    }
}

struct WorkLink: View {
    let work: Work
    let catalog: Catalog
    var body: some View {
        NavigationLink { WorkDetailView(work: work, catalog: catalog) } label: {
            WorkRow(work: work, catalog: catalog)
        }
        .listRowBackground(GuideTheme.card)
    }
}

struct SectionEyebrow: View {
    let title: String
    var body: some View {
        Text(title).font(.caption.weight(.semibold)).tracking(1.2).foregroundStyle(GuideTheme.accent)
    }
}

/// Compact 中 / EN switch. Tapping flips between the two explicit languages.
struct LanguageToggle: View {
    @AppStorage(AppLanguage.storageKey) private var setting = AppLanguage.system
    @Environment(\.l10n) private var l
    var body: some View {
        Button {
            setting = l.isEnglish ? .zh : .en
        } label: {
            HStack(spacing: 0) {
                segment("中", on: !l.isEnglish)
                segment("EN", on: l.isEnglish)
            }
            .padding(3)
            .background(.white.opacity(0.10), in: Capsule())
            .overlay(Capsule().stroke(.white.opacity(0.18), lineWidth: 0.5))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(l.t("切换到英文", "Switch to Chinese"))
        .accessibilityValue(l.t("当前：中文", "Current: English"))
        .accessibilityIdentifier("languageToggle")
    }
    private func segment(_ text: String, on: Bool) -> some View {
        Text(text).font(.footnote.weight(.semibold))
            .frame(minWidth: 30, minHeight: 28).padding(.horizontal, 4)
            .foregroundStyle(on ? GuideTheme.ink : GuideTheme.dim)
            .background(on ? GuideTheme.text : .clear, in: Capsule())
    }
}

/// Glass circle button used on top of portraits.
struct GlassIcon: View {
    let systemName: String
    var size: CGFloat = 38
    var body: some View {
        Image(systemName: systemName).font(.system(size: size * 0.42, weight: .medium))
            .foregroundStyle(GuideTheme.text)
            .frame(width: size, height: size)
            .background(.white.opacity(0.10), in: Circle())
            .overlay(Circle().stroke(.white.opacity(0.18), lineWidth: 0.5))
            .contentShape(Circle())
    }
}
