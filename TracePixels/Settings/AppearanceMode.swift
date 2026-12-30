import AppKit
import Combine

/// 介面外觀（FR-050）。只影響 TracePixels 自己的介面，不影響擷取與匯出的影像。
enum AppearanceMode: String, CaseIterable, Identifiable {
    case system
    case light
    case dark

    var id: Self { self }

    var title: String {
        switch self {
        case .system: String(localized: "跟隨系統")
        case .light: String(localized: "淺色")
        case .dark: String(localized: "深色")
        }
    }

    /// `nil` 表示不指定：由 AppKit 追蹤系統外觀，系統切換時所有視窗立即更新。
    var nsAppearance: NSAppearance? {
        switch self {
        case .system: nil
        case .light: NSAppearance(named: .aqua)
        case .dark: NSAppearance(named: .darkAqua)
        }
    }
}

/// 把偏好設定的外觀套用到整個 App；視窗、對話框與 SwiftUI 內容都從 `NSApp` 繼承。
/// 訂閱當下就會套用目前的值，所以要在建立任何視窗之前建立它，才不會閃過另一種外觀（FR-052）。
@MainActor
final class AppearanceController {
    private var subscription: AnyCancellable?

    init(preferences: Preferences, apply: @escaping (NSAppearance?) -> Void = { NSApp.appearance = $0 }) {
        subscription = preferences.$appearance.sink { apply($0.nsAppearance) }
    }
}
