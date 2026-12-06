import SwiftUI
import WatchConnectivity

@main
struct AppleWatchGPTApp: App {
    @UIApplicationDelegateAdaptor(PhoneConnection.self) private var connection

    var body: some Scene {
        WindowGroup {
            PhoneCheckView(connection: connection)
        }
    }
}

private struct PhoneCheckView: View {
    @ObservedObject var connection: PhoneConnection

    var body: some View {
        NavigationStack {
            Form {
                PetPicker(connection: connection)
                Section("手錶連線") {
                    Text(connection.status)
                    if let petSyncError = connection.petSyncError {
                        Text(petSyncError)
                            .foregroundStyle(.secondary)
                        Button("重新同步寵物", action: connection.syncSelection)
                    }
                    Text("先開啟這個 App，再鎖定 iPhone。在手錶選「經 iPhone 回放」測試。")
                }
                Section("官方 ChatGPT") {
                    Text("語音往返測試會原樣送回手錶的錄音。正式 ChatGPT 語音仍待接入。")
                }
            }
            .navigationTitle("AppleWatchGPT")
        }
    }
}

final class PhoneConnection: NSObject, ObservableObject, UIApplicationDelegate, WCSessionDelegate {
    private static let selectionKey = "selectedBuiltinPet"
    @Published private(set) var status = "正在啟用手錶連線…"
    @Published private(set) var selection = PetSelection.decode(
        UserDefaults.standard.data(forKey: PhoneConnection.selectionKey)
    )
    @Published private(set) var petSyncError: String?

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        guard WCSession.isSupported() else {
            status = "此裝置不支援 Watch Connectivity"
            return true
        }
        WCSession.default.delegate = self
        WCSession.default.activate()
        return true
    }

    func select(_ selection: PetSelection) throws {
        let data = try selection.encoded()
        UserDefaults.standard.set(data, forKey: Self.selectionKey)
        self.selection = selection
        syncSelection()
    }

    func syncSelection() {
        guard let selection, WCSession.isSupported(),
              WCSession.default.activationState == .activated else { return }
        do {
            try WCSession.default.updateApplicationContext([PetSelection.contextKey: selection.encoded()])
            petSyncError = nil
        } catch {
            petSyncError = "無法同步寵物：\(error.localizedDescription)"
        }
    }

    func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: Error?
    ) {
        let status: String
        if let error {
            status = error.localizedDescription
        } else if activationState != .activated {
            status = "手錶連線尚未啟用"
        } else if !session.isPaired {
            status = "尚未配對 Apple Watch"
        } else if !session.isWatchAppInstalled {
            status = "請在已配對的 Apple Watch 安裝驗證版"
        } else {
            status = "等待 Apple Watch 測試"
        }
        DispatchQueue.main.async {
            self.status = status
            self.syncSelection()
        }
    }

    func sessionWatchStateDidChange(_ session: WCSession) {
        self.session(session, activationDidCompleteWith: session.activationState, error: nil)
    }

    func sessionDidBecomeInactive(_ session: WCSession) {}

    func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }

    func session(
        _ session: WCSession,
        didReceiveMessage message: [String: Any],
        replyHandler: @escaping ([String: Any]) -> Void
    ) {
        guard let token = message["probe"] as? String, UUID(uuidString: token) != nil else {
            replyHandler([:])
            return
        }
        replyHandler(["probe": token])
        DispatchQueue.main.async { self.status = "已回覆 Apple Watch 的連線測試" }
    }

    func session(
        _ session: WCSession,
        didReceiveMessageData audio: Data,
        replyHandler: @escaping (Data) -> Void
    ) {
        guard AudioRoundTrip.accepts(audio) else {
            replyHandler(Data())
            return
        }
        DispatchQueue.main.async {
            let state: AudioRoundTrip.PhoneState
            switch UIApplication.shared.applicationState {
            case .active: state = .foreground
            case .background: state = .background
            case .inactive: state = .inactive
            @unknown default: state = .inactive
            }
            replyHandler(AudioRoundTrip(audio: audio, phoneState: state).reply)
            self.status = "已回傳 \(audio.count) 位元組錄音。\(state.label)。"
        }
    }
}
