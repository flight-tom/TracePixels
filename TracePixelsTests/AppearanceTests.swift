import AppKit
import Carbon.HIToolbox
import XCTest
@testable import TracePixels

/// 外觀模式（功能 003）：預設值、保存、對應的外觀，以及套用的時機。
@MainActor
final class AppearanceTests: XCTestCase {
    private var defaults: UserDefaults!
    private var suite: String!

    override func setUp() {
        suite = "TracePixelsTests-\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suite)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suite)
    }

    func testDefaultsToFollowingTheSystem() {
        XCTAssertEqual(Preferences(defaults: defaults).appearance, .system)
    }

    func testChoiceSurvivesARelaunch() {
        for mode in AppearanceMode.allCases {
            Preferences(defaults: defaults).appearance = mode
            XCTAssertEqual(Preferences(defaults: defaults).appearance, mode)
        }
    }

    func testUnknownStoredValueFallsBackToTheSystem() {
        defaults.set("sepia", forKey: "appearance")
        XCTAssertEqual(Preferences(defaults: defaults).appearance, .system)
    }

    func testOnlyTheSystemModeLeavesTheAppearanceUnspecified() {
        XCTAssertNil(AppearanceMode.system.nsAppearance)
        XCTAssertEqual(AppearanceMode.light.nsAppearance?.name, .aqua)
        XCTAssertEqual(AppearanceMode.dark.nsAppearance?.name, .darkAqua)
    }

    /// 建立控制器的當下就要套用已保存的選擇，第一個視窗才不會閃過另一種外觀（FR-052）。
    func testAppliesTheStoredChoiceImmediatelyAndThenEveryChange() {
        let preferences = Preferences(defaults: defaults)
        preferences.appearance = .dark
        var applied: [NSAppearance.Name?] = []
        let controller = AppearanceController(preferences: preferences) { applied.append($0?.name) }
        XCTAssertEqual(applied, [.darkAqua])

        preferences.appearance = .light
        preferences.appearance = .system
        XCTAssertEqual(applied, [.darkAqua, .aqua, nil])
        withExtendedLifetime(controller) {}
    }

    /// 預設的套用方式要真的作用在整個 App：新視窗與畫面上的視窗都立即改變（FR-051）。
    /// 用看得見的視窗測試：AppKit 對隱藏的視窗會延後約 0.25 秒才更新。
    func testNewAndExistingWindowsInheritTheChosenAppearance() {
        let original = NSApp.appearance
        defer { NSApp.appearance = original }
        let preferences = Preferences(defaults: defaults)
        let controller = AppearanceController(preferences: preferences)
        let existing = makeWindow()
        existing.alphaValue = 0
        existing.orderFrontRegardless()
        defer { existing.orderOut(nil) }

        for (mode, name) in [(AppearanceMode.dark, NSAppearance.Name.darkAqua), (.light, .aqua), (.dark, .darkAqua)] {
            preferences.appearance = mode
            XCTAssertEqual(resolved(makeWindow()), name, "新視窗")
            XCTAssertEqual(resolved(existing), name, "已開啟的視窗")
        }
        preferences.appearance = .system
        XCTAssertNil(NSApp.appearance)
        withExtendedLifetime(controller) {}
    }

    /// 「拖曳匯出」圖示是自行繪製的，不像 SwiftUI 的圖示會自動套色；深色下要是淺色，淺色下要是深色。
    func testDragHandleIconContrastsWithTheToolbarInBothAppearances() throws {
        XCTAssertLessThan(try iconLuminance(.aqua), 0.4)
        XCTAssertGreaterThan(try iconLuminance(.darkAqua), 0.6)
    }

    /// 圖示不透明部分的平均亮度（0 為黑、1 為白）。固定以 2 倍解析度繪製：1 倍時線條太細，每個像素都是半透明，
    /// 會全部被略過，而 GitHub 的機器與一般螢幕都是 1 倍。
    private func iconLuminance(_ name: NSAppearance.Name) throws -> Double {
        let view = DragSourceNSView(frame: NSRect(x: 0, y: 0, width: 26, height: 22))
        view.appearance = NSAppearance(named: name)
        let rep = try XCTUnwrap(NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: 52, pixelsHigh: 44, bitsPerSample: 8, samplesPerPixel: 4,
            hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0))
        rep.size = view.bounds.size
        view.cacheDisplay(in: view.bounds, to: rep)
        var total = 0.0, count = 0.0
        for y in 0..<rep.pixelsHigh {
            for x in 0..<rep.pixelsWide {
                guard let c = rep.colorAt(x: x, y: y)?.usingColorSpace(.sRGB), c.alphaComponent > 0.5 else { continue }
                total += (c.redComponent + c.greenComponent + c.blueComponent) / 3
                count += 1
            }
        }
        XCTAssertGreaterThan(count, 0, "圖示沒有畫出來")
        return total / max(count, 1)
    }

    /// 偏好設定視窗曾經縮到只剩分頁列，切換就按不到了（FR-050）。
    func testSettingsWindowIsTallEnoughToShowItsContent() throws {
        let preferences = Preferences(defaults: defaults)
        // 不常用的組合，避免測試時占用使用者的全域快速鍵。
        preferences.hotKey = HotKeyCombo(keyCode: UInt32(kVK_F13), modifiers: UInt32(controlKey | optionKey | cmdKey))
        let controller = SettingsWindowController(
            environment: .shared, hotKeyController: HotKeyController(preferences: preferences) {})
        let content = try XCTUnwrap(controller.window?.contentView)
        XCTAssertGreaterThan(content.fittingSize.height, 400)
    }

    private func makeWindow() -> NSWindow {
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 80, height: 40), styleMask: .titled, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        return window
    }

    private func resolved(_ window: NSWindow) -> NSAppearance.Name? {
        window.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua])
    }
}
