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
    private var startTask: Task<Void, Never>?

    var buttonTitle: String {
        switch phase {
        case .idle: "測試手錶收音"
        case .preparing: "啟用麥克風中…"
        case .recording: "停止並播放"
        case .finalizing: "準備播放中…"
        case .playing: "停止播放"
        }
    }

    var isBusy: Bool { phase == .preparing || phase == .finalizing }

    func toggle() {
        switch phase {
        case .idle:
            phase = .preparing
            startTask = Task { await beginRecording() }
        case .recording:
            phase = .finalizing
            recorder?.stop()
            status = "正在準備播放…"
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
            try session.setCategory(.playAndRecord, mode: .voiceChat)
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
            let recorder = try AVAudioRecorder(url: url, settings: [
                AVFormatIDKey: kAudioFormatMPEG4AAC,
                AVSampleRateKey: 24_000,
                AVNumberOfChannelsKey: 1
            ])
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
            play(url)
        }
    }

    nonisolated func audioRecorderEncodeErrorDidOccur(_ recorder: AVAudioRecorder, error: Error?) {
        let url = recorder.url
        let message = error?.localizedDescription ?? "手錶無法儲存錄音。"
        Task { @MainActor in
            if recordingURL == url { finish(message) }
        }
    }

    private func play(_ url: URL) {
        do {
            let player = try AVAudioPlayer(contentsOf: url)
            player.delegate = self
            guard player.play() else {
                finish("無法播放手錶錄音。")
                return
            }
            self.player = player
            phase = .playing
            let outputs = AVAudioSession.sharedInstance().currentRoute.outputs.map(\.portName)
            status = outputs.isEmpty ? "正在播放手錶錄音。" : "播放輸出：\(outputs.joined(separator: "、"))"
        } catch {
            finish(error.localizedDescription)
        }
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        let url = player.url
        Task { @MainActor in
            guard phase == .playing, recordingURL == url else { return }
            finish(flag ? "錄音播放完畢。確認你能從手錶聽見。" : "播放中斷。")
        }
    }

    private func finish(_ message: String) {
        startTask?.cancel()
        startTask = nil
        phase = .idle
        recorder?.delegate = nil
        recorder?.stop()
        recorder = nil
        player?.delegate = nil
        player?.stop()
        player = nil
        if let recordingURL { try? FileManager.default.removeItem(at: recordingURL) }
        recordingURL = nil
        try? AVAudioSession.sharedInstance().setActive(false)
        status = message
    }
}
