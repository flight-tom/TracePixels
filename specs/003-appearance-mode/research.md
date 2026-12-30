# 研究與決策：外觀模式切換

## D-01 以 `NSApp.appearance` 套用

- **決策**：設定 `NSApp.appearance`：`nil`（跟隨系統）、`.aqua`（淺色）、`.darkAqua`（深色）。
- **理由**：視窗、對話框、選單與 `NSHostingView` 內的 SwiftUI 都繼承它；設為 `nil` 時由 AppKit 追蹤系統外觀，不必自己監聽系統通知。之後新增的視窗也自動適用。
- **替代方案**：
  - 逐視窗設定 `window.appearance`：每個視窗都要記得設定，`NSAlert` 與 `NSOpenPanel` 容易漏掉。
  - SwiftUI 的 `preferredColorScheme`：只影響 SwiftUI 階層，管不到畫布、`NSScrollView` 與 `NSAlert`。

## D-02 由獨立的控制器訂閱偏好設定

- **決策**：`AppearanceController` 訂閱 `Preferences.$appearance`。訂閱當下就會收到目前的值，所以在 `applicationDidFinishLaunching` 最前面建立它，即可保證第一個視窗出現前已套用（FR-052）。
- **理由**：`Preferences` 維持只負責保存；測試可注入套用用的閉包，不影響測試宿主的外觀。
- **替代方案**：在 `Preferences` 的 `didSet` 直接設定 `NSApp`：啟動時不會觸發 `didSet`，要另外補一次，而且讓資料類別依賴全域 UI 狀態。

## D-03 只放在偏好設定

- **決策**：不新增主選單或選單列項目。
- **理由**：這是很少變更的設定，不是動作，不屬於 FR-028「所有工具與動作都有選單項目」的範圍；「登入時啟動」等其他設定也只在偏好設定。

## D-04 以字串保存

- **決策**：保存列舉的原始值（`system`、`light`、`dark`），讀不懂就回到 `system`。
- **理由**：與既有的 `saveFormat` 相同做法；也能用啟動參數 `-appearance dark` 暫時覆寫而不改動使用者的設定，方便驗證。

## D-05 偏好設定視窗使用固定高度

- **背景**：實際截圖時發現，偏好設定視窗一打開就縮到只剩分頁列（內容高 70 點），切換按不到。`Form` 可以捲動，所以沒有自己的高度；`master` 原本的版面在 macOS 27 就有這個問題。
- **決策**：固定為 520×510，容得下最長的「擷取」分頁；切換分頁時視窗大小不變，內容更多時仍可捲動。
- **替代方案**：`fixedSize` 讓每個分頁依內容決定高度，切換分頁時視窗會跳動。
