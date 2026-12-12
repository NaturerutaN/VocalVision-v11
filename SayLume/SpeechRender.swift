import AVFoundation

final class SpeechRender {
    let synth = AVSpeechSynthesizer()
    let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString+".caf")
    private var file: AVAudioFile?
    private var finished = false
    private let lock = NSLock()

    func start(_ target: LabTarget, complete: @escaping (URL?) -> Void) {
        let spoken = target.spoken
        let utterance: AVSpeechUtterance
        if let ipa = target.ipa, !ipa.isEmpty {
            let annotated = NSAttributedString(string:spoken,attributes:[NSAttributedString.Key(rawValue:AVSpeechSynthesisIPANotationAttribute):ipa])
            utterance = AVSpeechUtterance(attributedString:annotated)
        } else { utterance = AVSpeechUtterance(string:spoken) }
        let fallback = target.language == "en-GB" ? AVSpeechSynthesisVoice(language: "en-US") : nil
        guard let voice = AVSpeechSynthesisVoice(language: target.language) ?? fallback else { complete(nil); return }
        utterance.rate = target.item.kind == .sentence ? 0.43 : 0.34
        utterance.voice = voice
        synth.write(utterance) { [weak self] buffer in
            guard let self else { return }
            self.lock.lock(); defer { self.lock.unlock() }
            guard !self.finished else { return }
            do {
                guard let pcm = buffer as? AVAudioPCMBuffer else { throw CocoaError(.fileReadCorruptFile) }
                if pcm.frameLength == 0 {
                    let ok = self.file != nil
                    self.finished = true; self.file = nil; complete(ok ? self.url : nil)
                } else {
                    if self.file == nil {
                        self.file = try AVAudioFile(forWriting:self.url,settings:pcm.format.settings,
                            commonFormat:pcm.format.commonFormat,interleaved:pcm.format.isInterleaved)
                    }
                    try self.file?.write(from:pcm)
                }
            } catch { self.finished = true; self.file = nil; complete(nil) }
        }
    }
    deinit { try? FileManager.default.removeItem(at:url) }
}

