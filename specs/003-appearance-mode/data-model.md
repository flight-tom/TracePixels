# 資料模型：外觀模式切換

增補[功能 001 的 Preferences](../001-screenshot-capture-annotation/data-model.md#preferences偏好設定)。資料庫與 `document.json` 沒有變更。

| 鍵 | 型別 | 預設 | 規則 |
|----|------|------|------|
| `appearance` | 字串：`system`／`light`／`dark` | `system` | 其他值一律視為 `system`（FR-052） |
