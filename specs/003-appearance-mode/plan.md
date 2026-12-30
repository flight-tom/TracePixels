# 實作計畫：外觀模式切換

**分支**：`003-appearance-mode` | **日期**：2026-12-30 | **規格**：[spec.md](./spec.md)

## 摘要

在偏好設定「一般」分頁加上「跟隨系統／淺色／深色」切換。選擇存在 `UserDefaults`，由一個 `AppearanceController` 訂閱並設定 `NSApp.appearance`；`nil` 代表跟隨系統。AppKit 與 SwiftUI 視窗都會繼承它，所以各視窗不需要個別處理。決策與替代方案見 [research.md](./research.md)。

## 技術脈絡

**語言／版本**：App target，Swift 5 語言模式（沿用功能 001）

**主要相依**：AppKit（`NSAppearance`）、Combine、SwiftUI。無新增套件

**儲存**：`UserDefaults` 的 `appearance` 鍵（見 [data-model.md](./data-model.md)）

**測試**：`TracePixelsTests/AppearanceTests.swift`（XCTest）；畫面以 [quickstart.md](./quickstart.md) 的 M12 驗證

**目標平台**：macOS 14.0 以上

**專案類型**：desktop-app

**限制**：必須在第一個視窗建立前套用（FR-052）

**規模／範圍**：新增 1 個原始檔與 1 個測試檔，修改 5 個原始檔與本地化目錄

## 憲章檢查

| 原則 | 檢查 | 結果 |
|------|------|------|
| I. 原生 macOS，純 Swift | 使用 `NSApp.appearance`，沒有自製主題系統 | ✅ 通過 |
| II. 隱私與本機優先 | 只存一個本機偏好設定 | ✅ 通過 |
| III. 非破壞性編輯，不可逆遮蔽 | 不碰影像與渲染；核心沒有修改 | ✅ 通過 |
| IV. 核心邏輯測試先行 | 沒有核心邏輯；App 端的預設值、保存、對應與套用時機先寫測試 | ✅ 通過 |
| V. 簡單與範圍紀律 | 追溯到 FR-050～FR-055；無新相依，不含每視窗外觀或排程 | ✅ 通過 |
| VI. 繁體中文溝通與文件 | 所有設計文件皆為 zh-TW | ✅ 通過 |
| VII. 自主執行 SDD 流程 | 決策記錄於 spec 與 research，未向使用者提問 | ✅ 通過 |

## 專案結構

```text
TracePixels/
├── App/AppDelegate.swift                # 改：建立任何視窗之前先套用外觀
├── Settings/
│   ├── AppearanceMode.swift             # 新：AppearanceMode 與 AppearanceController
│   ├── Preferences.swift                # 改：appearance 偏好設定
│   ├── GeneralSettingsView.swift        # 改：三選一切換
│   └── SettingsWindowController.swift   # 改：明確指定高度，內容才看得見
├── Editor/DragSourceView.swift          # 改：「拖曳匯出」圖示隨外觀套色
└── Resources/Localizable.xcstrings      # 改：新字串與 en 翻譯
TracePixelsTests/AppearanceTests.swift   # 新
```

**結構決策**：`NSAppearance` 屬於 AppKit，核心不可有 UI 相依，所以全部放在 App target。

## 複雜度追蹤

無違反項目，無需填寫。
