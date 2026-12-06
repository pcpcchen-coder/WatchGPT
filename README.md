# AppleWatchGPT

第一個實機驗證版。使用已配對的 Apple Watch 和 iPhone，Mac 不參與通話或裝置連線。

## 目前進度

| 項目 | 驗證結果 |
| --- | --- |
| Xcode 建置 | iPhone App、Watch App 和錶面小工具已通過實機與模擬器 SDK 的編譯與封裝檢查。 |
| iPhone 實機 | 0.1 版已安裝並確認程序可執行。 |
| Apple Watch 實機 | 0.1（建置 2）已安裝並成功啟動於 Apple Watch Series 10。Watch App 與小工具的開發簽署均已包含這支測試手錶。 |
| 手錶功能 | 已實機確認 Watch App 能收到 iPhone 回覆並輕震。使用者確認建置 2 的手錶錄音回放有聲。握拳啟動、錶面入口和 iPhone 鎖屏連線仍待實測。 |
| 語音往返 | 建置 4 實機顯示 iPhone 回傳 46,764 位元組，耗時 1.532 秒，iPhone App 在前景。watchOS 回報手錶喇叭，使用者確認當時只有 iPhone 發聲，手錶喇叭驗收未通過。建置 5 已安裝到兩台裝置，改用短音播放路由，與本機回放共用播放器，並在系統輸出不是手錶喇叭時停止播放。實際聲源和 iPhone 鎖屏仍待確認。 |
| 官方內建寵物 | 建置 3 已安裝到 iPhone 與 Apple Watch，支援在 iPhone 選擇、預覽並保存八隻內建寵物。已確認八張原始圖集可下載、尺寸正確，且裁出的預覽都小於同步上限。已驗證 Watch App 與圓形小工具的簽署使用相同共享群組，兩端開啟與選擇後的同步顯示仍待實測。 |
| 官方 ChatGPT Voice | 「Voice Mode」捷徑已同步到 Apple Watch，但官方語音動作在錶上執行失敗並要求改用 iPhone。從手錶連聊兩輪、在 Mac 原生聊天續問第三句的驗收尚未完成。 |

## 安裝與驗證

1. 用 Xcode 開啟 `AppleWatchGPT.xcodeproj`。將 iPhone 和手錶加到 Device Hub，為 iPhone App、Watch App 和 Complication 選擇同一個 Signing Team。確認已配對的手錶出現在 `AppleWatchGPTWatch` 的執行目的地，再部署。 [Apple 裝置配對說明](https://developer.apple.com/documentation/xcode/managing-your-simulated-and-physical-devices-in-device-hub)
2. 開啟 iPhone 驗證 App 一次，再鎖定 iPhone。從錶上點「測試 iPhone 連線」，成功時會收到回覆並輕震一下。這項測試測量兩個 App 是否可以立即交換訊息。
3. 在手錶點「測試手錶收音」、允許麥克風並說話。點「停止並播放」或等八秒，確認聽見自己的錄音。播放期間會顯示系統選擇的輸出裝置，檔案在測試結束後刪除。
4. 在現有錶面的相容圓形欄位加入「AppleWatchGPT 驗證」，點一下應開啟手錶 App。要測既有握拳手勢，可在 AssistiveTouch 將該手勢指派給「開啟 AppleWatchGPT」捷徑，確認捷徑可在錶上執行。
5. 在 iPhone 的 AppleWatchGPT 選一隻寵物。確認 iPhone 顯示預覽、手錶 App 顯示同一隻，再回到錶面查看小工具。重新開啟 iPhone App 可確認上次選擇仍在。圖集來自 OpenAI 的公開素材來源，首次選擇需要連線。 [Codex 內建目錄](https://github.com/openai/codex/blob/main/codex-rs/tui/src/pets/catalog.rs) · [官方素材取得程式](https://github.com/openai/codex/blob/main/codex-rs/tui/src/pets/asset_pack.rs)

## iPhone 鎖屏語音往返驗證

先開啟 iPhone 上的 AppleWatchGPT 一次，按側鍵鎖屏。手錶點「經 iPhone 回放」，說一句話，再點「停止並傳送」。手錶應顯示 iPhone 回傳的位元組數和「iPhone App 在背景」，並從手錶聽到剛才的錄音。App 的背景狀態與 iPhone 是否鎖屏須各自確認。錄音在兩台已配對的裝置之間傳送，iPhone 在記憶體中原樣回覆。

確認聲源時，可先在手錶選「喇叭測試音 → 手錶本機」，再選「喇叭測試音 → 經 iPhone 回傳」。兩次使用同一段程式產生的測試音，無需錄音。畫面顯示的是系統回報的輸出裝置，仍須確認哪個喇叭實際發聲。如果畫面顯示其他裝置，請在手錶控制中心的音訊輸出選單選 Apple Watch。 [Apple 選擇音訊輸出裝置說明](https://support.apple.com/guide/watch/choose-an-audio-destination-apd0110baf0e/watchos)

## 原生 ChatGPT 驗收

官方文件說明了 iPhone 開始 Voice 與鎖屏延續，以及前往新聊天時自動啟動 Voice。另一個已公開的「Open your dot」捷徑有通話模式，會開啟 ChatGPT 並要求驗證。這些文件還未建立自製 Watch App 在 iPhone 鎖定時啟動官方 Voice 並接管手錶雙向音訊的途徑。 [ChatGPT Voice](https://help.openai.com/en/articles/20001274-chatgpt-voice) · [Open your dot 捷徑](https://learn.chatgpt.com/docs/dots/channels)

已在實機 iPhone 確認現有「Voice Mode」捷徑包含「與 ChatGPT 語音對話」動作，使用預設模型。打開捷徑詳細資訊中的「顯示在 Apple Watch 上」後，捷徑出現在 iPhone 的 Apple Watch 資料夾並同步至實機。使用者在 Apple Watch 執行後，系統顯示「無法執行『與 ChatGPT 語音對話』」，並要求改在 iPhone 執行。這次實測未進入語音，也未產生可在 Mac 續問的原生聊天。 [Apple Watch 捷徑說明](https://support.apple.com/zh-tw/guide/shortcuts/apd5888b0858/ios)

裝置驗收會在 iPhone 鎖定時從手錶啟動，確認收音和回覆都走手錶。完成兩輪與插話後，從 Mac 官方 ChatGPT 側欄打開同一則聊天，確認雙方四則訊息，再在原串打字追問第三句。本機錄音只用於播放測試。

修改專案結構後，可用 `xcodegen generate` 依 `project.yml` 更新 Xcode 專案。
