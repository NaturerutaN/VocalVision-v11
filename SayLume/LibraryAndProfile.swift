import SwiftUI
import UIKit

struct SoundLibraryView: View {
    @AppStorage("lab.language") private var language = LabTarget.defaultLanguage
    private var chinese: Bool { language == "中文" }
    private let columns = [
        GridItem(.adaptive(minimum: 62, maximum: 88), spacing: 9)
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text(chinese ? "从 \(ContentLibrary.sounds.count) 个英语单音中选一个" : "\(ContentLibrary.sounds.count) phonemes · choose one to practise.")
                    .font(.subheadline)
                    .foregroundStyle(SayLumeTheme.creamMuted)

                LazyVGrid(columns: columns, spacing: 9) {
                    ForEach(ContentLibrary.sounds) { item in
                        NavigationLink(value: item) {
                            Text(item.title)
                                .font(.system(.title3, design: .rounded, weight: .semibold))
                                .foregroundStyle(SayLumeTheme.cream)
                                .frame(maxWidth: .infinity, minHeight: 54)
                                .background {
                                    ContentSurface(
                                        shape: RoundedRectangle(cornerRadius: 13),
                                        tint: Color.white.opacity(0.01)
                                    )
                                }
                        }
                        .buttonStyle(SoftPressButtonStyle())
                    }
                }

                Text("Tap any sound to practise it.")
                    .font(.footnote)
                    .foregroundStyle(SayLumeTheme.creamMuted)
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 26)
        }
        .background(AmbientBackground())
        .navigationTitle("Sounds")
        .navigationBarTitleDisplayMode(.large)
    }
}

struct WordLibraryView: View {
    @AppStorage("lab.language") private var language = LabTarget.defaultLanguage
    private var chinese: Bool { language == "中文" }
    @EnvironmentObject private var model: AppModel
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(chinese ? "从 \(ContentLibrary.words.count) 个英语单词中选一个跟练" : "\(ContentLibrary.words.count) words · tap one to watch its mouth model.")
                        .font(.subheadline)
                        .foregroundStyle(SayLumeTheme.creamMuted)
                }
                .padding(.bottom, 12)

                ForEach(ContentLibrary.words) { item in
                    NavigationLink(value: item) {
                        HStack(alignment: .top, spacing: 14) {
                            VStack(alignment: .leading, spacing: 5) {
                                Text(item.title)
                                    .font(.system(.title2, design: .rounded, weight: .semibold))
                                    .tracking(-0.5)
                                    .foregroundStyle(SayLumeTheme.cream)
                                HStack(alignment: .firstTextBaseline, spacing: 8) {
                                    Text(item.phonetic)
                                        .font(.system(.footnote, design: .rounded, weight: .medium))
                                        .foregroundStyle(SayLumeTheme.creamMuted)
                                    Text("·")
                                        .foregroundStyle(SayLumeTheme.cream.opacity(0.28))
                                    Text(LocalizedStringKey(item.cue))
                                        .font(.footnote)
                                        .foregroundStyle(SayLumeTheme.creamMuted)
                                }
                            }
                            Spacer(minLength: 12)
                            Text(LocalizedStringKey(model.isPractised(item) ? "Practised" : "New"))
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(
                                    model.isPractised(item)
                                        ? SayLumeTheme.amber
                                        : SayLumeTheme.cream.opacity(0.54)
                                )
                                .padding(.top, 5)
                        }
                        .frame(
                            minHeight: dynamicTypeSize.isAccessibilitySize ? 96 : 76,
                            alignment: .leading
                        )
                        .contentShape(Rectangle())
                        .overlay(alignment: .bottom) {
                            Rectangle()
                                .fill(Color.white.opacity(0.09))
                                .frame(height: 1)
                        }
                    }
                    .buttonStyle(SoftPressButtonStyle())
                    .accessibilityLabel(
                        "\(item.title), \(item.phonetic), \(item.cue), \(model.isPractised(item) ? "Practised" : "New")"
                    )
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 26)
        }
        .background(AmbientBackground())
        .navigationTitle("Words")
        .navigationBarTitleDisplayMode(.large)
    }
}

struct SentenceLibraryView: View {
    @AppStorage("lab.language") private var language = LabTarget.defaultLanguage
    private var chinese: Bool { language == "中文" }
    var body: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                Text(chinese ? "从 \(ContentLibrary.sentences.count) 个英语句子中选一句" : "\(ContentLibrary.sentences.count) lines · choose a rhythm to copy.")
                    .font(.subheadline)
                    .foregroundStyle(SayLumeTheme.creamMuted)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.bottom, 4)

                ForEach(ContentLibrary.sentences) { item in
                    NavigationLink(value: item) {
                        ContentCard {
                            VStack(alignment: .leading, spacing: 9) {
                                Text(item.kind == .sentence ? sentenceLength(item.title) : "")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(SayLumeTheme.creamMuted)
                                Text(item.title)
                                    .font(.system(.title3, design: .rounded, weight: .semibold))
                                    .foregroundStyle(SayLumeTheme.cream)
                                    .multilineTextAlignment(.leading)
                                HStack {
                                    Text(LocalizedStringKey(item.cue))
                                        .font(.caption)
                                        .foregroundStyle(SayLumeTheme.creamMuted)
                                    Spacer()
                                    Text(modeSymbol(item.mode))
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(SayLumeTheme.amber)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    .buttonStyle(SoftPressButtonStyle())
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 28)
        }
        .background(AmbientBackground())
        .navigationTitle("Sentences")
        .navigationBarTitleDisplayMode(.large)
    }

    private func sentenceLength(_ title: String) -> String {
        "\(title.split(whereSeparator: { $0.isWhitespace }).count) words"
    }

    private func modeSymbol(_ mode: PitchMode) -> String {
        switch mode {
        case .ask: return "↗"
        case .turn: return "↗↘"
        default: return "↘"
        }
    }
}

struct ProgressScreen: View {
    @AppStorage("lab.language") private var language = LabTarget.defaultLanguage
    private var chinese: Bool { language == "中文" }
    @EnvironmentObject private var model: AppModel
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("Progress")
                    .font(.system(.largeTitle, design: .rounded, weight: .bold))
                    .tracking(-1.2)
                Text(chinese ? "\(model.learnerName)的练习记录" : "Small, steady changes for \(model.learnerName).")
                    .font(.subheadline)
                    .foregroundStyle(SayLumeTheme.creamMuted)

                ContentCard {
                    VStack(alignment: .leading, spacing: 14) {
                        Text("This week")
                            .font(.headline)
                        progressRow(
                            "Sounds",
                            value: min(1, Double(model.weeklyCount(for: .sound)) / 20),
                            label: chinese ? "\(model.weeklyCount(for: .sound)) 遍" : "\(model.weeklyCount(for: .sound)) takes"
                        )
                        progressRow(
                            "Words",
                            value: min(1, Double(model.weeklyCount(for: .word)) / 20),
                            label: chinese ? "\(model.weeklyCount(for: .word)) 遍" : "\(model.weeklyCount(for: .word)) takes"
                        )
                        progressRow(
                            "Sentences",
                            value: min(1, Double(model.weeklyCount(for: .sentence)) / 20),
                            label: chinese ? "\(model.weeklyCount(for: .sentence)) 遍" : "\(model.weeklyCount(for: .sentence)) takes"
                        )
                    }
                }

                ContentCard {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(LocalizedStringKey(weeklyTotal == 0 ? "Your first takes will appear here" : weeklyHeadline))
                            .font(.title3.weight(.semibold))
                        Text(LocalizedStringKey(
                            weeklyTotal == 0
                                ? "Record a sound, word or sentence. VocalVision will keep the practice days and weekly counts on this device."
                                : weeklyDetail
                        ))
                            .font(.body)
                            .foregroundStyle(SayLumeTheme.creamMuted)
                            .lineSpacing(3)
                    }
                }

                HStack {
                    Text(chinese ? "本月练习了 \(model.practiceDaysThisMonth) 天" : "\(model.practiceDaysThisMonth) practice days this month")
                        .font(.subheadline)
                        .foregroundStyle(SayLumeTheme.creamMuted)

                }
                .padding(.horizontal, 2)
            }
            .padding(.horizontal, 20)
            .padding(.top, 14)
            .padding(.bottom, 28)
        }
        .background(AmbientBackground())
        .navigationBarHidden(true)
    }

    private func progressRow(_ title: String, value: Double, label: String) -> some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(LocalizedStringKey(title))
                            .font(.subheadline.weight(.medium))
                        Spacer()
                        Text(label)
                            .font(.caption)
                    }
                    .foregroundStyle(SayLumeTheme.creamMuted)
                    progressBar(value)
                }
            } else {
                HStack(spacing: 10) {
                    Text(LocalizedStringKey(title))
                        .font(.caption)
                        .foregroundStyle(SayLumeTheme.creamMuted)
                        .frame(width: 62, alignment: .leading)
                    progressBar(value)
                    Text(label)
                        .font(.caption2)
                        .foregroundStyle(SayLumeTheme.creamMuted)
                        .frame(width: 46, alignment: .trailing)
                }
            }
        }
        .frame(minHeight: 30)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title), \(Int((value * 100).rounded())) percent")
        .accessibilityValue(label)
    }

    private func progressBar(_ value: Double) -> some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.10))
                Capsule()
                    .fill(SayLumeTheme.amber)
                    .frame(width: proxy.size.width * CGFloat(value))
            }
        }
        .frame(height: 6)
        .accessibilityHidden(true)
    }

    private var weeklyTotal: Int {
        model.weeklyTotal
    }

    private var weeklyHeadline: String {
        let sound = model.weeklyCount(for: .sound)
        let word = model.weeklyCount(for: .word)
        let sentence = model.weeklyCount(for: .sentence)
        let leader = max(sound, max(word, sentence))
        let focus: String
        if leader == sentence && sentence > 0 {
            focus = "sentences"
        } else if leader == word && word > 0 {
            focus = "words"
        } else {
            focus = "sounds"
        }
        if chinese {
            let kind = focus == "sentences" ? "句子" : focus == "words" ? "单词和单字" : "单音"
            return "本周练习了 \(weeklyTotal) 遍，主要练的是\(kind)。"
        }
        return "\(weeklyTotal) takes this week · mostly \(focus)"
    }

    private var weeklyDetail: String {
        let days = model.practiceDaysThisMonth
        if chinese { return "每次先练一个地方。下次打开练习册，还可以再练同一个音。" }
        if days <= 1 {
            return "A first practice day is on the board. Come back tomorrow for a second one — short, regular takes add up."
        }
        return "\(days) practice days this month. VocalVision keeps the counts on this device and never scores pronunciation accuracy."
    }
}

struct AlbumScreen: View {
    @AppStorage("lab.language") private var language = LabTarget.defaultLanguage
    private var chinese: Bool { language == "中文" }
    @EnvironmentObject private var model: AppModel
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var columns: [GridItem] {
        if dynamicTypeSize.isAccessibilitySize {
            return [GridItem(.flexible())]
        }
        return [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("Album")
                    .font(.system(.largeTitle, design: .rounded, weight: .bold))
                    .tracking(-1.2)
                Text(
                    model.practiceRecords.isEmpty
                        ? (chinese ? "练过的内容会收在这里。" : "Your practised sounds will collect here.")
                        : (chinese ? "已经练过 \(entries.count) 项内容。" : "\(entries.count) sounds and lines you have worked on.")
                )
                    .font(.subheadline)
                    .foregroundStyle(SayLumeTheme.creamMuted)

                if entries.isEmpty {
                    ContentCard {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Nothing collected yet")
                                .font(.title3.weight(.semibold))
                            Text("Finish a practice take and its sound, word or sentence will appear here. Album is built from your real practice takes on this device.")
                                .font(.body)
                                .foregroundStyle(SayLumeTheme.creamMuted)
                                .lineSpacing(3)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                } else {
                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(entries, id: \.item.id) { entry in
                            NavigationLink(value: entry.item) {
                                albumCard(entry)
                            }
                            .buttonStyle(SoftPressButtonStyle())
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 14)
            .padding(.bottom, 28)
        }
        .background(AmbientBackground())
        .navigationBarHidden(true)
    }

    private struct Entry {
        let item: PracticeItem
        let takes: Int
        let lastDate: Date
    }

    private var entries: [Entry] {
        model.recentPractisedItems.map {
            Entry(item: $0.item, takes: $0.takes, lastDate: $0.lastDate)
        }
    }

    private func albumCard(_ entry: Entry) -> some View {
        let tintColor = tint(for: entry.item.kind)
        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text(entry.item.title)
                    .font(
                        entry.item.kind == .sentence
                            ? Font.system(.title2, design: .rounded, weight: .bold)
                            : Font.system(.largeTitle, design: .rounded, weight: .bold)
                    )
                    .tracking(-1.6)
                    .lineLimit(2)
                    .minimumScaleFactor(0.6)
                Spacer(minLength: 0)
            }
            Spacer(minLength: 4)
            Text(LocalizedStringKey(entry.item.kind == .sentence ? "sentence line" : entry.item.cue))
                .font(.caption)
                .lineLimit(2)
                .foregroundStyle(SayLumeTheme.creamMuted)
            HStack(spacing: 6) {
                Text(chinese ? "练习 \(entry.takes) 遍" : "\(entry.takes) take\(entry.takes == 1 ? "" : "s")")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(SayLumeTheme.amber)
                Spacer()
                Text(entry.lastDate.formatted(.dateTime.month(.abbreviated).day()))
                    .font(.caption2)
                    .foregroundStyle(SayLumeTheme.creamMuted)
            }
        }
        .foregroundStyle(SayLumeTheme.cream)
        .padding(16)
        .frame(maxWidth: .infinity, minHeight: 178, alignment: .leading)
        .background {
            ContentSurface(
                shape: RoundedRectangle(cornerRadius: 20, style: .continuous),
                tint: tintColor.opacity(0.20)
            )
        }
    }

    private func tint(for kind: PracticeKind) -> Color {
        switch kind {
        case .sound: return Color(red: 0.40, green: 0.24, blue: 0.18)
        case .word: return Color(red: 0.18, green: 0.27, blue: 0.32)
        case .sentence: return Color(red: 0.26, green: 0.19, blue: 0.30)
        }
    }
}

struct GrownUpsView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var showResetConfirmation = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("For grown-ups")
                        .font(.system(.largeTitle, design: .rounded, weight: .bold))
                        .tracking(-1.2)

                    ContentCard {
                        VStack(alignment: .leading, spacing: 10) {
                            Text(model.profileSummary)
                                .font(.headline)
                            Text(
                                model.practiceRecords.isEmpty
                                    ? "No takes recorded yet. \(model.learnerName) can start with a sound, a word or a sentence from Today."
                                    : "\(model.learnerName) has \(model.weeklyTotal) takes this week and \(model.practiceRecords.count) in total on this device. Look for one change at a time when comparing turns."
                            )
                                .font(.body)
                                .foregroundStyle(SayLumeTheme.creamMuted)
                                .lineSpacing(3)
                        }
                    }

                    ContentCard {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("About the mouth views")
                                .font(.headline)
                            Text("Watch the mouth example, then try the same sound. Recording and comparison work on this device.")
                                .font(.body)
                                .foregroundStyle(SayLumeTheme.creamMuted)
                                .lineSpacing(3)
                        }
                    }

                    ContentCard {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("What to notice")
                                .font(.headline)
                            Text("The front view shows lip movements. The side drawing is an illustration of the example.")
                                .font(.body)
                                .foregroundStyle(SayLumeTheme.creamMuted)
                                .lineSpacing(3)
                        }
                    }

                    ContentCard {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Audio & privacy")
                                .font(.headline)
                            Text("Replay the two most recent turns during this exercise. Recordings are removed when you leave or switch exercises. Progress stores your practice history.")
                                .font(.body)
                                .foregroundStyle(SayLumeTheme.creamMuted)
                                .lineSpacing(3)
                        }
                    }

                    Button {
                        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
                        UIApplication.shared.open(url)
                    } label: {
                        Label("Microphone & camera settings", systemImage: "gearshape.fill")
                    }
                    .buttonStyle(SecondaryActionButtonStyle())

                    Button("Reset setup") {
                        showResetConfirmation = true
                    }
                    .buttonStyle(SecondaryActionButtonStyle())
                }
                .padding(20)
            }
            .background(AmbientBackground())
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .confirmationDialog(
                "Clear the local profile and onboarding state?",
                isPresented: $showResetConfirmation,
                titleVisibility: .visible
            ) {
                Button("Reset setup", role: .destructive) {
                    model.resetSetup()
                    dismiss()
                }
                Button("Cancel", role: .cancel) {}
            }
        }
    }
}
