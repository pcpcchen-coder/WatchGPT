# AppleWatchGPT

第一個實機驗證版。使用已配對的 Apple Watch 和 iPhone，Mac 不參與通話或裝置連線。

## 目前進度

| 項目 | 驗證結果 |
| --- | --- |
| Xcode 建置 | iPhone App、Watch App 和錶面小工具已通過實機與模擬器 SDK 的編譯與封裝檢查。 |
| iPhone 實機 | 0.1 版已安裝並確認程序可執行。 |
| Apple Watch 實機 | 0.1 版已安裝在 Apple Watch Series 10，並由 Xcode 開發工具成功啟動。Watch App 與小工具的開發簽署均已包含這支測試手錶。 |
| 手錶功能 | 已實機確認 Watch App 能收到 iPhone 回覆並輕震。初版回放無聲，第二次建置改用 watchOS 文件指定的播放路由，並顯示錄音音量過低或實際播放裝置。握拳、鎖屏連線與修正後的回放仍待確認。 |
| 官方 ChatGPT | 官方 Voice 與內建寵物尚待接入。從手錶連聊兩輪後，在 Mac 官方側欄續問同一則原生聊天的驗收尚未完成。 |

## 安裝與驗證

1. 用 Xcode 開啟 `AppleWatchGPT.xcodeproj`。將 iPhone 和手錶加到 Device Hub，為 iPhone App、Watch App 和 Complication 選擇同一個 Signing Team。確認已配對的手錶出現在 `AppleWatchGPTWatch` 的執行目的地，再部署。 [Apple 裝置配對說明](https://developer.apple.com/documentation/xcode/managing-your-simulated-and-physical-devices-in-device-hub)
2. 開啟 iPhone 驗證 App 一次，再鎖定 iPhone。從錶上點「測試 iPhone 連線」，成功時會收到回覆並輕震一下。這項測試測量兩個 App 是否可以立即交換訊息。
3. 在手錶點「測試手錶收音」、允許麥克風並說話。點「停止並播放」或等八秒，確認聽見自己的錄音。播放期間會顯示系統選擇的輸出裝置，檔案在測試結束後刪除。
4. 在現有錶面的相容圓形欄位加入「AppleWatchGPT 驗證」，點一下應開啟手錶 App。要測既有握拳手勢，可在 AssistiveTouch 將該手勢指派給「開啟 AppleWatchGPT」捷徑，確認捷徑可在錶上執行。

## 原生 ChatGPT 驗收

可先在 iPhone 的「捷徑」確認當前版本是否提供 ChatGPT 語音動作，並檢查它能否顯示在 Apple Watch。iPhone 保持鎖定，從手錶執行該動作，確認輸入及輸出都走手錶。若能完成兩輪與插話，結束後在 Mac 官方 ChatGPT 側欄打開同一則聊天，逐一確認雙方的四則訊息，再在原串打字追問第三句。官方文件說明了 iPhone 上的 Voice 啟動與鎖屏延續，手錶啟動和音訊路由仍需實測。這個 Xcode 專案未把本機錄音送往服務，也沒有載入官方寵物。

修改專案結構後，可用 `xcodegen generate` 依 `project.yml` 更新 Xcode 專案。
