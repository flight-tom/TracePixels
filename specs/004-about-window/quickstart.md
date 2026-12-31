# 快速入門：關於 TracePixels 的測試與驗證

## 自動化測試

```bash
xcodebuild -project TracePixels.xcodeproj -scheme TracePixels -testLanguage zh-Hant \
  -destination 'platform=macOS' -derivedDataPath build/DerivedData \
  -only-testing:TracePixelsTests/AboutTests test
```

| 規格項目 | 驗證方式 |
|----------|----------|
| FR-056 選單項目 | `AboutTests`、`MainMenuTests`：主選單第一項；選單列與單一視窗見 M13 |
| FR-057 只有英文 | `AboutTests`：以中文介面執行，內容不含漢字 |
| FR-058 版本與著作權 | `AboutTests`：與 App 套件的欄位相同 |
| FR-059 授權全文 | `AboutTests`：SHA-256 與 GNU 官方全文相同 |
| FR-060 標誌與連結 | `AboutTests`：每個名稱的網址、標誌比例、授權排除聲明 |
| FR-062 教學影片 | `AboutTests`：網址；實際開啟見 M13 |
| FR-061、SC-019 鍵盤與大小 | `AboutTests`：Esc 與 Return 關閉視窗；內容不截斷，高度不超過 680 點 |

## 手動驗證

### M13 關於視窗（使用者故事 1）

1. 啟動 App → 沒有自動出現任何視窗。從選單列圖示選「關於 TracePixels」→ 視窗出現在最前面，Dock 圖示沒有出現，版本與「取得資訊」相同。
2. 再選一次 → 仍只有一個視窗。
3. 開啟編輯器，從 TracePixels 選單第一項開啟 → 相同的視窗。
4. 按 License → 顯示授權全文，可捲動與選取，不能修改；按 Esc → 只關閉授權全文，再按一次 Esc → 關閉視窗。
5. 依序按教學影片、標誌、Source Code、官網與每個產品 → 以預設瀏覽器開啟英文頁面（StockWar 為繁體中文）。
6. 在偏好設定切換淺色與深色，並把介面語言改為英文重開 → 畫面清楚，內容都是英文，選單項目隨語言改變。
7. 以 VoiceOver 瀏覽 → 讀得到標題、每個按鈕與連結，標誌讀作「DOWAY」。
