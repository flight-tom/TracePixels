# 快速入門：建置、測試與驗證

本文件是驗證指南，不含實作程式碼。契約請見 [contracts/](./contracts/)，資料模型請見 [data-model.md](./data-model.md)。

## 先決條件

- macOS 14.0 以上；Xcode 16 以上（開發環境為 Xcode 27.1）
- 不需要安裝任何第三方工具

## 建置與自動化測試

```bash
# 1. 核心邏輯測試（無需螢幕，最快的回饋迴圈）
cd Packages/TracePixelsCore && swift test

# 2. 只跑單一測試
cd Packages/TracePixelsCore && swift test --filter RedactionTests

# 3. App 單元測試（EditorViewModel、主選單；以 App 為宿主）
xcodebuild -project TracePixels.xcodeproj -scheme TracePixels \
  -destination 'platform=macOS' -derivedDataPath build/DerivedData test

# 4. 建置 App
xcodebuild -project TracePixels.xcodeproj -scheme TracePixels \
  -configuration Debug -destination 'platform=macOS' build

# 5. 執行 App
open "$(xcodebuild -project TracePixels.xcodeproj -scheme TracePixels \
  -configuration Debug -showBuildSettings | awk '/ BUILT_PRODUCTS_DIR/{print $3}')/TracePixels.app"
```

**通過標準**：第 1 步全部測試通過；第 3 步 `BUILD SUCCEEDED` 且無警告升級為錯誤。

## 螢幕擷取權限（開發注意事項）

首次擷取時 macOS 會要求「螢幕與系統音訊錄製」權限。開發使用 ad-hoc 簽署，每次重新建置後系統可能要求重新授權；若擷取結果是空白或被拒絕，請到「系統設定 › 隱私權與安全性 › 螢幕與系統音訊錄製」移除舊項目後重新授權。應用程式本身會在缺少權限時顯示說明視窗並提供前往設定的按鈕（FR-005）。

## 自動化驗證對照

| 規格項目 | 驗證方式 |
|----------|----------|
| FR-011、FR-012 標註編輯與復原 | `TracePixelsCoreTests/EditingDocumentTests` |
| FR-013、SC-005 遮蔽不可逆 | `TracePixelsCoreTests/RedactionTests`：兩張只在磁磚內部細節不同的圖，遮蔽後輸出必須逐像素相同 |
| SC-006 匯出與畫面一致 | `TracePixelsCoreTests/RendererTests`：`draw` 與 `flatten` 對同一份資料輸出相同像素 |
| FR-017 檔名與格式 | `TracePixelsCoreTests/FileNamerTests`、`ExportTests` |
| FR-020～FR-022、SC-007 資料庫與持久化 | `TracePixelsCoreTests/LibraryStoreTests`：寫入、重新載入、損毀項目隔離、原圖不被修改 |
| FR-023、FR-024 裁切、縮放、修飾 | `TracePixelsCoreTests/FinishAndCropTests` |
| FR-002 區域選取座標換算（多螢幕、夾限） | `TracePixelsCoreTests/CaptureGeometryTests` |
| FR-011 移動與控制點縮放、拖曳草稿與 Shift 約束 | `TracePixelsCoreTests/AnnotationTransformTests`、`DraftShapeTests` |
| FR-020 保留策略（不自動刪除、手動清除） | `TracePixelsCoreTests/LibraryRetentionTests` |
| FR-021、SC-007 重新開啟後仍可編輯 | `TracePixelsCoreTests/ReopenRoundTripTests` |
| SC-004 5K＋100 個標註的渲染時間 | `TracePixelsCoreTests/PerformanceTests`（`swift test` 與 `swift test -c release` 皆應通過） |

## 手動驗證程序

擷取與 UI 行為無法完全自動化，依下列步驟逐項勾選。每一項對應規格的驗收情境。

### M1 擷取（使用者故事 1）

1. 按 `⌃⇧4`，拖曳一個區域 → 編輯器開啟，影像為所選區域，且為原生解析度（Retina 上像素尺寸為點數的 2 倍）。
2. 按 `⌃⇧4`，按 `W` 後點擊某視窗 → 只擷取該視窗；用另一個視窗遮住它再擷取，內容仍完整。
3. 按 `⌃⇧4`，按 `F` 後在第二個螢幕點擊（若有）→ 擷取游標所在螢幕。
4. 按 `⌃⇧4` 後按 `Esc` → 不產生任何擷取、剪貼簿不變。
   以上三種模式都要**實際點下去並確認產生截圖**，只看高亮不算：v0.2.1 與更早的版本高亮正常，但點擊會穿到底下的視窗。
   再切到**注音輸入法**重做第 2、3 步，`W`／`F` 一樣要能切換。
5. 在系統設定撤銷權限後擷取 → 出現說明視窗與前往設定按鈕，不產生空白影像。
6. 計時（SC-003）：開一個終端機執行 `/usr/bin/log stream --predicate 'subsystem == "com.tracepixels.app"' --level info`，再觸發擷取。日誌會輸出「快速鍵到覆蓋層顯示：N ms」（需 < 300 ms）與「確認擷取到編輯器開啟：N ms」（需 < 1000 ms）。SC-001（快速鍵到影像進剪貼簿 < 5 秒）請用碼錶量測。
7. 快速鍵被占用：讓另一個程式以 `kEventHotKeyExclusive` 註冊 `⌃⇧4`，再打開「偏好設定 › 擷取」→ 出現紅色警告。結束那個程式，切到別的 App 再切回偏好設定 → 警告消失，`⌃⇧4` 恢復作用。把快速鍵設成與 macOS 相同（錄製時 `⇧⌘4` 會先被 macOS 攔走，改用啟動參數：`-hotKey "<$(printf '{"keyCode":21,"modifiers":768}' | xxd -p)>"`）也要警告。
8. 在「偏好設定 › 擷取」開啟「擷取視窗時包含陰影」後擷取視窗 → 四周有完整陰影，左右留白相同；扣掉陰影後，視窗的像素尺寸等於點數乘以螢幕倍率，文字和不含陰影時一樣清楚。

### M2 標註（使用者故事 2）

1. 依序使用每個工具（箭頭、線條、矩形、橢圓、手繪筆、螢光筆、文字、步驟標記、模糊、馬賽克），每種至少一個。
2. 選取、移動、縮放、改色、改粗細、刪除任一標註，其他標註與原圖不受影響。
3. 用**鍵盤**連續按 `⌘Z` 回到空白，再按 `⇧⌘Z` 全部恢復（工具列按鈕走不同的路徑，不能代替）。
4. 連點步驟標記工具三次 → 編號 1、2、3。
5. 輸入文字後點擊空白處完成，雙擊文字可再編輯。
6. 輸入文字時按 `⌘Z` → 只復原剛輸入的文字，不影響其他標註。
7. （英文與注音輸入法各做一次）輸入文字後按 `Esc`，不點畫布直接按 `N` → 切換到步驟標記；再連續按 `⌘Z` → 文字標註消失，App 不會當掉。
8. 移動一個標註後按 `⌘Z`，選矩形工具在畫布上點一下（不拖曳），再按 `⇧⌘Z` → 重做的是剛才的移動，畫布上沒有多出小點。
9. 輸入文字時按 `⌘A` → 全選文字；`⌘X` 剪下、`⌘V` 貼回。「開啟圖片…」的檔案選擇視窗裡，`⌘A` 可以全選檔案。

### M3 輸出（使用者故事 3）

1. `⌘C` 後貼到「預覽程式」→ 含標註的影像。
2. `⇧⌘S` 存成 PNG 與 JPEG，檔名符合 `TracePixels yyyy-MM-dd HH.mm.ss`，重複儲存會加序號。
3. 把影像從編輯器拖曳到「備忘錄」或訊息視窗。
4. 分享按鈕顯示 macOS 標準分享選單。

### M4 資料庫（使用者故事 4）

1. 做 3 次擷取並標註，結束 App 後重新啟動，開啟資料庫 → 縮圖由新到舊。
2. 雙擊任一項 → 標註仍可個別選取與編輯。
3. 刪除一項 → 先出現確認對話框。

### M5 修飾（使用者故事 5）

1. 裁切後匯出 → 尺寸為裁切範圍；復原後可還原。
2. 加上邊框與陰影 → 預覽與匯出一致。

### M6 一般

1. 切換淺色／深色外觀，編輯器正常顯示（FR-025）。
2. 切換系統語言為英文與繁體中文，介面對應切換（FR-027）。
3. 使用 VoiceOver 可讀出工具列按鈕名稱（FR-028）。
4. 只有選單列圖示（無視窗時），Dock 無圖示；開啟編輯器或資料庫視窗時 Dock 圖示出現，全部關閉後消失（FR-029）。
5. 開啟「偏好設定…」與（撤銷權限後觸發的）權限說明視窗時，**Dock 圖示不會出現**，且視窗能取得鍵盤焦點、可在欄位輸入（例如快速鍵錄製、清除天數）。
6. 以 `nettop` 或 Little Snitch 類工具觀察，應用程式沒有任何對外連線（FR-026）。
