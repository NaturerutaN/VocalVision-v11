import Foundation

/// The view only gets drawing coordinates and copy. The scales for ink and
/// contour are independent and identical for both speakers.
struct UnifiedPronunciationMap {
    struct Lane {
        let cells: [[UInt8]]
        let contour: [Double?]
        let end: Double
    }
    let reference: Lane
    let attempt: Lane?
    let emphasis: ClosedRange<Double>?
    let elapsedTime: Bool
    var hasTrace: Bool {
        reference.contour.contains { $0 != nil } || attempt?.contour.contains { $0 != nil } == true
    }
}

struct PracticeText {
    let zh: String
    let en: String
    init(_ zh: String, _ en: String) { self.zh = zh; self.en = en }
    func value(_ chinese: Bool) -> String { chinese ? zh : en }
}

struct PronunciationResult {
    let map: UnifiedPronunciationMap
    let finding: PracticeText
    let action: PracticeText
    let change: PracticeText?
    let focusName: PracticeText
    let close: Bool
}
