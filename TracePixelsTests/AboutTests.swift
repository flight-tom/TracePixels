import AppKit
import Carbon.HIToolbox
import CryptoKit
import XCTest
@testable import TracePixels

/// 「關於 TracePixels」（功能 004）：內容、連結、隨附的授權全文，以及視窗的鍵盤操作與大小。
@MainActor
final class AboutTests: XCTestCase {
    func testMenuListsAboutFirst() throws {
        final class Target: NSObject, AppMenuActions {
            func openAbout(_ sender: Any?) {}
            func openSettings(_ sender: Any?) {}
            func openLibrary(_ sender: Any?) {}
            func captureRegion(_ sender: Any?) {}
            func captureWindow(_ sender: Any?) {}
            func captureFullScreen(_ sender: Any?) {}
            func openImage(_ sender: Any?) {}
            func importImages(_ sender: Any?) {}
        }
        let target = Target()
        let item = try XCTUnwrap(MainMenuBuilder.build(appTarget: target).items.first?.submenu?.items.first)
        XCTAssertEqual(item.title, "關於 TracePixels")
        XCTAssertEqual(item.action, #selector(AppMenuActions.openAbout(_:)))
        XCTAssertTrue(item.target === target)
    }

    /// 版本與著作權來自 App 套件，不另外寫一份（FR-058）。
    func testVersionAndCopyrightComeFromTheBundle() throws {
        let info = try XCTUnwrap(Bundle.main.infoDictionary)
        let version = try XCTUnwrap(info["CFBundleShortVersionString"] as? String)
        let build = try XCTUnwrap(info["CFBundleVersion"] as? String)
        XCTAssertEqual(AboutContent.version, "Version \(version) (\(build))")
        XCTAssertEqual(AboutContent.copyright, info["NSHumanReadableCopyright"] as? String)
        XCTAssertTrue(AboutContent.copyright.hasPrefix("Copyright © 2026 "), AboutContent.copyright)
    }

    func testStatesTheLicenseAndTheLackOfWarranty() {
        XCTAssertTrue(AboutContent.license.contains("GNU General Public License, version 3 (GPL-3.0)"))
        XCTAssertTrue(AboutContent.warranty.contains("no warranty"))
    }

    /// 隨附的授權全文與 GNU 官方發布的 GPL-3.0 完全相同（FR-059）。
    /// 不從 repo 讀 `LICENSE` 來比對：repo 在外接磁碟時，macOS 會停下來詢問 App 能不能存取。
    func testBundlesTheFullLicense() {
        let digest = SHA256.hash(data: Data(AboutContent.licenseText.utf8)).map { String(format: "%02x", $0) }.joined()
        XCTAssertEqual(digest, "3972dc9744f6499f0f9b2dbf76696f2ae7ad8af9b23dde66d6af86c9dfb36986")
    }

    /// 提到的公司與產品都有連結，有英文版的連到英文版（FR-060）。
    func testEveryCompanyAndProductNameLinksToItsEnglishPage() {
        let company = AboutContent.doway.runs.compactMap { run in
            run.link.map { (String(AboutContent.doway[run.range].characters), $0.absoluteString) }
        }
        let links = Dictionary(uniqueKeysWithValues: company + AboutContent.products.map { ($0.name, $0.url.absoluteString) })
        XCTAssertEqual(links, [
            "DOWAY Technology Co., Ltd.": "https://www.doway.com.tw",
            "StockWar": "https://www.stockwar.com.tw",
            "PageSnap": "https://www.pagesnap.biz/en/",
            "PageHello": "https://www.pagehello.biz/en",
            "EzAccounting": "https://github.com/doway/EzAccounting",
        ])
        XCTAssertEqual(AboutContent.website.absoluteString, "https://www.doway.com.tw")
        XCTAssertEqual(AboutContent.sourceCode.absoluteString, "https://github.com/flight-tom/TracePixels")
        XCTAssertEqual(AboutContent.tutorial.absoluteString, "https://youtu.be/gh-9ra7YQvY")
    }

    /// 標誌隨 App 提供，不從網路載入；授權說明要把它排除在 GPL 之外（FR-060）。
    func testBundlesTheLogoAndExcludesItFromTheLicense() throws {
        let logo = try XCTUnwrap(NSImage(named: "DOWAYLogo"))
        XCTAssertEqual(logo.size.width / logo.size.height, 1832.0 / 446.0, accuracy: 0.01)
        XCTAssertTrue(AboutContent.license.contains("DOWAY name and logo are not covered"))
    }

    /// 視窗內容一律英文，即使介面是中文（FR-057；測試以 zh-Hant 執行）。
    func testContentIsEnglishOnly() {
        let texts = [
            AboutWindowController().window?.title ?? "", AboutContent.tagline, AboutContent.version, AboutContent.copyright,
            AboutContent.license, AboutContent.warranty, String(AboutContent.doway.characters),
        ] + AboutContent.products.map(\.summary)
        for text in texts {
            XCTAssertFalse(text.isEmpty)
            XCTAssertNil(text.range(of: "\\p{Han}", options: .regularExpression), text)
        }
    }

    func testEscapeAndReturnCloseTheWindow() throws {
        for (key, characters) in [(kVK_Escape, "\u{1b}"), (kVK_Return, "\r")] {
            let window = try XCTUnwrap(AboutWindowController().window)
            window.alphaValue = 0
            window.orderFrontRegardless()
            RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.2))
            XCTAssertTrue(window.isVisible)

            let event = try XCTUnwrap(NSEvent.keyEvent(
                with: .keyDown, location: .zero, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                windowNumber: window.windowNumber, context: nil, characters: characters,
                charactersIgnoringModifiers: characters, isARepeat: false, keyCode: UInt16(key)))
            if !window.performKeyEquivalent(with: event) { window.sendEvent(event) }
            RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.2))
            XCTAssertFalse(window.isVisible, "按鍵 \(key) 沒有關閉視窗")
            window.orderOut(nil)
        }
    }

    /// 內容完整顯示，而且最小的 MacBook 螢幕放得下（SC-019）。
    func testWindowFitsItsContentAndASmallScreen() throws {
        let window = try XCTUnwrap(AboutWindowController().window)
        let content = try XCTUnwrap(window.contentView)
        window.layoutIfNeeded()
        XCTAssertGreaterThan(content.frame.height, 350, "內容沒有展開")
        XCTAssertGreaterThanOrEqual(content.frame.height + 1, content.fittingSize.height, "內容被截斷")
        XCTAssertLessThanOrEqual(window.frame.height, 680)
        XCTAssertFalse(window.styleMask.contains(.resizable))
    }
}
