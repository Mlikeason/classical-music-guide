import SwiftUI

struct ListeningGuideView: View {
    @Environment(\.l10n) private var l
    private var tips: [(String, String)] {
        [
            (l.t("从短的开始", "Start short"),
             l.t("先用三五分钟认识一个声音，再慢慢走进完整的协奏曲与交响曲。", "Spend three to five minutes getting to know one sound, then work your way into complete concertos and symphonies.")),
            (l.t("一次只留意一件事", "Notice one thing at a time"),
             l.t("第一遍听旋律，第二遍听乐器之间的对话，第三遍留意结构与变化。", "On the first listen, follow the melody; on the second, the conversation between instruments; on the third, the structure and how it changes.")),
            (l.t("给动态留一点空间", "Leave room for dynamics"),
             l.t("找一个安静的环境，以舒适的音量聆听。不要为了听清弱音而把音量调得过高。", "Find a quiet place and listen at a comfortable volume. Don't turn it up too far just to catch the quiet passages.")),
            (l.t("可以跳过，也可以回来", "Skip it, come back later"),
             l.t("暂时没感觉很正常。记下你的第一印象，过一阵再听，感受可能会变。", "It's normal for a piece not to click yet. Note your first impression and listen again later — it may feel different.")),
            (l.t("比较不同的演绎", "Compare performances"),
             l.t("同一部作品会有许多录音。速度、音色与停顿不同，作品也会呈现新的面貌。", "Every work has many recordings. Different tempos, tone and pauses can show the same piece in a new light."))
        ]
    }
    private var terms: [(String, String, String)] {
        [
            ("Largo", "广板", l.t("宽广、缓慢", "broad and slow")), ("Adagio", "柔板", l.t("缓慢、从容", "slow and at ease")),
            ("Andante", "行板", l.t("如行走般流动", "flowing, at a walking pace")), ("Moderato", "中板", l.t("适中的速度", "at a moderate speed")),
            ("Allegretto", "小快板", l.t("略快，通常比 Allegro 舒缓", "fairly quick, usually gentler than Allegro")), ("Allegro", "快板", l.t("快而活泼", "quick and lively")),
            ("Vivace", "活泼的", l.t("生动、轻快", "lively and brisk")), ("Presto", "急板", l.t("很快", "very fast"))
        ]
    }
    var body: some View {
        List {
            Section(l.t("把聆听变成自己的习惯", "Make listening a habit")) {
                ForEach(tips, id: \.0) { tip in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(tip.0).font(.headline).foregroundStyle(GuideTheme.text)
                        Text(tip.1).font(.body).foregroundStyle(GuideTheme.dim).lineSpacing(4)
                    }.padding(.vertical, 8)
                }
            }.listRowBackground(GuideTheme.card)
            Section {
                ForEach(terms, id: \.0) { term in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(l.isEnglish ? term.0 : "\(term.0) · \(term.1)").font(.system(.headline, design: .serif)).foregroundStyle(GuideTheme.text)
                        Text(term.2).font(.subheadline).foregroundStyle(GuideTheme.dim)
                    }.padding(.vertical, 4)
                }
            } header: { Text(l.t("速度术语小词典", "A short glossary of tempo terms")) } footer: {
                Text(l.t("这些词也提示音乐的性格；具体速度取决于作品、时代与演绎，不是一组固定的每分钟拍数。",
                         "These words also hint at the music's character. The actual speed depends on the work, the period and the performance — they are not fixed beats per minute."))
            }.listRowBackground(GuideTheme.card)
        }.navigationTitle(l.t("聆听手册", "Listening Guide")).navigationBarTitleDisplayMode(.inline)
            .scrollContentBackground(.hidden).background(GuideTheme.paper)
    }
}
