import Foundation

struct UserProfile: Codable, Equatable {
    var name: String
    var age: Int
}

enum PracticeKind: String, Codable, Hashable {
    case sound
    case word
    case sentence
}

enum PitchMode: String, Codable, CaseIterable, Hashable {
    case say
    case ask
    case hold
    case both
    case turn

    var label: String {
        switch self {
        case .say: return "Say it"
        case .ask: return "Ask it"
        case .hold: return "Hold note"
        case .both: return "Say it / Ask it"
        case .turn: return "Turn"
        }
    }
}

struct PracticeItem: Identifiable, Hashable {
    private static let unvoicedSymbols: Set<String> = [
        "p", "t", "k", "f", "θ", "s", "ʃ", "tʃ", "h"
    ]
    private static let shortBurstSymbols: Set<String> = [
        "p", "b", "t", "d", "k", "g", "tʃ", "dʒ"
    ]

    let id: String
    let kind: PracticeKind
    let title: String
    let phonetic: String
    let cue: String
    let hint: String
    let focusSound: String
    let speechText: String
    let mode: PitchMode
    let joinSummary: String?

    var cueLabel: String {
        switch kind {
        case .sound: return "Sound"
        case .word: return "Word cue"
        case .sentence: return "Sentence cue"
        }
    }

    var subtitle: String {
        switch kind {
        case .sound: return "\(phonetic) · \(cue)"
        case .word: return "\(phonetic) · \(cue)"
        case .sentence: return joinSummary ?? "sentence"
        }
    }

    var isUnvoicedSound: Bool {
        kind == .sound && Self.unvoicedSymbols.contains(focusSound)
    }

    var isShortBurstSound: Bool {
        kind == .sound && Self.shortBurstSymbols.contains(focusSound)
    }
}

enum ContentLibrary {
    private static let soundSpeech: [String: String] = [
        "m": "mmm", "p": "puh", "b": "buh", "f": "fff", "v": "vvv",
        "θ": "th", "ð": "the", "t": "tuh", "d": "duh", "n": "nnn",
        "l": "lll", "s": "sss", "z": "zzz", "ʃ": "sh", "ʒ": "zh",
        "tʃ": "ch", "dʒ": "juh", "k": "kuh", "g": "guh", "ŋ": "ng",
        "r": "rrr", "w": "wuh", "j": "yuh", "h": "huh"
    ]

    private static let wordFocus: [String: String] = [
        "more": "m", "see": "s", "juice": "dʒ", "sun": "s",
        "apple": "p", "mama": "m", "pop": "p", "no": "n",
        "look": "l", "shoe": "ʃ", "key": "k", "go": "g",
        "red": "r", "we": "w", "yes": "j", "hat": "h",
        "think": "θ", "dog": "d"
    ]

    static let sounds: [PracticeItem] = [
        makeSound("m", "/m/", "lips together · hum", "hum it with the lips closed, air out of the nose"),
        makeSound("p", "/p/", "lips pop · one puff", "close the lips, hold the air, let it pop"),
        makeSound("b", "/b/", "lips pop · voice on", "the same pop, with the voice already on"),
        makeSound("f", "/f/", "teeth on lip · keep blowing", "top teeth on the bottom lip, and the air keeps going"),
        makeSound("v", "/v/", "teeth on lip · voice on", "the same shape, with the voice on"),
        makeSound("θ", "/θ/", "tongue between teeth · blow", "the tip out between the teeth, thin air"),
        makeSound("ð", "/ð/", "tongue between teeth · voice", "the same, with the voice on"),
        makeSound("t", "/t/", "tongue on the ridge · one tap", "the tip on the bump behind the teeth, one clean tap"),
        makeSound("d", "/d/", "tongue on the ridge · voice", "the same tap, voice on from the start"),
        makeSound("n", "/n/", "tongue on the ridge · nose", "tip up, and the air goes out of the nose"),
        makeSound("l", "/l/", "tongue up · air at the sides", "tip up, air around the sides of the tongue"),
        makeSound("s", "/s/", "tongue near the ridge · thin air", "the tip close to the ridge, a thin line of air"),
        makeSound("z", "/z/", "same as /s/ · voice on", "hold the /s/ shape and turn the voice on"),
        makeSound("ʃ", "/ʃ/", "lips a little round · tongue back", "pull the tongue back, round the lips a little"),
        makeSound("ʒ", "/ʒ/", "same as /ʃ/ · voice on", "the /ʃ/ shape with the voice on"),
        makeSound("tʃ", "/tʃ/", "t then ʃ · one movement", "start with a t, finish with a ʃ, no gap"),
        makeSound("dʒ", "/dʒ/", "d then ʒ · one movement", "start with a d, finish with a ʒ, no gap"),
        makeSound("k", "/k/", "back of tongue up · one puff", "the back of the tongue to the back, one puff"),
        makeSound("g", "/g/", "back of tongue up · voice", "the same, with the voice on"),
        makeSound("ŋ", "/ŋ/", "back up · hum through the nose", "the back closes, the air goes through the nose"),
        makeSound("r", "/r/", "tongue curled · no touch", "curl the tip back, and let it touch nothing"),
        makeSound("w", "/w/", "lips round · then open", "start round, then open into the vowel"),
        makeSound("j", "/j/", "tongue high · then open", "the tongue up to the roof, then open"),
        makeSound("h", "/h/", "open mouth · warm air", "the mouth is open and nothing blocks the air")
    ]

    static let words: [PracticeItem] = [
        makeWord("more", "/mɔːr/", "lips close", .both),
        makeWord("see", "/siː/", "long vowel", .say),
        makeWord("juice", "/dʒuːs/", "rounded", .say),
        makeWord("sun", "/sʌn/", "the groove", .say),
        makeWord("apple", "/ˈæpəl/", "open jaw", .say),
        makeWord("mama", "/ˈmɑːmɑː/", "lips together, twice", .say),
        makeWord("pop", "/pɒp/", "one puff out", .say),
        makeWord("no", "/nəʊ/", "nose, then round", .say),
        makeWord("look", "/lʊk/", "tongue up, short", .say),
        makeWord("shoe", "/ʃuː/", "lips forward", .say),
        makeWord("key", "/kiː/", "back of the tongue up", .say),
        makeWord("go", "/ɡəʊ/", "voice on, then round", .say),
        makeWord("red", "/red/", "tongue curled", .say),
        makeWord("we", "/wiː/", "round, then spread", .say),
        makeWord("yes", "/jes/", "tongue high, then open", .say),
        makeWord("hat", "/hæt/", "warm air, jaw open", .say),
        makeWord("think", "/θɪŋk/", "tongue between the teeth", .say),
        makeWord("dog", "/dɒɡ/", "one tap, voice on", .say)
    ]

    static let sentences: [PracticeItem] = [
        makeSentence("Do you want some juice", "5 words · hold two together · a sound disappears", .ask, "hold the two together"),
        makeSentence("Can I have some apple juice", "7 words · two holds · one small join", .ask, "keep it one line"),
        makeSentence("Do you want some? — Yes please", "turn · two lines · one sound disappears", .turn, "turn, then answer"),
        makeSentence("I want more", "3 words · one hold", .say, "one clear landing"),
        makeSentence("Look at the sun", "4 words · two holds", .say, "keep the beat even"),
        makeSentence("My shoe is red", "4 words · two holds", .say, "keep the ending open"),
        makeSentence("Can I have it please", "5 words · three holds", .ask, "keep the middle light")
    ]

    static let allItems = sounds + words + sentences

    static func item(id: String) -> PracticeItem? {
        allItems.first { $0.id == id } ?? LabTarget.additional.first { $0.id == id }?.item
    }

    private static func makeSound(_ symbol: String, _ ipa: String, _ cue: String, _ hint: String) -> PracticeItem {
        return PracticeItem(
            id: "sound-\(symbol)",
            kind: .sound,
            title: symbol,
            phonetic: ipa,
            cue: cue,
            hint: hint,
            focusSound: symbol,
            speechText: soundSpeech[symbol] ?? symbol,
            mode: .hold,
            joinSummary: nil
        )
    }

    private static func makeWord(_ title: String, _ ipa: String, _ cue: String, _ mode: PitchMode) -> PracticeItem {
        let sound = wordFocus[title] ?? "m"
        return PracticeItem(
            id: "word-\(title)",
            kind: .word,
            title: title,
            phonetic: ipa,
            cue: cue,
            hint: cue,
            focusSound: sound,
            speechText: title,
            mode: mode,
            joinSummary: nil
        )
    }

    private static func makeSentence(_ title: String, _ cue: String, _ mode: PitchMode, _ hint: String) -> PracticeItem {
        let focus = sentenceFocus(title)
        return PracticeItem(
            id: "sentence-\(title)",
            kind: .sentence,
            title: title,
            phonetic: "",
            cue: cue,
            hint: hint,
            focusSound: focus,
            speechText: title.replacingOccurrences(of: "—", with: ","),
            mode: mode,
            joinSummary: cue
        )
    }

    private static func sentenceFocus(_ title: String) -> String {
        let lower = title.lowercased()
        if lower.hasPrefix("do") { return "d" }
        if lower.hasPrefix("can") { return "k" }
        if lower.hasPrefix("i") { return "w" }
        if lower.hasPrefix("look") { return "l" }
        if lower.hasPrefix("my") { return "m" }
        return "m"
    }
}
