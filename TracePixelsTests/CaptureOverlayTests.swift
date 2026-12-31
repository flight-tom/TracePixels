import AppKit
import XCTest
@testable import TracePixels

/// 擷取覆蓋層的模式快速鍵（不顯示覆蓋層，不需要螢幕或權限）。
/// 滑鼠點選牽涉視窗伺服器，無法在這裡測，見 001 的 quickstart M1。
@MainActor
final class CaptureOverlayTests: XCTestCase {
    private func press(_ characters: String, keyCode: UInt16, on overlay: CaptureOverlayController) -> Bool {
        overlay.keyDown(NSEvent.keyEvent(
            with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: 0, context: nil,
            characters: characters, charactersIgnoringModifiers: characters, isARepeat: false, keyCode: keyCode)!)
    }

    func testModeKeysWorkWithTheEnglishKeyboard() {
        let overlay = CaptureOverlayController(mode: .region)
        XCTAssertTrue(press("w", keyCode: 13, on: overlay))
        XCTAssertEqual(overlay.state.mode, .window)
        XCTAssertTrue(press("f", keyCode: 3, on: overlay))
        XCTAssertEqual(overlay.state.mode, .fullScreen)
        XCTAssertTrue(press("r", keyCode: 15, on: overlay))
        XCTAssertEqual(overlay.state.mode, .region)
    }

    /// 注音輸入法下，W、F、R 送來的字元是「ㄊ」「ㄑ」「ㄐ」。
    func testModeKeysWorkWithTheZhuyinInputMethod() {
        let overlay = CaptureOverlayController(mode: .region)
        XCTAssertTrue(press("ㄊ", keyCode: 13, on: overlay))
        XCTAssertEqual(overlay.state.mode, .window)
        XCTAssertTrue(press("ㄑ", keyCode: 3, on: overlay))
        XCTAssertEqual(overlay.state.mode, .fullScreen)
        XCTAssertTrue(press("ㄐ", keyCode: 15, on: overlay))
        XCTAssertEqual(overlay.state.mode, .region)
    }

    /// 字元是英文字母時以字元為準，Dvorak 等配置才不會按錯。
    func testLettersFollowTheUsersOwnLayout() {
        let overlay = CaptureOverlayController(mode: .region)
        XCTAssertTrue(press("w", keyCode: 43, on: overlay))
        XCTAssertEqual(overlay.state.mode, .window)
    }

    func testOtherKeysAreNotHandled() {
        let overlay = CaptureOverlayController(mode: .region)
        XCTAssertFalse(press("q", keyCode: 12, on: overlay))
        XCTAssertEqual(overlay.state.mode, .region)
    }
}
