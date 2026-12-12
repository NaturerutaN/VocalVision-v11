import Foundation

enum FeedbackEngine {
    typealias TextPair = PracticeText

    static func make(map: UnifiedPronunciationMap, coach c: CoachingResult, previous: CoachingSample?,
                     tone: Bool) -> PronunciationResult {
        let finding: TextPair
        let action: TextPair
        let focus: TextPair
        let enough = !tone || (c.model.shape != nil && c.mine.shape != nil)
        switch c.focus {
        case .duration:
            focus = TextPair("时长","Length")
            let early = c.mine.duration < c.model.duration
            if !enough {
                if c.close {
                    finding = TextPair("长短接近示范，这次还看不清声音的升降。","The length is close. The pitch pattern is unclear.")
                } else if early {
                    finding = TextPair("这次结束得早，还看不清声音的升降。","Your sound ended early. The pitch pattern is unclear.")
                } else {
                    finding = TextPair("这次比示范长，还看不清声音的升降。","You continued longer. The pitch pattern is unclear.")
                }
                action = TextPair("离手机近一点，一口气说完整个字，再看看亮线。","Come slightly closer. Say the syllable in one breath and look for the line.")
            } else if c.close {
                finding = TextPair("这次发音和示范的长短接近。","Your sound lasted about as long as the model.")
                action = TextPair("照这个节奏再说一次，看看能否在同一处收住。","Repeat at this pace and aim to finish at the same point.")
            } else {
                finding = early ? TextPair("你比示范更早收住了。","You finished earlier than the model.") :
                    TextPair("你的声音比示范拖得更长。","Your sound continued after the model ended.")
                action = early ? TextPair("把最后一点声音留长些，跟到示范的末端再停。","Hold the last sound a little longer, up to the end of the model.") :
                    TextPair("下次短一点，试着跟上方的示范同时收住。","Shorten the last sound. Try to stop where the upper row ends.")
            }
        case .tone:
            focus = TextPair("声调","Tone")
            let goal = motion(c.model.shape?.motion), actual = motion(c.mine.shape?.motion)
            if c.close {
                finding = TextPair("两条线都\(goal.zh)，走势接近。","Both lines \(goal.en) in a similar way.")
            } else if c.model.shape?.motion == c.mine.shape?.motion {
                finding = TextPair("方向一致，框内的起伏大小还有差别。","The direction matches. Look at how far the line moves inside the box.")
            } else {
                finding = TextPair("示范\(goal.zh)，你这次\(actual.zh)。","Follow the model to \(goal.en). Your line tends to \(actual.en).")
            }
            switch c.model.shape?.motion {
            case .turn: action = TextPair("先轻轻往下，到最低处再抬起，中间连着说。","Glide down, then lift from the lowest point without breaking the sound.")
            case .rise: action = TextPair("开头放平，后半段慢慢往上走。","Start level, then lift gently through the second half.")
            case .fall: action = TextPair("从舒服的较高处起步，一口气往下降。","Start comfortably high, then glide down in one breath.")
            default: action = TextPair("用舒服的音高，从开头到结尾保持平稳。","Keep a comfortable, level pitch all the way to the end.")
            }
        case .pause:
            focus = TextPair("停顿","Pause")
            if c.close {
                finding = TextPair("两次发音的停顿长度接近。","Your pause is close to the model's.")
                action = TextPair("保持这个节奏，把整句话再连起来说一次。","Keep that rhythm as you repeat the whole phrase.")
            } else if c.mine.pause > c.model.pause {
                finding = TextPair("你在框内停得比示范久。","You paused longer in the marked part.")
                action = TextPair("单独练框前和框后的两个音，试着把它们接起来。","Practise the sounds on either side of the box, then join them.")
            } else {
                finding = TextPair("你在框内的停顿比示范短。","Your pause was shorter in the marked part.")
                action = TextPair("跟着示范，在框内稍停一下再继续。","Leave a small gap at the marked point before continuing.")
            }
        case .steady:
            focus = TextPair("平稳度","Steadiness")
            finding = c.close ? TextPair("你的声音和示范一样平稳。","Your voice is about as steady as the model.") :
                TextPair("示范比较平，你的声音上下起伏更多。","The model stays level. Your line moves up and down more.")
            action = TextPair("用自己舒服的音高慢慢说，尽量让亮线平一些。","Say it slowly at a comfortable pitch. Aim for a level line.")
        case .ending:
            focus = TextPair("收尾","Ending")
            finding = c.close ? TextPair("收尾方向和示范一致。","Your ending moves in the same direction.") :
                TextPair("最后一个音的方向和示范不同。","The last sound moves in a different direction.")
            let direction = CoachingResult.direction(c.model.ending ?? 0)
            if direction > 0 { action = TextPair("只练最后一个音，结束时轻轻向上抬。","Try just the last sound with a small lift at the end.") }
            else if direction < 0 { action = TextPair("只练最后一个音，结束时轻轻向下落。","Try just the last sound with a gentle fall at the end.") }
            else { action = TextPair("只练最后一个音，用平稳的声音收住。","Try just the last sound and keep it level.") }
        case .voicing:
            focus = TextPair("声音的连续性","Voice pattern")
            let sustained = (c.model.voicedFraction ?? 0) >= 0.5
            finding = c.close ? TextPair("这次的发声方式和示范更接近。","Your voicing is similar to the model.") :
                (sustained ? TextPair("示范的声音连贯，你的亮线断得较多。","The model has a continuous voice. Your line has more gaps.") :
                    TextPair("示范里很少有持续的亮线，你这次更明显。","Your line continues for longer than the model's."))
            action = sustained ? TextPair("试着轻轻哼出声音，保持连贯，再做一次口型。","Try a gentle, continuous hum and repeat the mouth movement.") :
                TextPair("看一次口型，再轻轻发出这个音，避免拖长尾音。","Watch the mouth cue. Repeat softly without a long ending.")
        case .texture:
            focus = TextPair("声音变化","Sound pattern")
            finding = c.close ? TextPair("这一段的声音变化已经接近示范。","This part now sounds more like the model.") :
                TextPair("框内的声音变化有差别，单靠录音无法确定原因。","The sound pattern differs in the box. The recording alone can't tell us why.")
            action = TextPair("保持手机距离，单独练这一小段，再把前后连起来。","Keep the same distance. Repeat this part on its own, then join it back in.")
        }
        var progress: TextPair?
        if let previous, let direction = c.change(since: previous) {
            if direction > 0 {
                progress = TextPair("这次的\(focus.zh)更接近示范了。","Closer to the model on this turn.")
            } else if direction < 0 {
                progress = TextPair("上一遍的\(focus.zh)更接近示范。","Your last turn was closer on this point.")
            } else {
                progress = TextPair("两遍的\(focus.zh)与示范的差距相近。","The two turns were about equally close on this point.")
            }
        }
        var heading = focus
        if let region = map.emphasis, region.upperBound - region.lowerBound < 0.79 {
            let mid = (region.lowerBound + region.upperBound) / 2
            let section: TextPair
            if mid < 0.34 { section = TextPair("开头", "Beginning") }
            else if mid > 0.66 { section = TextPair("收尾", "Ending") }
            else { section = TextPair("中间", "Middle") }
            if c.focus != .ending {
                heading = TextPair(section.zh + " · " + focus.zh, section.en + " · " + focus.en)
            }
        }
        return PronunciationResult(map: map, finding: finding, action: action, change: progress,
                                   focusName: heading, close: c.close && enough)
    }

    private static func motion(_ value: ToneShape.Motion?) -> TextPair {
        switch value {
        case .rise: return TextPair("向上走","rise")
        case .fall: return TextPair("向下走","fall")
        case .turn: return TextPair("先降后升","dip and rise")
        default: return TextPair("保持平稳","stay level")
        }
    }
}
