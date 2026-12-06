import AVFAudio
import SwiftUI

@MainActor
final class WatchAudioCheck: NSObject, ObservableObject, AVAudioRecorderDelegate, AVAudioPlayerDelegate {
    private enum Phase {
        case idle, preparing, recording, finalizing, playing
    }

    @Published private var phase = Phase.idle
    @Published private(set) var status = "錄一小段話，再用手錶播放。音訊只在本機暫存。"
    private var recorder: AVAudioRecorder?
    private var player: AVAudioPlayer?
    private var recordingURL: URL?
    @Published private var audioTask: Task<Void, Never>?
    private var playbackRoute = ""
    private var exchange: ((Data) async throws -> AudioRoundTrip)?
    private var roundTripDetails: String?

    var buttonTitle: String {
        switch phase {
        case .idle: "測試手錶收音"
        case .preparing: "啟用麥克風中…"
        case .recording: exchange == nil ? "停止並播放" : "停止並傳送"
        case .finalizing: "準備播放中…"
        case .playing: "停止播放"
        }
    }

    var isBusy: Bool { audioTask != nil || phase == .finalizing }
    var canStartRoundTrip: Bool { phase == .idle && !isBusy }

    func startRoundTrip(using exchange: @escaping (Data) async throws -> AudioRoundTrip) {
        guard canStartRoundTrip else { return }
        self.exchange = exchange
        toggle()
    }

    func toggle() {
        switch phase {
        case .idle:
            guard audioTask == nil else { return }
            phase = .preparing
            audioTask = Task {
                defer { audioTask = nil }
                await beginRecording()
            }
        case .recording:
            phase = .finalizing
            recorder?.stop()
            status = exchange == nil ? "正在準備播放…" : "正在準備傳送…"
        case .playing:
            stop()
        case .preparing, .finalizing:
            break
        }
    }

    func stop() {
        guard phase != .idle else { return }
        finish("音訊測試已停止。")
    }

    private func beginRecording() async {
        guard await AVAudioApplication.requestRecordPermission() else {
            if !Task.isCancelled { finish("請允許 AppleWatchGPT 使用手錶麥克風。") }
            return
        }
        guard !Task.isCancelled else { return }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.record, mode: .default)
            guard try await session.activate(options: []) else {
                if !Task.isCancelled { finish("無法啟用手錶音訊。") }
                return
            }
            guard !Task.isCancelled else {
                if phase == .idle { try? session.setActive(false) }
                return
            }
            let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID()).m4a")
            recordingURL = url
            var settings: [String: Any] = [
                AVFormatIDKey: kAudioFormatMPEG4AAC,
                AVSampleRateKey: 24_000,
                AVNumberOfChannelsKey: 1
            ]
            if exchange != nil { settings[AVEncoderBitRateKey] = 32_000 }
            let recorder = try AVAudioRecorder(url: url, settings: settings)
            recorder.delegate = self
            guard recorder.record(forDuration: 8) else {
                finish("無法開始錄音。")
                return
            }
            self.recorder = recorder
            phase = .recording
            status = "收音中，最多 8 秒。"
        } catch {
            if !Task.isCancelled { finish(error.localizedDescription) }
        }
    }

    nonisolated func audioRecorderDidFinishRecording(_ recorder: AVAudioRecorder, successfully flag: Bool) {
        let url = recorder.url
        Task { @MainActor in
            guard recordingURL == url, phase == .recording || phase == .finalizing else { return }
            guard flag else {
                finish("錄音失敗。")
                return
            }
            phase = .finalizing
            audioTask = Task {
                defer { audioTask = nil }
                await play(url)
            }
        }
    }

    nonisolated func audioRecorderEncodeErrorDidOccur(_ recorder: AVAudioRecorder, error: Error?) {
        let url = recorder.url
        let message = error?.localizedDescription ?? "手錶無法儲存錄音。"
        Task { @MainActor in
            if recordingURL == url { finish(message) }
        }
    }

    private func play(_ url: URL) async {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setActive(false)
            guard try recordingHasSignal(url) else {
                finish("錄音音量太低。請靠近手錶再說一次。")
                return
            }
            let player: AVAudioPlayer
            if let exchange {
                let audio = try Data(contentsOf: url)
                status = "正在傳送 \(audio.count) 位元組錄音給 iPhone…"
                let start = ContinuousClock.now
                let reply = try await exchange(audio)
                try Task.checkCancellation()
                let duration = start.duration(to: .now).formatted(.units(
                    allowed: [.seconds, .milliseconds], width: .abbreviated
                ))
                let details = "iPhone 已回傳 \(reply.audio.count) 位元組｜\(duration)\n\(reply.phoneState.label)"
                roundTripDetails = details
                status = details
                player = try AVAudioPlayer(data: reply.audio)
            } else {
                player = try AVAudioPlayer(contentsOf: url)
            }
            try session.setCategory(.playback, mode: .default, policy: .longFormAudio)
            let activated = try await session.activate(options: [])
            guard !Task.isCancelled, recordingURL == url else {
                try? session.setActive(false)
                return
            }
            guard activated else {
                finish(statusWithRoundTrip("手錶沒有可用的音訊輸出。"))
                return
            }
            player.delegate = self
            guard player.play() else {
                finish(statusWithRoundTrip("無法播放手錶錄音。"))
                return
            }
            self.player = player
            phase = .playing
            let outputs = session.currentRoute.outputs
            playbackRoute = outputs.map { $0.portType == .builtInSpeaker ? "手錶喇叭" : $0.portName }
                .joined(separator: "、")
            let output = playbackRoute.isEmpty ? "正在播放手錶錄音。" : "播放輸出：\(playbackRoute)"
            status = statusWithRoundTrip(output)
        } catch {
            if !Task.isCancelled { finish(statusWithRoundTrip(error.localizedDescription)) }
        }
    }

    private func recordingHasSignal(_ url: URL) throws -> Bool {
        let audio = try AVAudioFile(forReading: url, commonFormat: .pcmFormatFloat32, interleaved: false)
        guard let samples = AVAudioPCMBuffer(pcmFormat: audio.processingFormat, frameCapacity: 4_096),
              let channels = samples.floatChannelData else { return false }
        // This recording is mono. Reject digital silence, while allowing quiet speech to play.
        while audio.framePosition < audio.length {
            try audio.read(into: samples)
            guard samples.frameLength > 0 else { break }
            let frames = UnsafeBufferPointer(start: channels[0], count: Int(samples.frameLength))
            if frames.contains(where: { abs($0) > 0.001 }) { return true }
        }
        return false
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        let identifier = ObjectIdentifier(player)
        Task { @MainActor in
            guard phase == .playing, let currentPlayer = self.player,
                  ObjectIdentifier(currentPlayer) == identifier else { return }
            let route = playbackRoute.isEmpty ? "" : "（\(playbackRoute)）"
            finish(statusWithRoundTrip(flag ? "錄音播放完畢\(route)。" : "播放中斷\(route)。"))
        }
    }

    private func statusWithRoundTrip(_ message: String) -> String {
        guard let roundTripDetails else { return message }
        return "\(roundTripDetails)\n\(message)"
    }

    private func finish(_ message: String) {
        audioTask?.cancel()
        phase = .idle
        recorder?.delegate = nil
        recorder?.stop()
        recorder = nil
        player?.delegate = nil
        player?.stop()
        player = nil
        if let recordingURL { try? FileManager.default.removeItem(at: recordingURL) }
        recordingURL = nil
        playbackRoute = ""
        exchange = nil
        roundTripDetails = nil
        try? AVAudioSession.sharedInstance().setActive(false)
        status = message
    }
}
