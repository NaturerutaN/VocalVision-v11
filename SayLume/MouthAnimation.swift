import Combine
import AVFoundation
import Foundation
import SwiftUI
import UIKit

enum MouthAnimationKind {
    case front
    case side

    var assetPrefix: String {
        switch self {
        case .front: return "MouthFront"
        case .side: return "MouthSide"
        }
    }
}

private enum MouthFrameCache {
    static let images: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        cache.countLimit = 96
        return cache
    }()
}

struct LocalMouthAnimationView: View {
    let symbol: String
    let kind: MouthAnimationKind
    let isPlaying: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let frameCount = 8

    var body: some View {
        TimelineView(.animation(
            minimumInterval: 1.0 / 10.0,
            paused: !isPlaying || reduceMotion
        )) { timeline in
            Canvas { context, size in
                let frameIndex = isPlaying && !reduceMotion
                    ? Int(timeline.date.timeIntervalSinceReferenceDate * 10) % frameCount
                    : 0
                guard let frame = frameImage(index: frameIndex) else { return }
                let frameSize = frame.size
                let scale = max(
                    size.width / max(1, frameSize.width),
                    size.height / max(1, frameSize.height)
                )
                let drawSize = CGSize(
                    width: frameSize.width * scale,
                    height: frameSize.height * scale
                )
                let rect = CGRect(
                    x: (size.width - drawSize.width) / 2,
                    y: (size.height - drawSize.height) / 2,
                    width: drawSize.width,
                    height: drawSize.height
                )
                context.draw(Image(uiImage: frame), in: rect)
            }
        }
        .accessibilityHidden(true)
    }

    private func frameImage(index: Int) -> UIImage? {
        let name = "\(kind.assetPrefix)-\(assetSlug(symbol))"
        let cacheKey = "\(name)-\(max(0, min(frameCount - 1, index)))" as NSString
        if let cached = MouthFrameCache.images.object(forKey: cacheKey) {
            return cached
        }
        guard let sheet = UIImage(named: name)?.cgImage else { return nil }
        let width = sheet.width / frameCount
        guard width > 0 else { return nil }
        let crop = CGRect(
            x: CGFloat(max(0, min(frameCount - 1, index)) * width),
            y: 0,
            width: CGFloat(width),
            height: CGFloat(sheet.height)
        )
        guard let image = sheet.cropping(to: crop) else { return nil }
        let frame = UIImage(cgImage: image, scale: 1, orientation: .up)
        MouthFrameCache.images.setObject(frame, forKey: cacheKey)
        return frame
    }

    private func assetSlug(_ symbol: String) -> String {
        switch symbol {
        case "θ": return "th"
        case "ð": return "dh"
        case "ʃ": return "sh"
        case "ʒ": return "zh"
        case "tʃ": return "ch"
        case "dʒ": return "jh"
        case "ŋ": return "ng"
        case "j": return "y"
        default: return symbol
        }
    }
}
