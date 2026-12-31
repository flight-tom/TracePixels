# 研究與決策：關於 TracePixels

## D-01 自製視窗，不用系統的「關於」面板

- **決策**：以 `NSWindow` 加 SwiftUI 內容製作，與偏好設定視窗相同做法。
- **理由**：要有標誌、產品連結與授權全文按鈕，版面要與 EzAccounting 一致。
- **替代方案**：`orderFrontStandardAboutPanel(options:)` 的 credits 可放連結，但沒有按鈕與卡片，也無法顯示授權全文。

## D-02 文字寫在程式裡，不進本地化目錄

- **決策**：文字集中在 `AboutContent`，以 `Text(verbatim:)` 顯示。
- **理由**：使用者指定英文。放進 `Localizable.xcstrings` 會依介面語言切換，也會被當成缺少中文的字串。選單項目仍走本地化目錄。

## D-03 著作權只寫在專案設定

- **決策**：`INFOPLIST_KEY_NSHumanReadableCopyright` 是唯一來源，視窗在執行時讀取。Finder 的「取得資訊」也會顯示同一行。
- **理由**：之後要變更著作權人時，只需改這裡與 README。

## D-04 授權全文引用 repo 根目錄的 `LICENSE`

- **決策**：專案檔以檔案參照把 `LICENSE` 加入資源，在 App 內以唯讀文字顯示。
- **理由**：不複製第二份，就不會不一致。
- **替代方案**：
  - 以外部程式開啟（EzAccounting 的做法）：檔案沒有副檔名，而且使用者若改到套件內的檔案，簽章會失效。
  - 放進 `TracePixels/` 同步群組：要多維護一份。
- **測試**：比對 SHA-256，不從 repo 讀檔。測試在 App 內執行，讀取外接磁碟上的 repo 會讓 macOS 停下來詢問權限，實測卡了 52 秒。

## D-05 Esc 在視窗的 `keyDown` 處理

- **背景**：實測 `NSWindow` 收到 Esc 時會走到 `keyDown(with:)`，但不會呼叫 `cancelOperation(_:)`；一個 SwiftUI 按鈕也只能有一組快速鍵，已經給了 Return。
- **決策**：覆寫視窗的 `keyDown(with:)`。授權全文是另一個視窗（sheet），它的 Done 按鈕使用 `.cancelAction`，所以 Esc 只會關閉最上層的那一個。

## D-06 顯示前先設定視窗大小

- **背景**：`NSHostingController` 的內容在視窗顯示之前高度是 0，此時置中，視窗出現後會偏下。
- **決策**：建立視窗時以 `fittingSize` 設定內容大小。

## D-07 教學影片只放連結，不在 App 內播放

- **決策**：以預設瀏覽器開啟 YouTube，由使用者於 2026-12-31 決定。
- **替代方案**：
  - 以 `WKWebView` 內嵌 YouTube：實測可以播放，但 App 會連到 Google，README 與官網「沒有網路程式碼」的說法就不再成立，也牴觸憲章原則 II 的精神。
  - 把影片放進 App：離線可播，但下載大小會從約 2 MB 變成 11 MB。
