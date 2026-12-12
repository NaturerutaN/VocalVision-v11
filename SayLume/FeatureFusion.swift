import Foundation

/// Analysis-only objects. Reference features are cached for the exercise.
struct ProjectedVoice {
    let clip: LabClip
    let rows: [Float]
    let ink: [Float]

    init(_ clip: LabClip) {
        self.clip = clip
        let n = clip.frames.count
        var buffer = [Float]()
        buffer.reserveCapacity(41*n)
        for frame in clip.frames {
            buffer.append(frame.rms)
            buffer.append(frame.pitch)
            buffer += frame.mel.count == 24 ? frame.mel : Array(repeating: -80, count: 24)
            buffer += frame.mfcc.count == 12 ? frame.mfcc : Array(repeating: 0, count: 12)
            buffer += frame.formants.count == 3 ? frame.formants : [0,0,0]
        }
        var image = [Float](repeating: 0, count: 25*n)
        if n > 0 { vv_project(buffer, Int32(n), clip.activityFloor, &image) }
        rows = buffer
        ink = image
    }
}

struct FeatureFusion {
    let alignment: LabAlignment
    let pitchRegion: ClosedRange<Double>?
    let textureIndex: Int?
    let textures: [Double?]

    init(model: ProjectedVoice, take: ProjectedVoice) {
        let a = model.clip, b = take.clip
        let path = LabAlignment.match(a,b)
        alignment = path
        var output = [Float](repeating: -1, count: 11)
        if !path.phases.isEmpty {
            let pairs = a.frames.indices.map { index -> Int32 in
                let t = Double(index) / Double(max(1, a.frames.count - 1))
                return Int32(b.index(path.takePhase(t)))
            }
            vv_regions(model.rows, take.rows, model.ink, take.ink, pairs,
                       Int32(a.frames.count), Int32(b.frames.count), &output)
        }
        textures = output.suffix(5).map { $0 >= 0 ? Double($0) : nil }
        textureIndex = output[0] < 0 ? nil : Int((output[0]*6).rounded())
        if output[3] >= 0 {
            pitchRegion = Double(output[3])...Double(output[4])
        } else { pitchRegion = nil }
    }
}
