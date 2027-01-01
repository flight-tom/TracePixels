import Carbon.HIToolbox
import XCTest
@testable import TracePixels

/// 擷取快速鍵被占用的判斷。真正的跨程式占用由視窗伺服器決定，見 001 的 quickstart M1。
@MainActor
final class HotKeyTests: XCTestCase {
    private func entry(_ keyCode: Int, _ modifiers: Int, enabled: Bool = true) -> [String: Any] {
        [kHISymbolicHotKeyCode as String: keyCode, kHISymbolicHotKeyModifiers as String: modifiers,
         kHISymbolicHotKeyEnabled as String: enabled]
    }

    private func combo(_ keyCode: Int, _ modifiers: Int) -> HotKeyCombo {
        HotKeyCombo(keyCode: UInt32(keyCode), modifiers: UInt32(modifiers))
    }

    func testFindsShortcutsThatMacOSUses() {
        let list = [entry(kVK_ANSI_4, cmdKey | shiftKey), entry(kVK_ANSI_5, cmdKey | shiftKey, enabled: false)]
        XCTAssertTrue(SystemShortcuts.contains(combo(kVK_ANSI_4, cmdKey | shiftKey), in: list))
        XCTAssertFalse(SystemShortcuts.contains(combo(kVK_ANSI_4, controlKey | shiftKey), in: list))
        XCTAssertFalse(SystemShortcuts.contains(combo(kVK_ANSI_5, cmdKey | shiftKey), in: list), "停用的系統快速鍵不算占用")
    }

    /// 方向鍵與功能鍵一定帶著 Fn 旗標；字母鍵帶著它時，是另一組要按 🌐 的快速鍵（例如 ⌃🌐F）。
    func testTheFnFlagCountsOnlyWhereItIsARealKeyPress() {
        let fn = 0x20000
        let list = [entry(kVK_UpArrow, controlKey | fn), entry(kVK_F2, controlKey | fn), entry(kVK_ANSI_F, controlKey | fn)]
        XCTAssertTrue(SystemShortcuts.contains(combo(kVK_UpArrow, controlKey), in: list))
        XCTAssertTrue(SystemShortcuts.contains(combo(kVK_F2, controlKey), in: list))
        XCTAssertFalse(SystemShortcuts.contains(combo(kVK_ANSI_F, controlKey), in: list))
    }

    private final class FakeRegistrar: HotKeyRegistrar {
        var available = true
        private(set) var registered: [HotKeyCombo] = []
        func register(_ combo: HotKeyCombo) -> Bool {
            registered.append(combo)
            return available
        }
    }

    private func makePreferences() throws -> Preferences {
        let suite = "HotKeyTests-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        addTeardownBlock { UserDefaults.standard.removePersistentDomain(forName: suite) }
        return Preferences(defaults: defaults)
    }

    func testWarnsAtLaunchAndWhenTheShortcutChanges() throws {
        let preferences = try makePreferences(), registrar = FakeRegistrar()
        registrar.available = false
        let controller = HotKeyController(preferences: preferences, registrar: registrar)
        XCTAssertTrue(controller.isTaken)

        registrar.available = true
        let new = combo(kVK_ANSI_6, controlKey | optionKey)
        preferences.hotKey = new
        XCTAssertFalse(controller.isTaken)
        XCTAssertEqual(registrar.registered, [.default, new])
    }

    /// 占用的程式可能在 TracePixels 啟動之後才開啟或結束，所以打開偏好設定時要重新檢查。
    func testRefreshFollowsAppsThatStartOrQuitLater() throws {
        let preferences = try makePreferences(), registrar = FakeRegistrar()
        let controller = HotKeyController(preferences: preferences, registrar: registrar)
        XCTAssertFalse(controller.isTaken)
        registrar.available = false
        controller.refresh()
        XCTAssertTrue(controller.isTaken)
        registrar.available = true
        controller.refresh()
        XCTAssertFalse(controller.isTaken)
    }

    func testSettingsRefreshWhenTheWindowBecomesKey() throws {
        let preferences = try makePreferences(), registrar = FakeRegistrar()
        let controller = HotKeyController(preferences: preferences, registrar: registrar)
        let settings = SettingsWindowController(environment: .shared, hotKeyController: controller)
        registrar.available = false
        settings.window?.delegate?.windowDidBecomeKey?(Notification(name: NSWindow.didBecomeKeyNotification))
        XCTAssertTrue(controller.isTaken)
    }
}
