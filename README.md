# AppleWatchGPT

第一個實機驗證版。使用已配對的 Apple Watch 和 iPhone，Mac 不參與通話或裝置連線。

## 目前進度

| 項目 | 驗證結果 |
| --- | --- |
| Xcode 建置 | iPhone App、Watch App 和錶面小工具已通過實機與模擬器 SDK 的編譯與封裝檢查。 |
| iPhone 實機 | 0.1 版已安裝並確認程序可執行。 |
| Apple Watch 實機 | 0.1（建置 2）已安裝並成功啟動於 Apple Watch Series 10。Watch App 與小工具的開發簽署均已包含這支測試手錶。 |
| 手錶功能 | 已實機確認 Watch App 能收到 iPhone 回覆並輕震。使用者確認建置 2 的手錶錄音回放有聲。握拳啟動、錶面入口和 iPhone 鎖屏連線仍待實測。 |
| 語音往返 | 建置 5 的本機與往返短音均由 Apple Watch 喇叭實際發聲，已由使用者確認。往返短音收到 iPhone 在背景回傳的 36,044 位元組，耗時 843 毫秒。這次有 iPhone App 背景狀態的紀錄，沒有手機當時鎖定狀態的獨立紀錄。 |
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

手錶 App 的「喇叭測試音」可以測本機播放或經 iPhone 回傳，無需錄音。如果畫面顯示其他輸出裝置，可在手錶控制中心選 Apple Watch。 [Apple 音訊輸出說明](https://support.apple.com/guide/watch/choose-an-audio-destination-apd0110baf0e/watchos)

歷史部署紀錄：建置 4 驗證前景 iPhone 回傳錄音，當次聲源回報為手機。建置 5 的往返短音最終確認從手錶喇叭播放。收到更正前，僅用於聲源比對的建置 6 已安裝到 iPhone，手錶更新逾時；之後停止該版本的部署。

## 原生 ChatGPT 驗收

官方文件說明了 iPhone 開始 Voice 與鎖屏延續，以及前往新聊天時自動啟動 Voice。另一個已公開的「Open your dot」捷徑有通話模式，會開啟 ChatGPT 並要求驗證。這些文件還未建立自製 Watch App 在 iPhone 鎖定時啟動官方 Voice 並接管手錶雙向音訊的途徑。 [ChatGPT Voice](https://help.openai.com/en/articles/20001274-chatgpt-voice) · [Open your dot 捷徑](https://learn.chatgpt.com/docs/dots/channels)

已在實機 iPhone 確認現有「Voice Mode」捷徑包含「與 ChatGPT 語音對話」動作，使用預設模型。打開捷徑詳細資訊中的「顯示在 Apple Watch 上」後，捷徑出現在 iPhone 的 Apple Watch 資料夾並同步至實機。使用者在 Apple Watch 執行後，系統顯示「無法執行『與 ChatGPT 語音對話』」，並要求改在 iPhone 執行。這次實測未進入語音，也未產生可在 Mac 續問的原生聊天。 [Apple Watch 捷徑說明](https://support.apple.com/zh-tw/guide/shortcuts/apd5888b0858/ios)

裝置驗收會在 iPhone 鎖定時從手錶啟動，確認收音和回覆都走手錶。完成兩輪與插話後，從 Mac 官方 ChatGPT 側欄打開同一則聊天，確認雙方四則訊息，再在原串打字追問第三句。本機錄音只用於播放測試。

### 其他官方入口（2026-12-06）

- **電話與 Dot**：1-800-ChatGPT 使用美國或加拿大號碼，通話紀錄與來電號碼關聯，文件未提供把通話寫入登入帳號原生聊天的方法。Dot 的 Call 捷徑須開啟並驗證 ChatGPT，通話入口位於 Dot 對話；可驗證的電話號碼整合目前供簡訊和語音留言，文件明確排除電話和 FaceTime。 [1-800-ChatGPT](https://help.openai.com/en/articles/10193193-1-800-chatgpt-calling-and-messaging-chatgpt-with-your-phone) · [Dot 通話與簡訊](https://learn.chatgpt.com/docs/dots/channels)
- **Siri AI**：Apple Watch 的 Siri 對話可透過 iCloud 同步到 Siri；OpenAI 文件說明登入帳號後可保存交給 ChatGPT 的請求，設定裝置列出 iPhone、iPad、Mac。未記載 Apple Watch 能把兩輪即時語音接入同一則 ChatGPT 聊天。 [手錶 Siri 對話](https://support.apple.com/guide/watch/use-the-siri-app-wzgenr1pwbwv/watchos) · [Apple Intelligence 的 ChatGPT 整合](https://help.openai.com/en/articles/10269382-setting-up-chatgpt-with-apple-intelligence)
- **AIOS 與訂閱登入**：已比對 AIOS `9842db7` 的 `live-route.ts` 和 `codex-responses.ts`。其語音路徑以 Codex 登入取得通話 ID，把逐字稿交給 AIOS 介面；交辦的 Responses 請求設定 `store: false`。AIOS 的實機紀錄有接通與交辦成功，沒有確認原生 ChatGPT 側欄同串。公開 Sign in with ChatGPT 的方案授權範圍不包含原生聊天，開源預覽也不支援音訊輸入。 [訂閱登入權限](https://developers.openai.com/siwc/quickstart) · [預覽限制](https://developers.openai.com/siwc/token-sharing-open-source/preview-limitations)
- **Workspace Agents API**：可用固定的 `conversation_key` 觸發同一個工作區代理對話，回傳 ChatGPT 網址。觸發是非同步的，API 無法讀回代理回覆，無法用來完成這裡的手錶雙向即時語音。 [Workspace Agents API](https://developers.openai.com/workspace-agents/trigger-runs)

修改專案結構後，可用 `xcodegen generate` 依 `project.yml` 更新 Xcode 專案。
