import AVFoundation

/// Enqueue each buffer once. Finalization drains the same stream as the live
/// preview, including the short tail, before publishing a comparison.
final class PracticeFeed {
    private let queue = DispatchQueue(label: "VocalVision.practice", qos: .userInitiated)
    private let model: PreparedModel
    private let previous: CoachingResult?
    private let preview: (UnifiedPronunciationMap) -> Void
    private let completion: (Result<AnalyzedTurn, Error>) -> Void
    private var stream: LabStream?
    private var frames = [LabFrame]()
    private var next = 8
    private var finished = false
    private var invalid = false

    init(model: PreparedModel, previous: CoachingResult?,
         preview: @escaping (UnifiedPronunciationMap) -> Void,
         completion: @escaping (Result<AnalyzedTurn, Error>) -> Void) {
        self.model = model
        self.previous = previous
        self.preview = preview
        self.completion = completion
    }

    func accept(_ buffer: AVAudioPCMBuffer) {
        let values = LabStream.mono(buffer), rate = buffer.format.sampleRate
        queue.async { [self] in
            guard !finished, !invalid, frames.count < 2100 else { return }
            if stream == nil { stream = LabStream(rate: rate) }
            guard let stream, stream.rate == rate, (8000...192000).contains(rate) else {
                invalid = true
                return
            }
            frames.append(contentsOf: stream.append(values))
            if frames.count >= next {
                next = frames.count + (frames.count > 700 ? 20 : 10)
                preview(AudioAnalysisEngine.preview(LabClip(frames), model: model))
            }
        }
    }

    func finish() {
        queue.async { [self] in
            guard !finished else { return }
            finished = true
            if invalid { completion(.failure(CocoaError(.fileReadCorruptFile))); return }
            if let stream { frames.append(contentsOf: stream.append([], finish: true)) }
            let clip = LabClip(frames)
            completion(Result { try AudioAnalysisEngine.compare(clip, model: model, previous: previous) })
        }
    }
}
