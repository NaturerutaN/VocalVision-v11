import Foundation

// Describe one observable aspect of a take. Pitch is relative to the speaker.
// Measure timing before DTW, because warping can conceal the pause being taught.
struct CoachingSample {
    let shape: ToneShape?
    let spread: Double?
    let duration: Double
    let pause: Double
    let pausePosition: Double
    let ending: Double?
    let clipped: Bool
    let voicedFraction: Double?

    var textures: [Double?] = []

    init(_ clip: LabClip) {
        let rows = clip.frames
        shape = ToneShape(rows)
        duration = clip.duration
        let peak = rows.map(\.rms).max() ?? 0
        let quiet = max(clip.activityFloor, peak * 0.055)
        let active = rows.filter { $0.rms >= quiet }
        voicedFraction = active.count >= 10 ? Double(active.filter { $0.pitch > 0 }.count) / Double(active.count) : nil
        let notes = active.map(\.pitch).filter { $0 >= 80 && $0 <= 900 }.sorted()
        if notes.count >= 18 && notes.count * 2 >= active.count {
            let p90 = Double(notes[notes.count * 9/10]), p10 = Double(notes[notes.count/10])
            let range = 12 * log2(p90/p10)
            spread = range < 10 ? range : nil
        } else { spread = nil }
        var gap = 0, longest = 0, end = 0
        for (i,row) in rows.enumerated() {
            if row.rms < quiet { gap += 1 }
            else {
                if gap > longest, i-gap >= 4, rows.count-i >= 4 {
                    longest=gap; end=i
                }
                gap=0
            }
        }
        pause = Double(longest)*0.01
        pausePosition = Double(end-longest/2)/Double(max(1,rows.count))
        clipped = !rows.isEmpty && rows.filter { $0.low <= -0.99 || $0.high >= 0.99 }.count > max(3,rows.count/5)
        // Compare two local medians in the last voiced stretch. Discard sparse,
        // octave-jumping estimates, and avoid crossing long unvoiced intervals.
        var pitches = [Double](), silence = 0
        for row in rows.reversed() {
            if row.pitch > 0 {
                pitches.append(Double(row.pitch)); silence=0
                if pitches.count == 36 { break }
            } else if !pitches.isEmpty {
                silence += 1
                if silence >= 4 { break }
            }
        }
        if pitches.count >= 12 {
            let n = pitches.count/3
            let early = pitches.suffix(n).sorted()[n/2]
            let late = pitches.prefix(n).sorted()[n/2]
            let steps = zip(pitches,pitches.dropFirst())
            let jumps = steps.filter { abs(log2($0.0/$0.1)) > 0.55 }.count
            let change = 12 * log2(late/early)
            ending = jumps == 0 && abs(change) < 12 ? change : nil
        } else { ending = nil }
    }
}

enum CoachingFocus: Equatable { case duration, pause, ending, voicing, tone, steady, texture(Int) }
struct CoachingResult {
    let model: CoachingSample
    let mine: CoachingSample
    let focus: CoachingFocus

    static func choose(_ model: CoachingSample, _ mine: CoachingSample, sentence: Bool,
                       usePitch: Bool, tone: Bool = false, expectedVoicing: Bool? = nil, repeatFocus: CoachingFocus?, textureIndex: Int? = nil) -> CoachingResult {
        let focus: CoachingFocus
        let pitchOK = usePitch && model.ending != nil && mine.ending != nil
        // Only coach sustained isolated sounds when the actual model supports
        // their expected voicing. Some system voices add an extra vowel.
        let voicingOK: Bool
        if let expectedVoicing, let observed = model.voicedFraction, mine.voicedFraction != nil {
            voicingOK = expectedVoicing ? observed >= 0.75 : observed <= 0.18
        } else { voicingOK = false }
        let toneOK = tone && model.shape != nil && mine.shape != nil
        let steadyOK = (!tone || toneOK) && !sentence && (model.spread ?? 99) < 2.5 && mine.spread != nil
        func available(_ previous: CoachingFocus) -> Bool {
            if case .texture(let k) = previous { return mine.textures.indices.contains(k) && mine.textures[k] != nil }
            return previous != .steady || steadyOK
        }
        if let previous = repeatFocus, available(previous), (previous != .ending || pitchOK) &&
            (previous != .voicing || voicingOK) && (previous != .tone || toneOK) {
            focus = previous
        }
        else if toneOK, let a = model.shape, let b = mine.shape,
                a.motion != b.motion || a.distance(to: b) > 1.6 { focus = .tone }
        else if voicingOK, let a = model.voicedFraction, let b = mine.voicedFraction, abs(a-b) >= 0.45 { focus = .voicing }
        else if sentence && mine.pause > max(0.22,model.pause+0.16) { focus = .pause }
        else if abs(mine.duration-model.duration) > max(0.12,0.3*model.duration) { focus = .duration }
        else if steadyOK, let a = model.spread, let b = mine.spread, b > a + 3 { focus = .steady }
        else if toneOK { focus = .tone }
        else if pitchOK, let a=model.ending, let b=mine.ending, abs(a-b)>2.5,
                Self.direction(a) != Self.direction(b) { focus = .ending }
        else if let k = textureIndex, mine.textures.indices.contains(k), mine.textures[k] != nil { focus = .texture(k) }
        else { focus = .duration }
        return CoachingResult(model:model,mine:mine,focus:focus)
    }

    static func direction(_ s: Double) -> Int { s > 1.5 ? 1 : (s < -1.5 ? -1 : 0) }
    func difference(_ sample: CoachingSample) -> Double? {
        switch focus {
        case .tone:
            guard let a = model.shape, let b = sample.shape else { return nil }
            return a.distance(to: b)
        case .steady:
            guard let x = model.spread, let y = sample.spread else { return nil }
            return max(0, y-x)
        case .texture(let k): return sample.textures.indices.contains(k) ? sample.textures[k] : nil
        case .duration: return abs(sample.duration-model.duration)
        case .pause: return abs(sample.pause-model.pause)
        case .voicing:
            guard let a = model.voicedFraction, let b = sample.voicedFraction else { return nil }
            return abs(a-b)
        case .ending:
            guard let a=sample.ending, let b=model.ending else { return nil }
            return abs(a-b)
        }
    }
    var close: Bool {
        switch focus {
        case .tone:
            guard let a = model.shape, let b = mine.shape else { return false }
            return a.motion == b.motion && a.distance(to: b) <= 1.6
        case .steady: return (difference(mine) ?? 99) <= 2
        case .texture: return (difference(mine) ?? 1) < 0.38
        case .duration: return abs(mine.duration-model.duration) <= max(0.10,model.duration*0.20)
        case .pause: return abs(mine.pause-model.pause) <= 0.12
        case .voicing: return (difference(mine) ?? 1) <= 0.25
        case .ending:
            guard let a=mine.ending, let b=model.ending else { return false }
            return Self.direction(a)==Self.direction(b)
        }
    }
    func change(since previous: CoachingSample) -> Int? {
        guard let old=difference(previous), let new=difference(mine) else { return nil }
        let threshold: Double
        switch focus {
        case .tone: threshold = 0.35
        case .ending, .steady: threshold = 0.8
        case .texture: threshold = 0.06
        case .voicing: threshold = 0.12
        default: threshold = 0.05
        }
        return old-new > threshold ? 1 : (new-old > threshold ? -1 : 0)
    }
}
