import SwiftUI
import WatchConnectivity
import WatchKit
import WidgetKit

final class PhoneCheck: NSObject, ObservableObject, WCSessionDelegate {
    @Published private(set) var status = "鎖定 iPhone 後，在這裡發送測試。"
    @Published private(set) var isChecking = false
    @Published private(set) var pet = PetSelection.loadShared()
        ?? PetSelection.decode(UserDefaults.standard.data(forKey: PetSelection.contextKey))
    @Published private(set) var petSyncError: String?
    private var pending: UUID?
    private var timeout: DispatchWorkItem?

    override init() {
        super.init()
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    func check() {
        guard WCSession.isSupported(), WCSession.default.activationState == .activated else {
            status = "手錶連線尚未啟用，請稍後再試。"
            return
        }
        guard WCSession.default.isReachable else {
            status = "iPhone 目前無法連線。請確認已安裝並開啟過驗證版。"
            return
        }

        let token = UUID()
        pending = token
        isChecking = true
        status = "等待 iPhone 回覆…"
        let timeout = DispatchWorkItem { [weak self] in
            self?.finish(token, status: "iPhone 未在 8 秒內回覆。")
        }
        self.timeout = timeout
        DispatchQueue.main.asyncAfter(deadline: .now() + 8, execute: timeout)

        WCSession.default.sendMessage(["probe": token.uuidString]) { [weak self] reply in
            let matches = reply["probe"] as? String == token.uuidString
            DispatchQueue.main.async {
                self?.finish(token, status: matches ? "已收到 iPhone 回覆。" : "iPhone 回覆無效。", success: matches)
            }
        } errorHandler: { [weak self] error in
            let reason = error.localizedDescription
            DispatchQueue.main.async {
                self?.finish(token, status: reason)
            }
        }
    }

    private func finish(_ token: UUID, status: String, success: Bool = false) {
        guard pending == token else { return }
        pending = nil
        timeout?.cancel()
        timeout = nil
        isChecking = false
        self.status = status
        if success {
            WKInterfaceDevice.current().play(.click)
        }
    }

    func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: Error?
    ) {
        if let error {
            let reason = error.localizedDescription
            DispatchQueue.main.async { self.status = reason }
        }
        if activationState == .activated {
            self.session(session, didReceiveApplicationContext: session.receivedApplicationContext)
        }
    }

    func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        guard let selection = PetSelection.decode(applicationContext[PetSelection.contextKey] as? Data) else { return }
        DispatchQueue.main.async {
            let isNew = self.pet != selection
            self.pet = selection
            if isNew {
                UserDefaults.standard.set(applicationContext[PetSelection.contextKey], forKey: PetSelection.contextKey)
            }
            do {
                if PetSelection.loadShared() != selection {
                    try selection.saveShared()
                    WidgetCenter.shared.reloadTimelines(ofKind: PetSelection.widgetKind)
                }
                self.petSyncError = nil
            } catch {
                self.petSyncError = error.localizedDescription
            }
        }
    }
}
