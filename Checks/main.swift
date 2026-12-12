import Foundation

// Compile on macOS against the actual streaming and alignment implementations.
func frames(_ input: [Float], chunks: Int) -> [LabFrame] {
    let stream = LabStream(rate:8000)
    var output = [LabFrame]()
    for start in stride(from:0,to:input.count,by:chunks) {
        output += stream.append(Array(input[start..<min(input.count,start+chunks)]))
    }
    return output + stream.append([],finish:true)
}
for length in [0,1,79,80,199,200,201,8000] {
    let x = (0..<length).map { Float(0.5*sin(2*Double.pi*440*Double($0)/8000)) }
    let a=frames(x,chunks:71), b=frames(x,chunks:2048)
    precondition(a.count == (length+79)/80)
    precondition(a.map(\.bins) == b.map(\.bins))
}
let base=URL(fileURLWithPath:"SayLume/Resources/References")
let a=LabClip(try LabStream.read(base.appendingPathComponent("0_jackson_0.wav")))
let b=LabClip(try LabStream.read(base.appendingPathComponent("1_jackson_0.wav")))
precondition(!a.frames.isEmpty && !b.frames.isEmpty)
let identity=LabAlignment.match(a,a), different=LabAlignment.match(a,b)
for i in 0...100 {
    let t=Double(i)/100
    precondition(abs(identity.takePhase(t)-t)<0.001)
    precondition(different.takePhase(t)>=different.takePhase(max(0,t-0.01)))
}
precondition(LabClip(frames([Float](repeating:0,count:800),chunks:80)).frames.isEmpty)
print("Swift stream chunk boundaries, silence trimming and DTW identity/monotonicity passed.")

func take(_ count: Int, pause: Range<Int> = 0..<0, hz: Double = 200, slope: Double = 0) -> CoachingSample {
    let rows: [LabFrame] = (0..<count).map { i in
        let silent = pause.contains(i)
        let pitch = hz * pow(2, slope * Double(i) / Double(count) / 12)
        return LabFrame(bins: [], low: -0.2, high: 0.2, rms: silent ? 0 : 0.1,
                        pitch: silent ? 0 : Float(pitch), centroid: 1000)
    }
    return CoachingSample(LabClip(rows))
}
let model = take(60)
let early = take(28)
let second = CoachingResult.choose(model,take(57),sentence:false,usePitch:true,repeatFocus:.duration)
precondition(second.close && second.change(since:early) == 1)
let pause = CoachingResult.choose(model,take(90,pause:25..<55),sentence:true,usePitch:true,repeatFocus:nil)
precondition(pause.focus == .pause && !pause.close && abs(pause.mine.pause-0.30)<0.001)
let rising = take(30,hz:220,slope:8)
let falling = take(30,hz:150,slope:-8)
let pitch = CoachingResult.choose(rising,falling,sentence:false,usePitch:true,repeatFocus:nil)
precondition(pitch.focus == .ending && !pitch.close)
let sameShape = CoachingResult.choose(rising,take(30,hz:135,slope:8),sentence:false,usePitch:true,repeatFocus:.ending)
precondition(sameShape.close)
let breath = take(60,hz:0)
let vibration = CoachingResult.choose(model,breath,sentence:false,usePitch:false,expectedVoicing:true,repeatFocus:nil)
precondition(vibration.focus == .voicing && !vibration.close)
let weakModel = CoachingResult.choose(breath,model,sentence:false,usePitch:false,expectedVoicing:true,repeatFocus:nil)
precondition(weakModel.focus != .voicing)
precondition(CoachingResult.choose(rising,breath,sentence:false,usePitch:true,repeatFocus:.ending).focus != .ending)
print("Coaching checks passed for timing, internal pauses, pitch direction, voicing and retries.")


let expectedMotions: [ToneShape.Motion] = [.level, .rise, .turn, .fall]
for syllable in ["ma", "ba"] {
    for index in 1...4 {
        let file = base.appendingPathComponent("\(syllable)\(index).mp3")
        let clip = LabClip(try LabStream.read(file))
        let measurement = CoachingSample(clip)
        precondition(measurement.shape?.motion == expectedMotions[index-1], file.lastPathComponent)
        precondition(clip.frames.allSatisfy { $0.mfcc.count == 12 && $0.mel.count == 24 })
        let repeated = CoachingResult.choose(measurement,measurement,sentence:false,usePitch:false,
                                              tone:true,repeatFocus:nil)
        precondition(repeated.close && repeated.focus == .tone)
    }
}
let differentTone = CoachingResult.choose(rising, falling, sentence:false, usePitch:false,
                                           tone:true,repeatFocus:nil)
precondition(differentTone.focus == .tone && !differentTone.close)
let unvoiced = CoachingResult.choose(rising,breath,sentence:false,usePitch:false,tone:true,repeatFocus:.tone)
precondition(unvoiced.focus == .duration)
print("Eight Mandarin recordings, contour changes and insufficient pitch passed.")

// End-to-end checks of the renderer input, feedback, retry and failure gates.
// Only test code reuses model recordings as attempts.
let mia = try AudioAnalysisEngine.prepare(url: base.appendingPathComponent("ma3.mp3"),
                                          target: LabTarget.mandarin[2])
let ma4 = LabClip(try LabStream.read(base.appendingPathComponent("ma4.mp3")))
let changeTone = try AudioAnalysisEngine.compare(ma4, model: mia, previous: nil)
let matchTone = try AudioAnalysisEngine.compare(mia.voice.clip, model: mia, previous: changeTone.coach)
precondition(changeTone.coach.focus == .tone && !changeTone.result.close)
precondition(changeTone.result.map.emphasis != nil)
precondition(matchTone.result.map.emphasis == nil && matchTone.result.close)
precondition(matchTone.result.change != nil)
precondition(matchTone.result.map.reference.cells == matchTone.result.map.attempt?.cells)
precondition(matchTone.result.map.reference.contour == matchTone.result.map.attempt?.contour)
precondition(mia.map.attempt == nil && mia.map.reference.cells.count == 112)
precondition(mia.map.reference.cells.allSatisfy { $0.count == 24 })
for x in [changeTone,matchTone] {
    let card = x.result
    precondition(!card.action.zh.isEmpty && !card.action.en.isEmpty)
    precondition(!card.finding.zh.isEmpty && !card.finding.en.isEmpty)
    precondition(!card.map.elapsedTime)
    if let span = card.map.emphasis { precondition(span.lowerBound >= 0 && span.upperBound <= 1) }
}
let digitModel = try AudioAnalysisEngine.prepare(url: base.appendingPathComponent("0_jackson_0.wav"),
                                                 target: LabTarget.digits[0])
let twice = LabClip(a.frames + a.frames, trim:false)
let delayed = try AudioAnalysisEngine.compare(twice, model: digitModel, previous: nil)
precondition(delayed.coach.focus == .duration)
precondition(delayed.result.map.elapsedTime)
precondition(abs(delayed.result.map.reference.end - 0.5) < 0.01)
precondition(delayed.result.map.emphasis != nil)
let lost = LabClip([])
do {
    _ = try AudioAnalysisEngine.compare(lost, model: digitModel, previous:nil)
    preconditionFailure("Silence was accepted")
} catch AudioAnalysisEngine.Failure.silence {}
let over = LabFrame(bins: [], low: -1, high: 1, rms: 0.8, pitch: 200, centroid: 200)
do {
    _ = try AudioAnalysisEngine.compare(LabClip(Array(repeating: over, count: 40)), model: digitModel, previous:nil)
    preconditionFailure("Clipped take was accepted")
} catch AudioAnalysisEngine.Failure.clipped {}
print("Unified map, matched lanes, highlighted tone, bilingual feedback, retry, duration and invalid turns passed.")
