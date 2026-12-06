import AppIntents
import AVFAudio
import SwiftUI

@main
struct AppleWatchGPTWatchApp: App {
    var body: some Scene {
        WindowGroup {
            CheckView()
        }
    }
}

struct OpenWatchCheck: AppIntent {
    static let title: LocalizedStringResource = "開啟 AppleWatchGPT"
    static let openAppWhenRun = true

    @available(watchOS 26.0, *)
    static let supportedModes: IntentModes = .foreground(.immediate)

    @MainActor
    func perform() async throws -> some IntentResult {
        .result()
    }
}

struct AppleWatchGPTShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: OpenWatchCheck(),
            phrases: ["開啟 \(.applicationName)"],
            shortTitle: "開啟 AppleWatchGPT",
            systemImageName: "waveform"
        )
    }
}

struct CheckView: View {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var phone = PhoneCheck()
    @StateObject private var audio = WatchAudioCheck()
    @State private var showsSpeakerTest = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 9) {
                if let pet = phone.pet, let image = pet.image {
                    VStack(spacing: 2) {
                        Image(decorative: image, scale: 1)
                            .resizable()
                            .interpolation(.none)
                            .scaledToFit()
                            .frame(height: 56)
                        Text(pet.pet.name).font(.caption)
                    }
                    .frame(maxWidth: .infinity)
                }
                if let petSyncError = phone.petSyncError {
                    Text(petSyncError)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Button("測試 iPhone 連線", action: phone.check)
                    .disabled(phone.isChecking)
                Text(phone.status)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Divider()
                if audio.canStartRoundTrip {
                    Button("經 iPhone 回放") {
                        audio.startRoundTrip(using: phone.exchangeAudio)
                    }
                }
                Button(audio.buttonTitle, action: audio.toggle)
                    .disabled(audio.isBusy)
                Text(audio.status)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                if audio.canStartRoundTrip {
                    Button("喇叭測試音") { showsSpeakerTest = true }
                }
            }
        }
        .navigationTitle("驗證")
        .confirmationDialog("喇叭測試音", isPresented: $showsSpeakerTest) {
            Button("手錶本機") { audio.testSpeaker() }
            Button("經 iPhone 回傳") { audio.testSpeaker(using: phone.exchangeAudio) }
        }
        .onReceive(NotificationCenter.default.publisher(for: AVAudioSession.routeChangeNotification)
            .receive(on: RunLoop.main)) { _ in
            audio.checkPlaybackRoute()
        }
        .onChange(of: scenePhase) {
            if scenePhase == .background {
                audio.stop()
            }
        }
    }
}
