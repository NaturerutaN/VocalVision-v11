import AVFoundation
import Combine

@MainActor
final class PracticeSession: ObservableObject {
    enum State { case loading, ready, asking, recording, comparing }
    enum Issue { case reference, microphone, silence, clipped, interrupted, read, playback }
    enum Playing { case model, mine, watch }
    private struct Turn {
        let analysis: AnalyzedTurn
        let url: URL
    }

    @Published private(set) var state = State.loading
    @Published private(set) var issue: Issue?
    @Published private(set) var showingPrevious = false
    @Published private(set) var playing: Playing?
    @Published private(set) var cursor: Double?
    @Published private(set) var seconds = 0
    @Published private(set) var completions = 0
    @Published private var live: UnifiedPronunciationMap?

    private let recorder = VoiceRecorder()
    private var observers = Set<AnyCancellable>()
    private var reference: PreparedModel?
    private var referenceURL: URL?
    private var render: SpeechRender?
    private var timeout: Task<Void,Never>?
    private var reading: Task<Void,Never>?
    private var playbackTask: Task<Void,Never>?
    private var player: AVAudioPlayer?
    private var generation = UUID()
    private var recordingID = UUID()
    private var previous: Turn?
    private var latest: Turn?

    private var selected: Turn? { showingPrevious ? previous : latest }
    var busy: Bool { state != .ready }
    var hasPrevious: Bool { previous != nil }
    var hasModel: Bool { reference != nil }
    var microphoneDenied: Bool { AVAudioApplication.shared.recordPermission == .denied }
    var result: PronunciationResult? { state == .ready ? selected?.analysis.result : nil }
    var map: UnifiedPronunciationMap? { result?.map ?? live ?? reference?.map }
    var hasRecording: Bool { latest != nil }
    var retryCue: PracticeText? { state == .recording ? latest?.analysis.result.action : nil }

    init() {
        recorder.$isRecording.dropFirst().sink { [weak self] active in
            guard let self else { return }
            if active { self.state = .recording }
            else if self.state == .recording { self.state = .comparing }
        }.store(in: &observers)
        recorder.$errorMessage.compactMap { $0 }.sink { [weak self] _ in
            guard let self else { return }
            self.recordingID = UUID()
            self.recorder.practiceFeed = nil
            self.live = nil
            self.issue = .microphone
            self.state = .ready
        }.store(in: &observers)
        recorder.$elapsed.map { Int($0) }.removeDuplicates().sink { [weak self] elapsed in
            self?.seconds = elapsed
        }.store(in: &observers)
    }

    func load(_ target: LabTarget, speaker: String) {
        reset()
        let id = generation
        if let file = target.tone {
            accept(Bundle.main.url(forResource: file, withExtension: "mp3"), target, id)
        } else if let digit = target.digit {
            accept(Bundle.main.url(forResource: "\(digit)_\(speaker)_0", withExtension: "wav"), target, id)
        } else {
            let job = SpeechRender()
            render = job
            job.start(target) { [weak self] url in
                Task { @MainActor in self?.accept(url, target, id) }
            }
            timeout = Task { [weak self] in
                try? await Task.sleep(nanoseconds: 10_000_000_000)
                guard !Task.isCancelled, let self, self.generation == id, self.state == .loading else { return }
                self.generation = UUID()
                self.render?.synth.stopSpeaking(at: .immediate)
                self.render = nil
                self.issue = .reference
                self.state = .ready
            }
        }
    }

    private func accept(_ url: URL?, _ target: LabTarget, _ id: UUID) {
        guard id == generation else { return }
        guard let url else { issue = .reference; state = .ready; return }
        reading = Task { [weak self] in
            let model = await Task.detached(priority: .userInitiated) {
                try? AudioAnalysisEngine.prepare(url: url, target: target)
            }.value
            guard let self, id == self.generation, !Task.isCancelled else { return }
            self.timeout?.cancel()
            self.reference = model
            self.referenceURL = url
            if model == nil { self.issue = .reference }
            self.state = .ready
        }
    }

    func record() {
        guard state == .ready, let reference else { return }
        stopPlayback()
        showingPrevious = false
        recorder.clear()
        recordingID = UUID()
        let id = recordingID
        issue = nil
        live = nil
        state = .asking
        recorder.practiceFeed = PracticeFeed(model: reference, previous: latest?.analysis.coach) { [weak self] map in
            Task { @MainActor in
                guard let self, self.recordingID == id, self.state == .recording else { return }
                self.live = map
            }
        } completion: { [weak self] value in
            Task { @MainActor in
                guard let self, self.recordingID == id, self.state == .comparing else { return }
                self.commit(value)
            }
        }
        recorder.start(duration: 20)
    }

    func finish() {
        guard state == .recording else { return }
        recorder.stop()
    }

    private func commit(_ value: Result<AnalyzedTurn, Error>) {
        defer { live = nil; state = .ready }
        switch value {
        case .success(let analysis):
            guard let url = recorder.claimRecording() else { issue = .read; return }
            discard(previous)
            previous = latest
            latest = Turn(analysis: analysis, url: url)
            completions += 1
        case .failure(let error):
            recorder.clear()
            switch error as? AudioAnalysisEngine.Failure {
            case .silence: issue = .silence
            case .clipped: issue = .clipped
            default: issue = .read
            }
        }
    }

    func select(previous old: Bool) {
        guard !busy, hasPrevious else { return }
        stopPlayback()
        showingPrevious = old
    }

    func play(_ mode: Playing) {
        guard !busy, let reference else { return }
        let stop = playing == mode
        stopPlayback()
        if stop { return }
        if issue == .playback { issue = nil }
        let model = mode != .mine
        let turn = selected?.analysis
        let origin = reference.voice.clip.onset
        let length = max(0.06, reference.voice.clip.duration)
        let audio: AVAudioPlayer?
        if mode == .watch {
            audio = nil
        } else {
            guard let url = model ? referenceURL : selected?.url else { return }
            do {
                let session = AVAudioSession.sharedInstance()
                try session.setCategory(.playback, mode: .default)
                try session.setActive(true)
                let p = try AVAudioPlayer(contentsOf: url)
                guard p.play() else { throw CocoaError(.fileReadUnknown) }
                player = p
                audio = p
            } catch {
                try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
                issue = .playback
                return
            }
        }
        playing = mode
        let start = Date()
        playbackTask = Task { [weak self] in
            while !Task.isCancelled {
                let elapsed = Date().timeIntervalSince(start)
                if let audio {
                    if !audio.isPlaying { break }
                } else if elapsed > length { break }
                let time = audio?.currentTime ?? (elapsed + origin)
                self?.cursor = turn?.cursor(time, reference: model, modelOnset: origin) ??
                    min(1, max(0, (time-origin)/length))
                try? await Task.sleep(nanoseconds: 40_000_000)
            }
            if !Task.isCancelled { self?.stopPlayback() }
        }
    }

    func stopPlayback() {
        playbackTask?.cancel()
        playbackTask = nil
        if let player {
            player.stop()
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        }
        player = nil
        playing = nil
        cursor = nil
    }

    func interrupt() {
        stopPlayback()
        if state == .recording || state == .asking {
            recordingID = UUID()
            recorder.practiceFeed = nil
            recorder.stop()
            recorder.clear()
            live = nil
            issue = .interrupted
            state = .ready
        }
    }

    private func discard(_ turn: Turn?) {
        if let turn { try? FileManager.default.removeItem(at: turn.url) }
    }

    func reset() {
        generation = UUID()
        recordingID = UUID()
        timeout?.cancel()
        reading?.cancel()
        stopPlayback()
        render?.synth.stopSpeaking(at: .immediate)
        render = nil
        recorder.practiceFeed = nil
        recorder.stop()
        recorder.clear()
        discard(latest)
        discard(previous)
        previous = nil
        latest = nil
        showingPrevious = false
        live = nil
        reference = nil
        referenceURL = nil
        issue = nil
        state = .loading
    }
}
