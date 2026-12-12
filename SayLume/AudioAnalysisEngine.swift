import Foundation

struct PreparedModel {
    let voice: ProjectedVoice
    let sample: CoachingSample
    let map: UnifiedPronunciationMap
    let target: LabTarget
}

struct AnalyzedTurn {
    let result: PronunciationResult
    let coach: CoachingResult
    let alignment: LabAlignment
    let onset: Double

    func cursor(_ seconds: Double, reference: Bool, modelOnset: Double) -> Double {
        let lane = result.map
        let start = reference ? modelOnset : onset
        let length = reference ? coach.model.duration : coach.mine.duration
        let phase = min(1,max(0,(seconds-start)/max(0.01,length)))
        if reference { return phase * lane.reference.end }
        if lane.elapsedTime { return phase * (lane.attempt?.end ?? 1) }
        return alignment.referencePhase(phase)
    }
}

enum AudioAnalysisEngine {
    enum Failure: Error { case silence, clipped, reference }

    static func prepare(url: URL, target: LabTarget) throws -> PreparedModel {
        let clip = LabClip(try LabStream.read(url))
        guard !clip.frames.isEmpty else { throw Failure.reference }
        let voice = ProjectedVoice(clip)
        return PreparedModel(voice: voice, sample: CoachingSample(clip),
                             map: UnifiedMapGenerator.generate(model: voice), target: target)
    }

    static func preview(_ clip: LabClip, model: PreparedModel) -> UnifiedPronunciationMap {
        guard !clip.frames.isEmpty else { return model.map }
        return UnifiedMapGenerator.generate(model: model.voice, take: ProjectedVoice(clip))
    }

    static func compare(_ clip: LabClip, model: PreparedModel,
                        previous: CoachingResult?) throws -> AnalyzedTurn {
        let item = model.target.item
        let active = clip.frames.lazy.filter { $0.rms > clip.activityFloor }.count
        guard active >= (item.isShortBurstSound ? 2 : 8) else { throw Failure.silence }
        var mine = CoachingSample(clip)
        guard !mine.clipped else { throw Failure.clipped }
        let take = ProjectedVoice(clip)
        let fusion = FeatureFusion(model: model.voice, take: take)
        mine.textures = fusion.textures
        var isolated: Bool?
        if item.kind == .sound {
            switch item.focusSound {
            case "m","n","v","z","ʒ": isolated = true
            case "f","s","ʃ": isolated = false
            default: break
            }
        }
        let tone = model.target.tone != nil
        let retry: CoachingFocus? = previous.flatMap { $0.close ? nil : $0.focus }
        let coach = CoachingResult.choose(model.sample, mine, sentence: item.kind == .sentence,
                                          usePitch: item.kind != .sound && !tone, tone: tone,
                                          expectedVoicing: isolated, repeatFocus: retry,
                                          textureIndex: tone ? nil : fusion.textureIndex)
        let map = UnifiedMapGenerator.generate(model: model.voice, take: take, fusion: fusion, coach: coach)
        let result = FeedbackEngine.make(map: map, coach: coach, previous: previous?.mine, tone: tone)
        return AnalyzedTurn(result: result, coach: coach, alignment: fusion.alignment, onset: clip.onset)
    }
}
