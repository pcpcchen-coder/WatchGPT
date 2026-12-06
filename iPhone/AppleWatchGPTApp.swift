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
                Section("手錶連線") {
                    Text(connection.status)
                    Text("第一次請先開啟這個 App，再鎖定 iPhone，回到手錶點「測試 iPhone 連線」。")
                }
                Section("官方 ChatGPT") {
                    Text("這個驗證版只測試手錶與 iPhone 連線、手錶收音與播放。正式語音與內建寵物仍待接入。")
                }
            }
            .navigationTitle("AppleWatchGPT")
        }
    }
}

final class PhoneConnection: NSObject, ObservableObject, UIApplicationDelegate, WCSessionDelegate {
    @Published private(set) var status = "正在啟用手錶連線…"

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
        DispatchQueue.main.async { self.status = status }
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
}
