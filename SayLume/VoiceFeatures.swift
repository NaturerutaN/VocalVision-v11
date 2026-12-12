import Foundation

private extension Array where Element == Double {
    var median: Double? {
        guard !isEmpty else { return nil }
        let values = sorted()
        return (values[(count - 1) / 2] + values[count / 2]) / 2
    }
}

// Use medians of voiced intervals so microphone gain and a speaker's habitual
// pitch do not decide the result. Preserve a low turning point between the ends.
struct ToneShape {
    let steps: [Double]
    let spans: [ClosedRange<Double>]

    init?(_ frames: [LabFrame]) {
        let voiced = frames.indices.compactMap { i -> (index: Int, pitch: Double)? in
            let row = frames[i]
            guard row.pitch >= 80, row.pitch <= 900, row.rms > 0.003 else { return nil }
            return (i, 12 * log2(Double(row.pitch)))
        }
        guard voiced.count >= 15, voiced.count * 3 >= frames.count,
              let baseline = voiced.map({ $0.pitch }).median else { return nil }
        let reliable = voiced.filter { abs($0.pitch - baseline) < 10 }
        guard reliable.count >= 15, reliable.count * 5 >= voiced.count * 4 else { return nil }
        var shape = [Double](), regions = [ClosedRange<Double>]()
        for i in 0..<5 {
            let from = reliable.count * i / 5
            let to = reliable.count * (i + 1) / 5
            guard let value = reliable[from..<to].map({ $0.pitch }).median else { return nil }
            shape.append(value - baseline)
            let start = Double(reliable[from].index) / Double(frames.count)
            let end = Double(reliable[to-1].index+1) / Double(frames.count)
            regions.append(start...end)
        }
        steps = shape
        spans = regions
    }

    enum Motion { case rise, fall, turn, level }
    var motion: Motion {
        let low = steps[1...3].min() ?? 0
        if steps[0] - low > 1.6 && steps[4] - low > 1.6 { return .turn }
        if steps[4] - steps[0] > 1.5 { return .rise }
        if steps[0] - steps[4] > 1.5 { return .fall }
        return .level
    }
    func distance(to other: ToneShape) -> Double {
        zip(steps, other.steps).reduce(0.0) { $0 + abs($1.0 - $1.1) } / 5
    }
}

