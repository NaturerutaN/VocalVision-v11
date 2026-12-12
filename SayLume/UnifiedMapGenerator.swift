import Foundation

enum UnifiedMapGenerator {
    // Use actual time whenever stretching would erase the evidence (a pause
    // or early ending). Otherwise both lanes share the reference's time axis.
    static func generate(model: ProjectedVoice, take: ProjectedVoice? = nil,
                         fusion: FeatureFusion? = nil, coach: CoachingResult? = nil) -> UnifiedPronunciationMap {
        let useTime = fusion?.alignment.phases.isEmpty != false ||
            coach?.focus == .duration || coach?.focus == .pause
        let length = max(0.01, max(model.clip.duration, take?.clip.duration ?? 0))
        let refEnd = useTime ? model.clip.duration / length : 1
        let first = lane(model, end: refEnd, path: nil)
        let second = take.map { voice in
            lane(voice, end: useTime ? voice.clip.duration / length : 1,
                 path: useTime ? nil : fusion?.alignment)
        }
        var highlight: ClosedRange<Double>?
        if let coach, !coach.close {
            switch coach.focus {
            case .duration:
                let low = min(coach.model.duration, coach.mine.duration) / length
                highlight = min(low, 0.94)...1
            case .pause:
                let sample = coach.mine.pause >= coach.model.pause ? coach.mine : coach.model
                let mid = sample.duration * sample.pausePosition / length
                let half = max(0.04, sample.pause / (2 * length))
                highlight = max(0,mid-half)...min(1,mid+half)
            case .tone:
                highlight = fusion?.pitchRegion
                if highlight == nil, let a = coach.model.shape, let b = coach.mine.shape {
                    let errors = zip(a.steps,b.steps).map { abs($0.0 - $0.1) }
                    if let index = errors.indices.max(by: { errors[$0] < errors[$1] }) {
                        highlight = a.spans[index]
                    }
                }
            case .ending:
                if let last = first.contour.lastIndex(where: { $0 != nil }) {
                    let right = Double(last+1) / Double(first.contour.count)
                    highlight = max(0,right-0.32)...right
                }
            case .texture(let i): highlight = (Double(i)/6)...(Double(i+2)/6)
            case .steady: highlight = fusion?.pitchRegion ?? (0...1)
            case .voicing: highlight = 0...1
            }
        }
        return UnifiedPronunciationMap(reference: first, attempt: second, emphasis: highlight, elapsedTime: useTime)
    }

    private static func lane(_ voice: ProjectedVoice, end: Double,
                             path: LabAlignment?) -> UnifiedPronunciationMap.Lane {
        let columns = 112
        var cells = [[UInt8]](), curve = [Double?]()
        let n = voice.clip.frames.count
        for col in 0..<columns {
            let x = (Double(col)+0.5) / Double(columns)
            guard n > 0, x <= end else {
                cells.append([])
                curve.append(nil)
                continue
            }
            let phase = min(1, x / end)
            let location = (path?.takePhase(phase) ?? phase) * Double(n-1)
            let i = Int(location), j = min(n-1,i+1)
            let fraction = Float(location - Double(i))
            var cell = [UInt8]()
            cell.reserveCapacity(24)
            for b in 0..<24 {
                let left = voice.ink[i*25+b], right = voice.ink[j*25+b]
                let energy = left + fraction * (right-left)
                cell.append(UInt8(clamping: Int((energy*255).rounded())))
            }
            cells.append(cell)
            let marker = voice.ink[(fraction > 0.5 ? j : i)*25+24]
            curve.append(marker < 0 ? nil : Double(marker))
        }
        return .init(cells: cells, contour: curve, end: end)
    }
}
