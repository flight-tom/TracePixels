# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## 專案

TracePixels 是原生 macOS 的截圖與標註工具（Swift、Xcode 專案、僅用 Apple 框架）。選單列常駐，以全域快速鍵擷取區域／視窗／全螢幕，在編輯器標註，再複製、儲存、拖曳或分享。範圍外：錄影、GIF、捲動／全景／延遲擷取、OCR、雲端。

專案憲章在 `.specify/memory/constitution.md`，必須遵守。幾條會直接影響日常工作的規則：

- 與使用者的對話與所有文件一律使用**繁體中文（zh-TW）**（程式碼與識別名稱除外）。例外：`README.md` 刻意以英文撰寫，面向公開使用者；功能、快速鍵有變動時要一併更新。
- **所有 commit 訊息、PR 與 issue 一律使用英文**（PR 與 issue 包含標題、描述與留言），在這個 repo 優先於其他地方的語言規則。**合併前先確認 PR 的標題與描述是英文，還有中文就先翻譯並更新 PR，再合併。** Release 的更新清單是從 PR 標題自動產生的，標題是中文就會直接出現在公開的 Release 頁面。
- SDD 流程（specify → clarify → plan → tasks → analyze → implement）由 Claude **自主**執行、不中途詢問；一律在功能分支上工作並建立 PR，不直接推主要分支。**該變更適用的測試全部通過後，直接合併並刪除分支，不用再問使用者**，合併後回報結果與還沒驗證的項目；測試沒過不可以合併。推送版本標籤（發布）仍要先取得同意。
- `TracePixelsCore` 的邏輯**測試先行**；遮蔽不可逆性必須有自動化測試。
- 沒有網路程式碼；擷取與標註只留在本機。

每個功能一個 `specs/<編號>-<名稱>/`（`spec.md`、`plan.md`、`research.md`、`data-model.md`、`tasks.md`、`contracts/`、`quickstart.md`、`verification.md`）：001 是擷取與標註的基礎，002 是開啟與匯入外部圖片，003 是外觀模式切換，004 是「關於」視窗。後面的功能**增補**前面的，不重複內容；`contracts/` 要兩份一起看。程式碼註解引用的 `FR-`／`SC-` 與手動步驟 `M` 編號跨功能連續（FR-031～049、M7～M11 在 002，FR-050～055、M12 在 003，FR-056 起、M13 在 004）。

Spec Kit 自己的檔案（`.claude/skills/speckit-*`、`.specify/scripts/`、`.specify/templates/`）由 `specify` CLI 管理，不要手改。升級用 `specify integration upgrade claude`，內附的 workflow 要另外跑 `specify workflow add speckit`；憲章與 `specs/` 不受影響。

## 指令

```bash
# 以下都在 repo 根目錄執行

# 核心邏輯測試，略過效能測試（無需螢幕，最快的回饋迴圈，建置後約 5 秒）
swift test --package-path Packages/TracePixelsCore --skip PerformanceTests

# 單一測試類別或方法
swift test --package-path Packages/TracePixelsCore --filter RedactionTests
swift test --package-path Packages/TracePixelsCore --filter ExportTests/testPNGRoundTripIsLossless

# 效能測試（SC-004、SC-009、SC-012）；Debug 與 Release 都應通過。量的是實際時間，不要和其他建置同時跑
swift test --package-path Packages/TracePixelsCore --filter PerformanceTests
swift test --package-path Packages/TracePixelsCore -c release --filter PerformanceTests

# App 單元測試（EditorViewModel、編輯器視窗的鍵盤路徑、主選單、外觀；以 App 為宿主，執行時不會註冊快速鍵與選單列圖示）
# MainMenuTests 比對中文選單標題，在英文環境會失敗，所以固定測試語言
xcodebuild -project TracePixels.xcodeproj -scheme TracePixels -testLanguage zh-Hant \
  -destination 'platform=macOS' -derivedDataPath build/DerivedData test
# 單一 App 測試：加上 -only-testing:TracePixelsTests/EditorViewModelTests/testNudgeMovesTheSelectionAndEachNudgeIsOneUndoStep

# 建置 App（產物放在被 .gitignore 忽略的 build/）
xcodebuild -project TracePixels.xcodeproj -scheme TracePixels \
  -configuration Debug -destination 'platform=macOS' -derivedDataPath build/DerivedData build

# 執行
open build/DerivedData/Build/Products/Debug/TracePixels.app

# 擷取耗時日誌（SC-003）：快速鍵→覆蓋層、確認擷取→編輯器。要寫完整路徑：zsh 內建同名的 log 指令，會報「too many arguments」
/usr/bin/log stream --predicate 'subsystem == "com.tracepixels.app"' --level info
```

`TracePixelsTests/` 涵蓋不需要螢幕的 App 狀態邏輯（`EditorViewModel`、主選單），以及不顯示視窗也能測的鍵盤路徑（`EditorWindowTests` 以暫存資料庫建立真正的編輯器視窗，`CaptureOverlayTests` 測模式快速鍵）；需要螢幕、視窗伺服器或權限的行為（擷取、覆蓋層、拖曳、分享…）以各功能 `quickstart.md` 的手動程序驗證（擷取、標註、輸出、資料庫、修飾是 001 的 M1～M6；匯入、Finder 與 Dock 是 002 的 M7～M11；外觀是 003 的 M12，「關於」是 004 的 M13），結果記在同目錄的 `verification.md`，沒驗證的項目要照實標明。

測試全部是 XCTest：`swift test` 最後一行的「0 tests in 0 suites」是空的 Swift Testing 執行，結果要看「Executed N tests」。PR 由 `.github/workflows/test.yml` 自動跑核心與 App 兩組測試（只改 `*.md`、`materials/`、`specs/` 時不跑），**兩組都通過才可以合併**；GitHub 沒有設定強制檢查，不會自己擋下合併，所以合併前要看結果（`gh pr checks <PR> --watch`）。開 PR 前仍要先在本機跑完這兩組，不要拿 GitHub 當第一次測試；改到渲染、匯出或匯入時，還要在本機跑效能測試，因為 PR 的測試不含效能，`release.yml` 的效能測試也只記錄數字、不會擋。macOS 機器額滿時，工作會等約 15 分鐘後失敗（「The job was not acquired by Runner」），那不是程式碼的問題，用 `gh run rerun <編號>` 重跑即可。

## 架構

兩層：**`Packages/TracePixelsCore`**（本地 Swift Package，只用 Foundation／CoreGraphics／CoreText／ImageIO，無 UI 相依）與 **`TracePixels/`**（App target，AppKit＋SwiftUI 混合）。能在無螢幕環境測試的邏輯一律放核心。

### 核心（`TracePixelsCore`）

- **模型**：`Capture`（擷取＋標註＋非破壞性的裁切／縮放／修飾，`schemaVersion` 1）、`Annotation`（`Kind` 十種，座標一律是**影像像素、左上為原點**）、`Style`。`lineWidth`、`fontSize`、遮蔽強度（≥ 8）、`outputScale` 在 setter 與解碼時都夾限。不認得的標註類型解碼時略過但原樣保存（`JSONValue`），儲存時寫回。
- **`EditingDocument`**：編輯器的可變狀態。快照式復原（不設上限）、`beginGesture`／`endGesture` 把拖曳合併成一步、z 順序、命中測試。`Annotation+Transform`（控制點縮放、平移）與 `DraftShape`（拖曳草稿形狀、Shift 約束）是互動用的純邏輯。
- **`Renderer`**：畫布與匯出**共用同一份**程式碼（SC-006）。`composite` = 原圖＋標註；`flatten` = composite → 裁切 → 縮放 → 邊框／陰影／圓角；`encode` 輸出 PNG／JPEG。**遮蔽直接重建像素**（`Redaction`）：輸出只取決於各磁磚的平均值，所以不可還原；遮蔽也會蓋住它下方較低層的標註。合成一律是 8 位元 sRGB：匯入的 Display P3 圖片在資料庫裡保留原色彩空間，但畫布與匯出會轉成 sRGB。
- **`LibraryStore`**（actor）：檔案式資料庫，每個擷取一個 `<UUID>.tracepixelscapture/`（`image.png` 建立後**永不修改**、`document.json`、`thumbnail.jpg`）。原子寫入；`create` 先在 `<UUID>.importing/` 寫齊再一次改名，所以中途失敗不會留下半成品（`list()` 不認 `*.importing`，啟動時 `removeStaleStaging()` 清掉殘留）；損毀或版本較新的項目列為不可用但絕不刪除或覆寫。`save` 只寫 `document.json`，所以縮圖永遠是未標註的原圖。格式見兩份 `contracts/library-format.md`（002 增補 `imported` 來源與暫存目錄）。
- **匯入外部圖片**（功能 002）：`ImageIO` 讀取在 `ImageImporter`（解碼前先用屬性檢查尺寸上限 16384 邊／200 百萬像素、套用 EXIF 方向、保留 alpha 與色彩空間、動態圖只取第 0 格、PNG 額外檢查 IEND），批次在 `LibraryImporter`（單檔失敗不中斷、可取消），彙總規則在 `ImportReport`（開編輯器上限 5、最多列 8 筆失敗）。來源記為 `CaptureSource.imported(fileName:)`，`schemaVersion` 仍是 1（舊版讀到未知來源會當作 `region`）。原檔唯讀，資料庫保有自己的副本。
- 跨 actor 的 `CGImage` 用 `SendableImage` 包裝。

### App

- **組裝**：`main.swift` → `AppDelegate` 建立各協調器並持有視窗；共用服務（`Preferences`、`LibraryStore`、`ActivationPolicyManager`）在 `AppEnvironment.shared`。
- **擷取流程**：`GlobalHotKey`（Carbon，不需輔助使用權限）／選單列 → `CaptureCoordinator`（檢查權限 → `CaptureOverlayController` 每顯示器一個覆蓋層視窗 → `CaptureService` 以 ScreenCaptureKit 擷取 → `LibraryStore.create` → 開編輯器／複製／儲存）。座標換算在核心的 `CaptureGeometry`（可測試）；選取限制在拖曳起點所在的顯示器。覆蓋層自己的視窗 ID 擷取時要排除。
- **編輯器**：每個擷取一個視窗（`EditorWindowRegistry` 保證同一擷取只開一個）。`EditorViewModel` 持有 `EditingDocument` 與選取／工具／樣式，每次變更重新 `Renderer.composite` 並顯示；`CanvasView`（`NSView`，翻轉座標）把滑鼠事件交給 `ToolController`／`SelectionController`；屬性面板與工具列是 SwiftUI。`AutosaveController` 0.5 秒去抖動寫回資料庫，視窗關閉與結束應用程式時同步保存，所以沒有「未儲存」狀態。
- **選單動作**：App 層動作（擷取、開啟、匯入、資料庫、偏好設定）走 `AppMenuActions` 協定，直接指定 target；編輯器動作以字串 selector（`Selector(("saveAs:"))`）沿 responder chain 送到 `EditorWindowController`，**打錯字編譯不會報錯**。單鍵工具快速鍵在 `CanvasView.keyDown` 處理，不放選單的 key equivalent，以免文字輸入時被攔截。每個工具與動作都要有選單項目（FR-028，`MainMenuTests` 把關）。
- **資料庫變更通知**：`LibraryStore` 自己不發通知；在 App 端新增、刪除或清除項目後要發 `.libraryDidChange`，資料庫視窗與偏好設定的用量才會更新。
- **匯入入口**：選單列／主選單「開啟圖片…」（⌘O，匯入並開編輯器）、「匯入…」（⇧⌘I，只匯入）、資料庫視窗的按鈕與 `dropDestination`、`application(_:open:)`（Finder「打開方式」與 Dock 拖放）都呼叫 `ImportCoordinator`（顯示檔案選擇視窗、超過 1 秒才出現的 `ImportProgressPanel`、依 `ImportReport` 開編輯器與顯示單一彙總 `NSAlert`）。`Config/Info-DocumentTypes.plist` 以 `INFOPLIST_FILE` 與自動產生的 Info.plist 合併，宣告 `public.image` 的 `Alternate` 開啟方式（不搶預設程式）；它刻意放在 `TracePixels/` 同步群組之外，否則會被當成資源複製。
- **Dock 圖示**：`LSUIElement` 為真；`ActivationPolicyManager` 只在有**編輯器或資料庫**視窗時切到 `.regular`（FR-029），全關後切回 `.accessory`；偏好設定與權限說明視窗不觸發。
- **外觀**：`AppearanceController` 把偏好設定的「跟隨系統／淺色／深色」設到 `NSApp.appearance`，所有視窗都繼承，新視窗不必處理；它要在建立任何視窗之前建立。介面一律用系統動態顏色。自行以 `NSImage.draw` 繪製的 SF Symbol 不會自動套色（永遠是黑色），要像 `DragSourceView` 一樣指定 `paletteColors`。
- **關於視窗**：文字集中在 `AboutContent`，應使用者要求**一律英文**，用 `Text(verbatim:)`，不要放進本地化目錄；只有選單項目要翻譯。著作權只寫在專案設定的 `INFOPLIST_KEY_NSHumanReadableCopyright`，改了要同步 README。授權全文是專案檔直接引用的 repo 根目錄 `LICENSE`。DOWAY 介紹與產品連結取自官網英文版，官網更新時要跟著改；標誌不在 GPL 授權範圍內。
- 偏好設定存 `UserDefaults`（`Preferences`）。**不啟用 App Sandbox**，啟用 Hardened Runtime，ad-hoc 簽署。App 的 Release 組態要保留 `CODE_SIGN_INJECT_BASE_ENTITLEMENTS = NO`：拿掉的話，`xcodebuild build` 會自動加入除錯用的 `get-task-allow`（v0.3.1 的發行版就帶著），削弱 Hardened Runtime，也無法公證；`release.yml` 會檢查。Debug 組態要留著它，才能附加除錯器。

## 注意事項

- **專案檔是手寫的**，使用檔案系統同步群組：在 `TracePixels/` 或 `TracePixelsTests/` 下新增檔案**不需要**修改 `project.pbxproj`。環境沒有 xcodegen／tuist，也不要為此安裝。
- **語言模式**：核心用 Swift 6；App target 用 Swift 5（AppKit 回呼的嚴格並行檢查成本高於收益）。從非隔離的閉包（Carbon 回呼、`Actions` 閉包）呼叫 `@MainActor` 程式碼時用 `MainActor.assumeIsolated`。
- **核心在 Debug 組態也以 `-O` 編譯**（`Package.swift` 的 `unsafeFlags`，僅本地套件允許）：渲染器的像素迴圈在 `-Onone` 下慢近百倍，畫布會卡。像素緩衝用 `calloc`，不要用 `[UInt8](repeating:count:)`（Debug 下是未特化的泛型）。
- **本地化**：`Localizable.xcstrings`，開發語言 `zh-Hant`，key 就是中文原文。用 `xcodebuild`／`swift build` 建置**不會**回寫目錄；新增使用者可見字串後，要補上 `en` 翻譯（可從 `build/DerivedData/**/TracePixels.build/**/*.stringsdata` 取出所有 key 比對缺漏）。
- **復原與重做要經過 `EditorWindow`**：`NSWindow` 自己就實作了 `undo:`／`redo:`，在回應鏈中排在視窗控制器前面，所以選單的 `⌘Z` 送不到控制器（v0.2.0 以前因此完全沒作用）。`EditorWindow` 覆寫後轉交：正在輸入文字時給輸入框，其他時候給文件。文字輸入框一定要用自己的 `UndoManager`，用視窗的會在輸入框移除後留下懸空的紀錄，再復原就當機。
- **覆蓋層的透明區域會讓點擊穿過去**：視窗與全螢幕模式把目標「挖空」成透明，`OverlayWindow` 一定要明確設定 `ignoresMouseEvents = false`（預設值相同，但沒設定時 macOS 依透明度決定）。拿掉的話高亮一切正常，但永遠截不到圖，而且自動測試測不到；改動覆蓋層後要照 001 的 M1 實際點選。
- **快速鍵被占用時，`RegisterEventHotKey` 仍回報成功**，只是收不到事件。`GlobalHotKey` 先以獨占方式試註冊再放掉，並比對 `CopySymbolicHotKeys`；不要改成一直獨占，會讓別的程式收不到。其他程式以一般方式註冊同一組時偵測不到。系統清單裡的字母鍵帶 Fn 旗標（0x20000）代表要按 🌐，不可以一律忽略。
- **ScreenCaptureKit 的 `contentRect` 不含視窗陰影**，而畫布放不下時會把視窗連同陰影一起縮小（只縮小、不放大）。含陰影時要先給大一點的畫布，再用核心的 `WindowShadow.cropped` 裁掉透明部分。
- **單鍵快速鍵用 `NSEvent.shortcutLetter`**，不要直接比對 `charactersIgnoringModifiers`：注音輸入法下它是注音符號。
- **自己建立的 `NSAccessibilityElement` 要有人持有**：系統不持有它們，只從 `accessibilityChildren()` 回傳的話會立刻被釋放，VoiceOver 讀到空的項目。
- **不要在 `Task` 裡直接呼叫 `runModal()`**：等待期間主佇列會停住（資料庫視窗不更新），而且可能剛好在拖放動畫的巢狀 run loop 裡執行，拖曳的圖示就一直留在畫面上。用 `NSApp.performFromEventLoop`（見 `ImportCoordinator`）；改動後要實際從 Finder 拖放確認。
- **放棄拖曳草稿用 `cancelGesture()`**，不要用 `endGesture()` 加 `undo()`：那會清掉重做紀錄。
- **`NSTextView` 的 Esc 對應 `complete:`**，不是 `cancelOperation:`；文字就地編輯的委派兩個都要接。
- **App 測試不可以依賴螢幕的解析度**：GitHub 的機器是 1 倍、開發用的 Mac 是 2 倍，`bitmapImageRepForCachingDisplay` 會跟著螢幕走。要檢查像素時，自己建立固定倍率的 `NSBitmapImageRep`（見 `AppearanceTests`）。
- **App 測試不要讀 repo 裡的檔案**：測試在 App 內執行，repo 在外接磁碟時 macOS 會停下來詢問存取權限，測試會卡住近一分鐘。要比對檔案內容就比對雜湊值或 App 套件內的副本。
- **`NSWindow` 收到 Esc 不會呼叫 `cancelOperation:`**：要讓一般視窗能以 Esc 關閉，覆寫視窗的 `keyDown(with:)`（見 `AboutWindow`）。
- **CoreGraphics 字形快取**：同字型與大小的第一次繪製與之後的邊緣像素有細微差異。比對渲染結果的測試要先渲染一次再比。
- **開發時的螢幕擷取權限**：ad-hoc 簽署的 build 每次重新建置後，macOS 可能要求重新授權；擷取空白或被拒絕時，到「系統設定 › 隱私權與安全性 › 螢幕與系統音訊錄製」移除舊項目後重新授權。在沒有此權限的環境（例如本機 CI、沙箱 shell）無法驗證覆蓋層與實際擷取。
- **專案放在外接磁碟時**：改過程式碼後，App 測試可能卡在啟動，最後報「The test runner hung before establishing connection」。程序卡在 `dyld` 開啟檔案（還沒進 `main`），看起來是簽章變了，macOS 在等人允許存取外接磁碟。把 `-derivedDataPath` 改到內建磁碟（例如 `/tmp/TracePixels-DD`）即可。
- **不碰真實資料地執行 App**：`open -n -a <TracePixels.app> --env CFFIXED_USER_HOME=<暫存目錄> [圖片] --args -appearance dark`。資料庫會導向暫存目錄；`-appearance` 這類參數只覆寫這次執行的偏好設定，不會寫回。由 Finder 或 Dock 啟動時帶不到 `--env`，會寫進真實資料庫：要測「打開方式」與冷啟動時，把 App 複製到一般目錄，在副本的 `Info.plist` 加上 `LSEnvironment`（`CFFIXED_USER_HOME`）並重新簽署（`codesign --force --deep -s -`）。
- **匯入的效能特性**：匯入時的成本幾乎全在 `image.png` 的 PNG 編碼（ImageIO 沒有壓縮等級選項，濾波器選項只省約 30%）。可壓縮的截圖類 12 百萬像素約 0.1 秒；近乎雜訊的 12 百萬像素照片約 1.7 秒、輸出約 30 MB。SC-009 因此分兩層（截圖 1 秒、照片 3 秒），照片情境靠超過 1 秒才出現的進度面板承接。不要為此自己寫 PNG 編碼器（見 `specs/002-open-import-external-images/research.md` D-18）。
- **ImageIO 對截斷檔很寬鬆**：被截斷的 PNG／JPEG 仍會解出（缺的部分補空白）並回報成功。目前只對 PNG 檢查 IEND 結尾；JPEG 常有合法的結尾雜訊，加同樣的檢查會誤殺好檔案。
- **開發時別與已安裝的版本同時執行**：`/Applications/TracePixels.app` 若正在執行，`open` 開發版會與它共用 bundle id（全域快速鍵、選單列圖示都會衝突）。驗證前先結束已安裝的版本。
- **App 圖示**由 `scripts/make-app-icon.swift`（CoreGraphics 向量繪製，每個尺寸各自渲染）產生，輸出就是 `Assets.xcassets/AppIcon.appiconset/` 的 PNG：要改圖示就改腳本再重跑 `swift scripts/make-app-icon.swift TracePixels/Resources/Assets.xcassets/AppIcon.appiconset`，不要手改 PNG。選單列圖示是 SF Symbol（`camera.viewfinder`，樣板圖），與 App 圖示無關。
- **自動建置與發行**由 `.github/workflows/release.yml` 負責。`master` 每次更新都跑核心測試、建置並打包 DMG（效能測試也會跑，但共用機器的速度不穩，所以只把數字寫進執行摘要，超過上限時顯示警告，不擋建置與發行），上傳為 Actions 成品，以 `git describe` 命名（`TracePixels-0.1.0-18-g36accc3`），不建立 Release；連續更新時只建置最新的 commit。發行：推送 `v<主>.<次>.<修>` 標籤 → 跑核心測試、建置 Universal Release、以 `scripts/make-dmg.sh` 打包、發布到 GitHub Release（0.x 標為預覽版）。版本號取自標籤（覆寫 `MARKETING_VERSION`；非標籤建置用最近一個標籤的版本號），組建號取自 `run_number`。修改工作流程的 PR 與手動觸發只建置、上傳成品並演練下載與校驗，不建立 Release（發布步驟以 `github.ref_type == 'tag'` 把關）。簽章仍是 ad-hoc、**未公證**（下載者要在「隱私權與安全性」按「強制打開」，英文介面是 Open Anyway）；若要公證需另加 Developer ID 憑證與 secrets，不在目前範圍。要在本機驗證打包，照工作流程的指令跑 `xcodebuild`（`ARCHS="arm64 x86_64" ONLY_ACTIVE_ARCH=NO`）再執行 `scripts/make-dmg.sh`。
- **影片素材**放在 `materials/`（宣傳短片與教學影片的原檔、字幕、縮圖與製作程式，做法見 `materials/README.md`），不參與建置。`materials/promo/source/PromoFrames.swift` 是借用測試環境輸出編輯器畫面的產生器，只在重做影片時暫時複製到 `TracePixelsTests/`，不要留在那裡。
- 新增或修改字串後，記得同步對應功能的 `quickstart.md` 手動驗證步驟與 `verification.md`。

## 影片、圖片的對外上傳與發文

使用者要求（2027-01-01）：所有影片、圖片對外的上傳與發文（YouTube、Facebook、LinkedIn 等）都由 doway-home 的 agent 負責，不論用哪個 Claude 帳號。這個 repo 的 agent 只製作素材，不自己上傳或發文，也不用為此詢問使用者。

- **怎麼交接**：用 SendMessage 交給 doway-home，附上檔案的絕對路徑、語言、標題、說明與貼文文案、要放的連結，以及不能寫的內容。它不在線上時先保留素材，等它上線再交。
- **完成後**：doway-home 會回覆網址，README 的影片連結與縮圖由這個 repo 更新。
- **不在此限**：`README.md`、GitHub Release 與程式裡的圖片照常自己處理。
- 這個 repo 是公開的：不要寫入使用者的個人帳號名稱或私有 repo 的細節。
