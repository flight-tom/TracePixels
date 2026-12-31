import Foundation
import TracePixelsCore

/// 整個 App 共用的服務：偏好設定、資料庫、Dock 圖示策略。
final class AppEnvironment {
    static let shared = AppEnvironment()

    let preferences: Preferences
    let library: LibraryStore
    let activationPolicy = ActivationPolicyManager()

    private convenience init() {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let directory = support
            .appendingPathComponent("TracePixels", isDirectory: true)
            .appendingPathComponent("Library", isDirectory: true)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        self.init(preferences: Preferences(), library: LibraryStore(directory: directory))
    }

    /// 測試用這個初始化函式帶入暫存的資料庫與偏好設定，不碰使用者的資料。
    init(preferences: Preferences, library: LibraryStore) {
        self.preferences = preferences
        self.library = library
    }
}
