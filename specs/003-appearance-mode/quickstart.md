# 快速入門：外觀模式切換的測試與驗證

## 自動化測試

```bash
xcodebuild -project TracePixels.xcodeproj -scheme TracePixels -testLanguage zh-Hant \
  -destination 'platform=macOS' -derivedDataPath build/DerivedData \
  -only-testing:TracePixelsTests/AppearanceTests test
```

| 規格項目 | 驗證方式 |
|----------|----------|
| FR-050 預設值 | `AppearanceTests`：全新的偏好設定為「跟隨系統」 |
| FR-051 立即套用 | `AppearanceTests`：每次變更都套用對應的外觀 |
| FR-052 保存、啟動時套用、無法辨識的值 | `AppearanceTests`：重新建立偏好設定後仍在；建立控制器當下就套用；未知值回到「跟隨系統」 |
| FR-053 固定與跟隨 | `AppearanceTests`：「跟隨系統」不指定外觀，其餘指定；系統切換的即時反映見 M12 |

## 手動驗證

### M12 外觀模式（使用者故事 1）

先結束已安裝的 TracePixels，再執行開發版。

1. 開啟編輯器、資料庫與偏好設定。在「一般」分頁依序選「淺色」、「深色」、「跟隨系統」→ 三個視窗都立即改變，沒有殘留另一種外觀的區塊。
2. 選「深色」，結束並重新啟動，開啟任一視窗 → 一出現就是深色，沒有閃過淺色。
3. 選「跟隨系統」，在「系統設定 › 外觀」切換 → 已開啟的視窗立即跟著改變。
4. 選「淺色」，再切換系統外觀 → TracePixels 維持淺色，選單列圖示仍清楚。
5. 在淺色與深色各複製一次同一個擷取 → 貼上的影像相同。
6. 擷取覆蓋層的模式列、刪除確認與檔案選擇視窗都使用所選的外觀。
7. 只用鍵盤與 VoiceOver 操作切換 → 讀出「外觀」與目前選項。

不想改動自己的設定時，可用啟動參數暫時指定：`open build/DerivedData/Build/Products/Debug/TracePixels.app --args -appearance light`。
