import AppKit
import TracePixelsCore
import SwiftUI

/// 偏好設定視窗。各分頁見 `*SettingsView`。
final class SettingsWindowController: NSWindowController, NSWindowDelegate {
    private let hotKeyController: HotKeyController

    init(environment: AppEnvironment, hotKeyController: HotKeyController) {
        self.hotKeyController = hotKeyController
        let root = SettingsRootView(preferences: environment.preferences, hotKeyController: hotKeyController, library: environment.library)
        let hosting = NSHostingController(rootView: root)
        let window = NSWindow(contentViewController: hosting)
        window.title = String(localized: "偏好設定")
        window.styleMask = [.titled, .closable]
        window.isReleasedWhenClosed = false
        super.init(window: window)
        window.delegate = self
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) 未實作") }

    /// 打開偏好設定或從別的 App 切回來時，快速鍵的占用情形可能已經改變。
    func windowDidBecomeKey(_ notification: Notification) {
        hotKeyController.refresh()
    }

    /// 偏好設定視窗不觸發 Dock 圖示（FR-029：只有編輯器與資料庫視窗才會）。
    func show() {
        window?.center()
        showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
}

private struct SettingsRootView: View {
    @ObservedObject var preferences: Preferences
    @ObservedObject var hotKeyController: HotKeyController
    let library: LibraryStore

    var body: some View {
        TabView {
            GeneralSettingsView(preferences: preferences)
                .tabItem { Label("一般", systemImage: "gearshape") }
            CaptureSettingsView(preferences: preferences, hotKeyController: hotKeyController)
                .tabItem { Label("擷取", systemImage: "camera.viewfinder") }
            ExportSettingsView(preferences: preferences)
                .tabItem { Label("輸出", systemImage: "square.and.arrow.up") }
            LibrarySettingsView(library: library)
                .tabItem { Label("資料庫", systemImage: "photo.on.rectangle") }
        }
        // 高度要明確指定：`Form` 可捲動，沒有自己的高度，否則視窗會縮到只剩分頁列、看不到內容。
        .frame(width: 520, height: 510)
        .padding(20)
    }
}
