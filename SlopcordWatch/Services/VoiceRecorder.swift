import AVFoundation
import CoreGraphics
import Foundation
import Observation
import WatchKit

/// Records 16 kHz mono 16-bit PCM WAV directly on Apple Watch for Whisper STT and plays TTS replies.
@MainActor
@Observable
final class VoiceRecorder {
    var isRecording = false
    var isPlaying = false
    var elapsedSeconds: TimeInterval = 0
    var levels: [CGFloat] = Array(repeating: 0.15, count: 12)
    var errorMessage: String?

    private var recorder: AVAudioRecorder?
    private var player: AVAudioPlayer?
    private var recordingURL: URL?
    private var meterTask: Task<Void, Never>?
    private var startDate: Date?

    func startRecording() async -> Bool {
        errorMessage = nil
        let granted = await AVAudioApplication.requestRecordPermission()
        guard granted else {
            errorMessage = "Microphone access denied"
            WKInterfaceDevice.current().play(.failure)
            return false
        }

        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .default)
            try session.setActive(true)

            let url = FileManager.default.temporaryDirectory
                .appendingPathComponent("slopcord-watch-\(UUID().uuidString).wav")
            let settings: [String: Any] = [
                AVFormatIDKey: Int(kAudioFormatLinearPCM),
                AVSampleRateKey: 16_000.0,
                AVNumberOfChannelsKey: 1,
                AVLinearPCMBitDepthKey: 16,
                AVLinearPCMIsBigEndianKey: false,
                AVLinearPCMIsFloatKey: false,
            ]
            let rec = try AVAudioRecorder(url: url, settings: settings)
            rec.isMeteringEnabled = true
            guard rec.record() else {
                errorMessage = "Could not start recording"
                WKInterfaceDevice.current().play(.failure)
                return false
            }

            self.recorder = rec
            self.recordingURL = url
            self.startDate = Date()
            self.elapsedSeconds = 0
            self.isRecording = true
            WKInterfaceDevice.current().play(.start)
            startMetering()
            return true
        } catch {
            errorMessage = error.localizedDescription
            WKInterfaceDevice.current().play(.failure)
            return false
        }
    }

    func stopRecording() -> Data? {
        meterTask?.cancel()
        meterTask = nil
        recorder?.stop()
        recorder = nil
        isRecording = false
        WKInterfaceDevice.current().play(.stop)

        guard let url = recordingURL else {
            return nil
        }
        recordingURL = nil
        let data = try? Data(contentsOf: url)
        try? FileManager.default.removeItem(at: url)
        levels = Array(repeating: 0.15, count: 12)
        return data
    }

    func playAudio(_ mp3Data: Data) {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .spokenAudio)
            try session.setActive(true)
            let p = try AVAudioPlayer(data: mp3Data)
            p.prepareToPlay()
            p.play()
            self.player = p
            self.isPlaying = true
            let duration = max(p.duration, 0.2)
            Task { [weak self] in
                try? await Task.sleep(for: .seconds(duration + 0.1))
                self?.isPlaying = false
            }
        } catch {
            errorMessage = error.localizedDescription
            isPlaying = false
        }
    }

    func stopPlayback() {
        player?.stop()
        player = nil
        isPlaying = false
    }

    private func startMetering() {
        meterTask?.cancel()
        meterTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self, let rec = self.recorder, self.isRecording else {
                    break
                }
                rec.updateMeters()
                let db = rec.averagePower(forChannel: 0)
                let normalized = CGFloat(max(0.12, min(1.0, (db + 50.0) / 50.0)))
                self.levels.removeFirst()
                self.levels.append(normalized)
                if let start = self.startDate {
                    self.elapsedSeconds = Date().timeIntervalSince(start)
                }
                try? await Task.sleep(for: .milliseconds(85))
            }
        }
    }
}
