import AVFoundation
import Foundation

struct LabFrame {
    let bins: [Float]
    let low: Float
    let high: Float
    let rms: Float
    let pitch: Float
    let centroid: Float
    var mel: [Float] = []
    var mfcc: [Float] = []
    var formants: [Float] = []
}

// A stream owns its overlap and sample clock for one recording.
final class LabStream {
    private var pending = [Float]()
    private var position = 0
    let rate: Double
    init(rate: Double) { self.rate = rate }

    func append(_ values: [Float], finish: Bool = false) -> [LabFrame] {
        pending.append(contentsOf: values)
        let width = max(1, Int((rate * 0.025).rounded()))
        let hop = max(1, Int((rate * 0.010).rounded()))
        var output = [LabFrame]()
        while pending.count - position >= width || (finish && position < pending.count) {
            let end = min(pending.count, position + width)
            var source = Array(pending[position..<end])
            source.append(contentsOf: repeatElement(0, count: width - source.count))
            var window = [Float](repeating: 0, count: 200)
            sl_window(source, Int32(width), rate, &window)
            var bins = [Float](repeating: 0, count: 257)
            var pitch: Float = 0, rms: Float = 0, centroid: Float = 0
            sl_spectrum(window, &bins, &pitch, &rms, &centroid)
            var mel = [Float](repeating: 0, count: 24)
            var cepstrum = [Float](repeating: 0, count: 12)
            var formants = [Float]()
            sl_mel(bins, &mel, &cepstrum)
            if pitch > 0, pitch < 500, rms > 0.004 {
                formants = [Float](repeating: 0, count: 3)
                sl_formants(window, &formants)
            }
            let wave = window.prefix(80)
            output.append(LabFrame(bins: bins, low: wave.min() ?? 0, high: wave.max() ?? 0,
                                   rms: rms, pitch: pitch, centroid: centroid,
                                   mel: mel, mfcc: cepstrum, formants: formants))
            position += hop
        }
        pending.removeFirst(min(position, pending.count))
        position = 0
        return output
    }

    static func read(_ url: URL) throws -> [LabFrame] {
        let file = try AVAudioFile(forReading: url, commonFormat: .pcmFormatFloat32, interleaved: false)
        let format = file.processingFormat
        guard let buf = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 4096),
              format.channelCount > 0, format.channelCount <= 8, (8000...192000).contains(format.sampleRate),
              file.length > 0, Double(file.length) / format.sampleRate <= 22 else { return [] }
        let stream = LabStream(rate: format.sampleRate)
        var frames = [LabFrame]()
        while file.framePosition < file.length {
            try Task.checkCancellation()
            try file.read(into: buf, frameCount: 4096)
            guard buf.frameLength > 0 else { break }
            frames += stream.append(mono(buf))
        }
        frames += stream.append([], finish: true)
        return frames
    }

    static func mono(_ buffer: AVAudioPCMBuffer) -> [Float] {
        guard let channels = buffer.floatChannelData else { return [] }
        let n = Int(buffer.frameLength), count = Int(buffer.format.channelCount)
        let interleaved = buffer.format.isInterleaved
        var result = [Float](repeating: 0, count: n)
        for c in 0..<count {
            for i in 0..<n {
                let sample = interleaved ? channels[0][i*count+c] : channels[c][i]
                if sample.isFinite { result[i] += min(1, max(-1, sample)) / Float(count) }
            }
        }
        return result
    }
}

struct LabClip {
    let frames: [LabFrame]
    let onset: Double
    let activityFloor: Float
    var duration: Double { Double(frames.count) / 100 }
    init(_ all: [LabFrame], trim: Bool = true) {
        // Use the lower energy tail only when it separates from speech.
        // Trim outside the utterance, retaining pauses for timing feedback.
        let levels = all.map(\.rms)
        let peak = levels.max() ?? 0
        var floor = max(Float(0.0015), peak * 0.035)
        if trim && levels.count > 35 {
            let noise = levels.sorted()[levels.count / 10]
            if noise < peak * 0.36 { floor = max(floor, min(peak * 0.34, 2.5 * noise)) }
        }
        activityFloor = floor
        guard trim else { frames = all; onset = 0; return }
        // Reject isolated edge clicks (e.g. recorder start or MP3 padding).
        // For genuinely short bursts retain the shorter unambiguous span.
        let starts = 0..<max(0, levels.count - 2)
        func sustained(_ i: Int) -> Bool {
            levels[i] > floor && levels[i + 1] > floor && levels[i + 2] > floor
        }
        if let first = starts.first(where: sustained), let last = starts.last(where: sustained) {
            frames = Array(all[first...(last + 2)])
            onset = Double(first) / 100
        } else if let first = levels.firstIndex(where: { $0 > floor }),
                  let last = levels.lastIndex(where: { $0 > floor }), last - first < 3 {
            frames = Array(all[first...last])
            onset = Double(first) / 100
        } else {
            frames = []
            onset = 0
        }
    }
    func index(_ phase: Double) -> Int {
        min(max(0, frames.count - 1), max(0, Int((phase * Double(max(0, frames.count-1))).rounded())))
    }
}
