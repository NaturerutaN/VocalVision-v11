import Foundation

// Constrained DTW on Mel cepstra excluding C0. The map is for
// visual navigation, and is not a probability that a pronunciation is correct.
struct LabAlignment {
    var phases: [Double] = []
    func takePhase(_ phase: Double) -> Double {
        guard phases.count > 1 else { return phase }
        let pos = min(1,max(0,phase))*Double(phases.count-1)
        let a = Int(pos), b = min(a+1,phases.count-1)
        let mapped = phases[a]+(phases[b]-phases[a])*(pos-Double(a))
        return abs(mapped-phase) < 1e-10 ? phase : mapped
    }
    func referencePhase(_ take: Double) -> Double {
        guard phases.count > 1 else { return take }
        let idx = phases.firstIndex(where: { $0 >= take }) ?? phases.count-1
        return Double(idx)/Double(phases.count-1)
    }
    static func match(_ ref: LabClip,_ take: LabClip) -> LabAlignment {
        guard ref.frames.count >= 3, take.frames.count >= 3 else { return LabAlignment() }
        func descriptors(_ clip: LabClip) -> [[Float]] {
            let count = min(240, clip.frames.count)
            return (0..<count).map { i in
                let phase = Double(i) / Double(count - 1)
                return clip.frames[clip.index(phase)].mfcc
            }
        }
        let a=descriptors(ref), b=descriptors(take), n=a.count, m=b.count
        guard a.allSatisfy({ $0.count == 12 }), b.allSatisfy({ $0.count == 12 }) else {
            return LabAlignment()
        }
        var prev=[Float](repeating:.infinity,count:m+1); prev[0]=0
        var steps=[UInt8](repeating:0,count:n*m)
        for i in 0..<n {
            var row=[Float](repeating:.infinity,count:m+1)
            for j in 0..<m {
                let rel=abs(Double(i)/Double(n-1)-Double(j)/Double(m-1))
                guard rel <= 0.18+1/Double(min(n,m)-1) else { continue }
                let cost=zip(a[i],b[j]).reduce(Float.zero){ $0+abs($1.0-$1.1) }/Float(a[i].count)
                var best=prev[j], step:UInt8=0
                if prev[j+1]+4 < best { best=prev[j+1]+4; step=1 }
                if row[j]+4 < best { best=row[j]+4; step=2 }
                row[j+1]=cost+best; steps[i*m+j]=step
            }
            prev=row
        }
        guard prev[m].isFinite else { return LabAlignment() }
        var i=n-1,j=m-1
        var indices=[Double](repeating:0,count:n),counts=[Int](repeating:0,count:n)
        while i>=0 && j>=0 {
            indices[i]+=Double(j); counts[i]+=1
            switch steps[i*m+j] {
            case 1: i-=1
            case 2: j-=1
            default: i-=1;j-=1
            }
        }
        var phases=zip(indices,counts).map { $0/Double(max(1,$1))/Double(m-1) }
        phases[0]=0; phases[n-1]=1
        return LabAlignment(phases:phases)
    }
}
