# 任務：外觀模式切換

**輸入**：`/specs/003-appearance-mode/` 下的設計文件

**測試**：預設值、保存、對應與套用時機先寫測試並確認失敗；畫面依 [quickstart.md](./quickstart.md) 的 M12 驗證。

## Phase 1：使用者故事 1 - 選擇介面外觀（P1）

- [X] T001 [US1] 建立 `TracePixelsTests/AppearanceTests.swift`：data-model.md 的 `Preferences.appearance` 預設值、保存與未知值；三種模式對應的 `NSAppearance`；控制器建立當下與每次變更都套用。確認失敗（FR-050～FR-053）
- [X] T002 [US1] 建立 `TracePixels/Settings/AppearanceMode.swift`：`AppearanceMode` 與 `AppearanceController`
- [X] T003 [US1] 在 `TracePixels/Settings/Preferences.swift` 新增 data-model.md 的 `Preferences.appearance`
- [X] T004 [US1] 在 `TracePixels/App/AppDelegate.swift` 建立任何視窗之前先建立 `AppearanceController`（FR-052）
- [X] T005 [US1] 在 `TracePixels/Settings/GeneralSettingsView.swift` 加上三選一切換與說明文字（FR-050、FR-055）
- [X] T006 [US1] 在 `TracePixels/Resources/Localizable.xcstrings` 補上新字串與 `en` 翻譯，比對沒有缺漏（FR-055）

## Phase 2：驗證與文件

- [X] T007 實際截圖檢查編輯器、資料庫、偏好設定與權限說明視窗的淺色與深色畫面，修正發現的問題（SC-016）。發現並修正：深色下「拖曳匯出」圖示是黑色（`TracePixels/Editor/DragSourceView.swift`）、偏好設定視窗縮到看不見內容（`TracePixels/Settings/SettingsWindowController.swift`），兩者都有回歸測試
- [X] T008 執行核心與 App 的全部測試，確認沒有回歸
- [X] T009 更新 `README.md`、`CLAUDE.md`，撰寫 `verification.md`
