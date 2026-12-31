# 任務：關於 TracePixels

**輸入**：`/specs/004-about-window/` 下的設計文件

**測試**：內容、連結、授權全文與視窗行為先寫測試並確認失敗；畫面依 [quickstart.md](./quickstart.md) 的 M13 驗證。

## Phase 1：使用者故事 1 - 查看版本、授權與作者（P1）

- [X] T001 [US1] 建立 `TracePixelsTests/AboutTests.swift`，並在 `TracePixelsTests/MainMenuTests.swift` 加上選單項目，確認失敗（FR-056～FR-061）
- [X] T002 [US1] 建立 `TracePixels/About/AboutContent.swift`：英文文字、連結、版本、著作權與授權全文（FR-057～FR-060）
- [X] T003 [US1] 建立 `TracePixels/About/AboutWindowController.swift`：視窗、畫面與鍵盤操作（FR-058、FR-061）
- [X] T004 [US1] 在 `TracePixels/App/` 的 `MainMenuBuilder.swift`、`StatusItemController.swift`、`AppDelegate.swift` 加上選單項目與單一視窗（FR-056）
- [X] T005 [US1] 在 `TracePixels.xcodeproj/project.pbxproj` 設定著作權欄位並隨附 `LICENSE`（FR-058、FR-059）
- [X] T006 [US1] 加入 `DOWAYLogo.imageset`，與官網現行檔案逐位元組相同（FR-060）
- [X] T007 [US1] 在 `TracePixels/Resources/Localizable.xcstrings` 補上選單項目與 `en` 翻譯，比對沒有缺漏（FR-057）

- [X] T011 [US1] 在 `TracePixels/About/` 的 `AboutContent.swift` 與 `AboutWindowController.swift` 加上教學影片連結，先在 `TracePixelsTests/AboutTests.swift` 加上網址的測試（FR-062，完成後追加）

## Phase 2：驗證與文件

- [X] T008 檢查淺色與深色畫面，把高度從 712 點降到 664 點（SC-019）
- [X] T009 執行核心與 App 的全部測試，確認沒有回歸
- [X] T010 更新 `README.md`、`CLAUDE.md` 與 001 的 `contracts/commands.md`，撰寫 `verification.md`
