import Foundation

struct LabTarget: Hashable, Identifiable {
    static let defaultLanguage = Locale.preferredLanguages.first?.hasPrefix("zh") == true ? "中文" : "English"
    let item: PracticeItem
    let language: String
    var tone: String?
    var digit: Int?
    var question = false
    var id: String { item.id }
    var text: String { item.title }
    var spoken: String {
        if question || item.mode == .ask {
            return item.speechText.hasSuffix("?") ? item.speechText : item.speechText + "?"
        }
        return item.speechText
    }
    var ipa: String? {
        guard language == "en-GB", item.kind != .sentence, !question else { return nil }
        return item.phonetic.trimmingCharacters(in: CharacterSet(charactersIn: "/ "))
    }
    var label: String {
        language == "zh-CN" ? "\(text)  \(item.phonetic)" : text
    }
    var isEnglishLesson: Bool { language == "en-GB" }

    static func from(_ item: PracticeItem) -> LabTarget {
        additional.first { $0.id == item.id } ?? LabTarget(item: item, language: "en-GB")
    }

    static let mandarin: [LabTarget] = [
        chinese("妈", "mā", "ma1"), chinese("麻", "má", "ma2"),
        chinese("马", "mǎ", "ma3"), chinese("骂", "mà", "ma4"),
        chinese("八", "bā", "ba1"), chinese("拔", "bá", "ba2"),
        chinese("把", "bǎ", "ba3"), chinese("爸", "bà", "ba4"),
        chinese("啊", "ā"), chinese("你好", "nǐ hǎo"), chinese("谢谢", "xiè xie"),
        chinese("我想喝水", "wǒ xiǎng hē shuǐ"), chinese("早上好", "zǎo shang hǎo")
    ]
    private static func chinese(_ text: String, _ pinyin: String, _ file: String? = nil) -> LabTarget {
        let item = PracticeItem(id: "zh-" + text, kind: text.count > 2 ? .sentence : .word,
                                title: text, phonetic: pinyin, cue: pinyin, hint: pinyin,
                                focusSound: "", speechText: text, mode: .say, joinSummary: nil)
        return LabTarget(item: item, language: "zh-CN", tone: file)
    }

    static let digits: [LabTarget] = ["zero","one","two","three","four","five","six","seven","eight","nine"]
        .enumerated().map { index, text in
            let item = PracticeItem(id: "digit-\(index)", kind: .word, title: text,
                                    phonetic: "", cue: text, hint: text, focusSound: "",
                                    speechText: text, mode: .say, joinSummary: nil)
            return LabTarget(item: item, language: "en-US", digit: index)
        }
    static let additional = mandarin + digits
}
