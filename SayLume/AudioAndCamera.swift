import Combine
import AVFoundation
import Foundation

struct PitchSample: Identifiable, Equatable {
    let id = UUID()
    let time: TimeInterval
    let frequency: Double?
    let loudness: Double

    var isVoiced: Bool {
        frequency != nil
    }
}

struct PitchReading {
    let frequency: Double?
    let loudness: Double
}

enum PitchAnalyzer {
    static func read(buffer: AVAudioPCMBuffer) -> PitchReading {
        guard
            let channelData = buffer.floatChannelData,
            buffer.frameLength > 64
        else {
            return PitchReading(frequency: nil, loudness: 0)
        }

        let available = Int(buffer.frameLength)
        let count = min(available, 2048)
        let channel = channelData[0]
        let samples = Array(UnsafeBufferPointer(start: channel, count: count))
        return read(samples: samples, sampleRate: buffer.format.sampleRate)
    }

    static func read(samples: [Float], sampleRate: Double) -> PitchReading {
        let count = min(samples.count, 2048)
        guard count > 64 else {
            return PitchReading(frequency: nil, loudness: 0)
        }

        var mean: Float = 0
        for index in 0..<count {
            mean += samples[index]
        }
        mean /= Float(count)

        var values = [Float](repeating: 0, count: count)
        var energy: Float = 0
        for index in 0..<count {
            let value = samples[index] - mean
            values[index] = value
            energy += value * value
        }

        let rms = sqrt(energy / Float(count))
        let decibels = 20 * log10(max(Double(rms), 0.000_001))
        let loudness = min(1, max(0, (decibels + 58) / 46))
        guard rms > 0.0018 else {
            return PitchReading(frequency: nil, loudness: loudness)
        }

        // YIN uses a cumulative-mean-normalised difference function. It is
        // more robust than raw autocorrelation for speech and avoids choosing
        // 2x/3x period peaks as the reported fundamental.
        let minTau = max(2, Int(sampleRate / 1_000))
        let maxTau = min((count - 2) / 2, Int(sampleRate / 60))
        guard minTau < maxTau else {
            return PitchReading(frequency: nil, loudness: loudness)
        }

        let windowSize = count - maxTau
        var difference = [Float](repeating: 0, count: maxTau + 2)
        for tau in 1...maxTau {
            var sum: Float = 0
            for index in 0..<windowSize {
                let delta = values[index] - values[index + tau]
                sum += delta * delta
            }
            difference[tau] = sum
        }

        var normalizedDifference = [Float](repeating: 1, count: maxTau + 2)
        var runningSum: Float = 0
        for tau in 1...maxTau {
            runningSum += difference[tau]
            if runningSum > 0 {
                normalizedDifference[tau] = difference[tau] * Float(tau) / runningSum
            }
        }

        var selectedTau = 0
        for tau in minTau...maxTau where normalizedDifference[tau] < 0.18 {
            var candidate = tau
            while candidate + 1 <= maxTau,
                  normalizedDifference[candidate + 1] < normalizedDifference[candidate] {
                candidate += 1
            }
            selectedTau = candidate
            break
        }

        if selectedTau == 0 {
            var minimum = Float.greatestFiniteMagnitude
            for tau in minTau...maxTau where normalizedDifference[tau] < minimum {
                minimum = normalizedDifference[tau]
                selectedTau = tau
            }
        }

        guard selectedTau > 0, normalizedDifference[selectedTau] < 0.32 else {
            return PitchReading(frequency: nil, loudness: loudness)
        }

        var refinedTau = Double(selectedTau)
        if selectedTau > minTau && selectedTau < maxTau {
            let previous = Double(normalizedDifference[selectedTau - 1])
            let current = Double(normalizedDifference[selectedTau])
            let next = Double(normalizedDifference[selectedTau + 1])
            let denominator = previous - 2 * current + next
            if abs(denominator) > 0.000_1 {
                let offset = 0.5 * (previous - next) / denominator
                if abs(offset) < 1 {
                    refinedTau += offset
                }
            }
        }

        let frequency = sampleRate / refinedTau
        guard frequency.isFinite, (60...1_000).contains(frequency) else {
            return PitchReading(frequency: nil, loudness: loudness)
        }
        return PitchReading(frequency: frequency, loudness: loudness)
    }
}

@MainActor
final class VoiceRecorder: ObservableObject {
    @Published private(set) var samples: [PitchSample] = []
    @Published private(set) var isRecording = false
    @Published private(set) var elapsed: TimeInterval = 0
    @Published private(set) var currentLoudness: Double = 0
    @Published private(set) var peakLoudness: Double = 0
    var practiceFeed: PracticeFeed?
    @Published private(set) var errorMessage: String?
    @Published private(set) var latestRecordingURL: URL?

    private let engine = AVAudioEngine()
    private let analysisQueue = DispatchQueue(
        label: "com.saylume.pitch-analysis",
        qos: .userInitiated
    )
    private var timerTask: Task<Void, Never>?
    private var targetDuration: TimeInterval = 3
    private var tapInstalled = false
    private var audioFile: AVAudioFile?
    private var startGeneration = 0
    private var captureGeneration = 0

    var progress: Double {
        guard targetDuration > 0 else { return 0 }
        return min(1, elapsed / targetDuration)
    }

    // The session takes ownership only after a valid comparison.
    func claimRecording() -> URL? {
        defer { latestRecordingURL = nil }
        return latestRecordingURL
    }

    var calibration: String? {
        let voiced = samples.filter { ($0.frequency ?? 0) > 0 }
        let notes = voiced.compactMap(\.frequency)
        guard notes.count >= 5, let first = voiced.first, let last = voiced.last,
              last.time-first.time >= 0.8, let low = notes.min(), let high = notes.max() else { return nil }
        func note(_ hz: Double) -> String {
            let names = ["C", "C♯", "D", "D♯", "E", "F", "F♯", "G", "G♯", "A", "A♯", "B"]
            let midi = Int(round(69 + 12 * log2(max(1, hz) / 440)))
            return "\(names[(midi % 12 + 12) % 12])\(midi/12 - 1)"
        }
        return "\(note(low))–\(note(high))"
    }

    func start(duration: TimeInterval = 3) {
        if isRecording {
            stop()
        }
        startGeneration += 1
        let requestGeneration = startGeneration
        errorMessage = nil
        switch AVAudioApplication.shared.recordPermission {
        case .granted:
            begin(duration: duration)
        case .denied:
            errorMessage = "Microphone access is off. Open Settings to turn it on, then record again."
        case .undetermined:
            Task { @MainActor [weak self] in
                guard let self else { return }
                let granted = await AVAudioApplication.requestRecordPermission()
                guard self.startGeneration == requestGeneration else { return }
                if granted {
                    self.begin(duration: duration)
                } else {
                    self.errorMessage = "Microphone access is off. Open Settings to turn it on, then record again."
                }
            }
        @unknown default:
            errorMessage = "Microphone permission is unavailable."
        }
    }

    func stop() {
        startGeneration += 1
        timerTask?.cancel()
        timerTask = nil
        if engine.isRunning {
            engine.stop()
        }
        // removeTap(onBus:) is only safe after a tap was actually installed.
        if tapInstalled {
            engine.inputNode.removeTap(onBus: 0)
            tapInstalled = false
        }
        audioFile = nil
        let feed = practiceFeed
        practiceFeed = nil
        let shouldFinish = isRecording
        isRecording = false
        if shouldFinish { feed?.finish() }
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    func clear() {
        if isRecording {
            stop()
        }
        captureGeneration += 1
        if let url = latestRecordingURL {
            try? FileManager.default.removeItem(at: url)
        }
        latestRecordingURL = nil
        samples.removeAll()
        elapsed = 0
        currentLoudness = 0
        peakLoudness = 0
        errorMessage = nil
    }

    private func begin(duration: TimeInterval) {
        if let url = latestRecordingURL {
            try? FileManager.default.removeItem(at: url)
            latestRecordingURL = nil
        }
        samples.removeAll()
        elapsed = 0
        currentLoudness = 0
        peakLoudness = 0
        targetDuration = duration

        do {
            let session = AVAudioSession.sharedInstance()
            // .allowBluetoothHFP only exists in newer SDKs; the built-in
            // microphone is enough for this app, so keep the option list portable.
            try session.setCategory(
                .playAndRecord,
                mode: .measurement,
                options: [.defaultToSpeaker]
            )
            try session.setActive(true)

            let input = engine.inputNode
            let format = input.outputFormat(forBus: 0)
            guard format.channelCount > 0, format.sampleRate > 0 else {
                throw RecorderError.noInput
            }

            if tapInstalled {
                input.removeTap(onBus: 0)
                tapInstalled = false
            }

            let recordingURL = FileManager.default.temporaryDirectory
                .appendingPathComponent("saylume-take-\(UUID().uuidString).caf")
            let recordingFile = try AVAudioFile(
                forWriting: recordingURL,
                settings: format.settings
            )
            audioFile = recordingFile
            latestRecordingURL = recordingURL

            let startedAt = Date()
            captureGeneration += 1
            let activeCapture = captureGeneration
            let pitchQueue = analysisQueue
            let feed = practiceFeed
            input.installTap(onBus: 0, bufferSize: 2048, format: format) { [weak self] buffer, _ in
                do {
                    try recordingFile.write(from: buffer)
                } catch {
                    Task { @MainActor [weak self] in
                        guard let self, self.captureGeneration == activeCapture else { return }
                        self.practiceFeed = nil
                        self.stop()
                        self.clear()
                        self.errorMessage = "The recording could not be saved. Check available space."
                    }
                    return
                }
                if let feed {
                    feed.accept(buffer)
                    return
                }
                guard
                    let self,
                    let channel = buffer.floatChannelData?[0]
                else { return }

                let frameCount = Int(buffer.frameLength)
                let samples = Array(UnsafeBufferPointer(start: channel, count: frameCount))
                let capturedAt = min(duration, Date().timeIntervalSince(startedAt))
                let sampleRate = buffer.format.sampleRate
                // Pitch analysis must never block the audio render thread.
                // A stalled tap can drop buffers and make the reported pitch
                // jump even when the recording itself is correct.
                pitchQueue.async { [weak self] in
                    let reading = PitchAnalyzer.read(samples: samples, sampleRate: sampleRate)
                    Task { @MainActor [weak self] in
                        guard let self, self.captureGeneration == activeCapture else { return }
                        self.currentLoudness = reading.loudness
                        self.peakLoudness = max(self.peakLoudness, reading.loudness)
                        guard reading.loudness > 0.012 else { return }
                        self.appendSample(
                            PitchSample(
                                time: capturedAt,
                                frequency: reading.frequency,
                                loudness: reading.loudness
                            )
                        )
                    }
                }
            }

            tapInstalled = true
            engine.prepare()
            try engine.start()
            isRecording = true

            timerTask = Task { [weak self] in
                guard let self else { return }
                let deadline = startedAt.addingTimeInterval(duration)
                while !Task.isCancelled {
                    try? await Task.sleep(nanoseconds: 50_000_000)
                    guard !Task.isCancelled else { return }
                    self.elapsed = min(duration, Date().timeIntervalSince(startedAt))
                    if Date() >= deadline || self.elapsed >= duration {
                        self.stop()
                        return
                    }
                }
            }
        } catch {
            practiceFeed = nil
            stop()
            if let url = latestRecordingURL {
                try? FileManager.default.removeItem(at: url)
            }
            latestRecordingURL = nil
            errorMessage = "VocalVision could not start the microphone. Try again after checking Settings."
        }
    }

    private func appendSample(_ sample: PitchSample) {
        if let last = samples.last, sample.time < last.time {
            samples.append(sample)
            samples.sort { $0.time < $1.time }
        } else {
            samples.append(sample)
        }
        if samples.count > 720 {
            samples.removeFirst(samples.count - 720)
        }
    }

    private enum RecorderError: Error {
        case noInput
    }
}

final class CameraController: ObservableObject {
    @Published private(set) var isReady = false
    @Published private(set) var permissionDenied = false

    let session = AVCaptureSession()
    private let sessionQueue = DispatchQueue(label: "saylume.camera.session")
    private let stateLock = NSLock()
    private var configured = false
    private var shouldRun = false

    func requestAndStart() {
        setShouldRun(true)
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            permissionDenied = false
            configureAndStart()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                DispatchQueue.main.async {
                    self?.permissionDenied = !granted
                }
                if granted {
                    self?.configureAndStart()
                }
            }
        case .denied, .restricted:
            DispatchQueue.main.async {
                self.permissionDenied = true
            }
        @unknown default:
            DispatchQueue.main.async {
                self.permissionDenied = true
            }
        }
    }

    static func requestPermission(completion: @escaping (Bool) -> Void) {
        AVCaptureDevice.requestAccess(for: .video) { granted in
            DispatchQueue.main.async {
                completion(granted)
            }
        }
    }

    func stop() {
        setShouldRun(false)
        sessionQueue.async { [weak self] in
            guard let self else { return }
            if self.session.isRunning {
                self.session.stopRunning()
            }
            DispatchQueue.main.async {
                self.isReady = false
            }
        }
    }

    private func configureAndStart() {
        sessionQueue.async { [weak self] in
            guard let self else { return }
            guard self.isRunRequested else { return }
            if !self.configured {
                self.session.beginConfiguration()
                self.session.sessionPreset = .medium
                if
                    let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front),
                    let input = try? AVCaptureDeviceInput(device: device),
                    self.session.canAddInput(input)
                {
                    self.session.addInput(input)
                    self.configured = true
                }
                self.session.commitConfiguration()
            }

            guard self.configured else {
                DispatchQueue.main.async {
                    self.permissionDenied = true
                }
                return
            }

            guard self.isRunRequested else { return }
            if !self.session.isRunning {
                self.session.startRunning()
            }
            DispatchQueue.main.async {
                self.isReady = self.isRunRequested
            }
        }
    }

    private func setShouldRun(_ value: Bool) {
        stateLock.lock()
        shouldRun = value
        stateLock.unlock()
    }

    private var isRunRequested: Bool {
        stateLock.lock()
        let value = shouldRun
        stateLock.unlock()
        return value
    }
}
