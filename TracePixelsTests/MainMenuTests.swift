import AppKit
import XCTest
@testable import TracePixels

/// FR-028：所有工具與動作都有選單項目；快速鍵不可重複。
@MainActor
final class MainMenuTests: XCTestCase {
    private final class Target: NSObject, AppMenuActions {
        func openAbout(_ sender: Any?) {}
        func openSettings(_ sender: Any?) {}
        func openLibrary(_ sender: Any?) {}
        func captureRegion(_ sender: Any?) {}
        func captureWindow(_ sender: Any?) {}
        func captureFullScreen(_ sender: Any?) {}
        func openImage(_ sender: Any?) {}
        func importImages(_ sender: Any?) {}
    }

    private func allItems(_ menu: NSMenu) -> [NSMenuItem] {
        menu.items.flatMap { item in [item] + (item.submenu.map(allItems) ?? []) }
    }

    private var items: [NSMenuItem] { allItems(MainMenuBuilder.build(appTarget: Target())) }
    private var titles: Set<String> { Set(items.map(\.title)) }

    func testEveryActionInThePlanHasAMenuItem() {
        let required = [
            "擷取區域", "擷取視窗", "擷取全螢幕", "開啟圖片…", "開啟資料庫…", "匯入…", "偏好設定…", "關於 TracePixels",
            "另存新檔…", "分享…", "復原", "重做", "剪下", "複製影像", "貼上", "全選", "刪除所選標註", "清除裁切",
            "移到最上層", "上移一層", "下移一層", "移到最下層",
            "放大", "縮小", "符合視窗", "調整輸出大小…",
        ]
        for title in required {
            XCTAssertTrue(titles.contains(title), "主選單缺少「\(title)」")
        }
    }

    func testEveryToolHasAMenuItemShowingItsKey() {
        for tool in EditorTool.allCases {
            XCTAssertTrue(
                items.contains { $0.title == "\(tool.title)  (\(tool.key.uppercased()))" && $0.representedObject as? String == tool.rawValue },
                "工具選單缺少 \(tool.title)")
        }
    }

    /// FR-031、FR-043：開啟圖片與匯入的位置與快速鍵。
    func testOpenImageAndImportItemsLiveInTheFileMenuWithTheirShortcuts() throws {
        let main = MainMenuBuilder.build(appTarget: Target())
        let file = try XCTUnwrap(main.items.first { $0.submenu?.title == "檔案" }?.submenu)
        let titles = file.items.map(\.title)

        let open = try XCTUnwrap(file.items.first { $0.title == "開啟圖片…" })
        XCTAssertEqual(open.keyEquivalent, "o")
        XCTAssertEqual(open.keyEquivalentModifierMask, .command)

        let importItem = try XCTUnwrap(file.items.first { $0.title == "匯入…" })
        XCTAssertEqual(importItem.keyEquivalent, "i")
        XCTAssertEqual(importItem.keyEquivalentModifierMask, [.command, .shift], "⌘⌥I 已用於「調整輸出大小」")

        // 位置：開啟圖片在擷取全螢幕之後、開啟資料庫之前；匯入在開啟資料庫之後。
        let capture = try XCTUnwrap(titles.firstIndex(of: "擷取全螢幕"))
        let openIndex = try XCTUnwrap(titles.firstIndex(of: "開啟圖片…"))
        let library = try XCTUnwrap(titles.firstIndex(of: "開啟資料庫…"))
        let importIndex = try XCTUnwrap(titles.firstIndex(of: "匯入…"))
        XCTAssertLessThan(capture, openIndex)
        XCTAssertLessThan(openIndex, library)
        XCTAssertLessThan(library, importIndex)
    }

    /// 少了這些項目，輸入文字與檔案選擇視窗裡的 ⌘X、⌘V、⌘A 都沒有作用。
    /// 不指定 target，讓動作沿回應鏈送到正在輸入的文字框。
    func testStandardEditingItemsGoToTheFirstResponder() throws {
        let expected: [(String, Selector, String)] = [
            ("剪下", #selector(NSText.cut(_:)), "x"), ("複製影像", #selector(NSText.copy(_:)), "c"),
            ("貼上", #selector(NSText.paste(_:)), "v"), ("全選", #selector(NSResponder.selectAll(_:)), "a"),
        ]
        for (title, action, key) in expected {
            let item = try XCTUnwrap(items.first { $0.title == title }, "主選單缺少「\(title)」")
            XCTAssertEqual(item.action, action, title)
            XCTAssertEqual(item.keyEquivalent, key, title)
            XCTAssertEqual(item.keyEquivalentModifierMask, .command, title)
            XCTAssertNil(item.target, title)
        }
    }

    func testKeyEquivalentsAreUnique() {
        var seen: [String: String] = [:]
        for item in items where !item.keyEquivalent.isEmpty {
            let id = "\(item.keyEquivalentModifierMask.rawValue)-\(item.keyEquivalent)"
            if let other = seen[id] { XCTFail("快速鍵重複：「\(other)」與「\(item.title)」") }
            seen[id] = item.title
        }
    }

    func testEveryItemWithATitleHasAnActionOrIsASubmenu() {
        for item in items where !item.isSeparatorItem && item.submenu == nil {
            XCTAssertNotNil(item.action, "「\(item.title)」沒有動作")
        }
    }

    func testCaptureItemsDoNotCollideWithEditorShortcuts() {
        let capture = items.filter { ["擷取區域", "擷取視窗", "擷取全螢幕"].contains($0.title) }
        XCTAssertEqual(capture.count, 3)
        for item in capture {
            XCTAssertTrue(item.keyEquivalentModifierMask.isSuperset(of: [.control, .option, .command]), "\(item.title) 使用三個修飾鍵，避免與系統及編輯器衝突")
        }
    }
}
