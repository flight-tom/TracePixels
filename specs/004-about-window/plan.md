# 實作計畫：關於 TracePixels

**分支**：`004-about-window` | **日期**：2026-12-31 | **規格**：[spec.md](./spec.md)

## 摘要

新增「關於 TracePixels」視窗，由主選單與選單列圖示開啟，顯示版本、著作權、GPL-3.0 授權與 DOWAY 介紹。內容一律英文。決策與替代方案見 [research.md](./research.md)。

## 技術脈絡

**語言／版本**：App target，Swift 5 語言模式（沿用功能 001）

**主要相依**：AppKit、SwiftUI。無新增套件

**儲存**：無，所以沒有 `data-model.md`

**測試**：`TracePixelsTests/AboutTests.swift`（XCTest）；畫面以 [quickstart.md](./quickstart.md) 的 M13 驗證

**目標平台**：macOS 14.0 以上

**規模／範圍**：新增 2 個原始檔、1 個測試檔與標誌圖檔；修改 3 個原始檔、專案檔與本地化目錄

## 憲章檢查

| 原則 | 檢查 | 結果 |
|------|------|------|
| I. 原生 macOS，純 Swift | AppKit 視窗與 SwiftUI 內容 | ✅ 通過 |
| II. 隱私與本機優先 | 沒有網路程式碼；連結交給預設瀏覽器，標誌與授權全文隨 App 提供 | ✅ 通過 |
| III. 非破壞性編輯，不可逆遮蔽 | 不碰影像與渲染；核心沒有修改 | ✅ 通過 |
| IV. 核心邏輯測試先行 | 沒有核心邏輯；內容、連結與視窗行為先寫測試 | ✅ 通過 |
| V. 簡單與範圍紀律 | 追溯到 FR-056～FR-061；無新相依，不含檢查更新 | ✅ 通過 |
| VI. 繁體中文溝通與文件 | 設計文件皆為 zh-TW；視窗內容依使用者指定為英文 | ✅ 通過 |
| VII. 自主執行 SDD 流程 | 決策記錄於 spec 與 research，未在過程中提問 | ✅ 通過 |

## 專案結構

```text
TracePixels/
├── About/
│   ├── AboutContent.swift               # 新：英文文字、連結、版本與授權全文
│   └── AboutWindowController.swift      # 新：視窗與畫面
├── App/
│   ├── AppDelegate.swift                # 改：開啟視窗，保證只有一個
│   ├── MainMenuBuilder.swift            # 改：TracePixels 選單第一項
│   └── StatusItemController.swift       # 改：選單列選單
└── Resources/
    ├── Assets.xcassets/DOWAYLogo.imageset/  # 新：官網現行的橘色標誌
    └── Localizable.xcstrings            # 改：選單項目與 en 翻譯
TracePixels.xcodeproj/project.pbxproj    # 改：著作權欄位、隨附 LICENSE
TracePixelsTests/AboutTests.swift        # 新
```

## 複雜度追蹤

無違反項目，無需填寫。
