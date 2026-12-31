import AppKit
import XCTest
@testable import TracePixels

/// 匯入彙總訊息的顯示（不顯示視窗）：等待使用者時主佇列要繼續運作、不可以卡住拖放動畫；檔名後的標點跟著語言。
@MainActor
final class ImportCoordinatorTests: XCTestCase {
    private var pump: Timer!

    override func setUp() async throws {
        // 測試期間 XCTest 只跑 run loop，不取出事件；這裡代替 App 的事件迴圈，每次只在最外層取出。
        pump = Timer(timeInterval: 0.01, repeats: true) { _ in
            MainActor.assumeIsolated {
                guard !Self.isNested, let event = NSApp.nextEvent(
                    matching: .applicationDefined, until: nil, inMode: .default, dequeue: true) else { return }
                NSApp.sendEvent(event)
            }
        }
        RunLoop.main.add(pump, forMode: .common)
    }

    override func tearDown() async throws { pump.invalidate() }

    private static var isNested = false

    /// `runModal()` 會在原地跑巢狀的 run loop，這裡以同樣的方式等待，確認排在主佇列的工作仍會執行。
    func testMainQueueKeepsRunningWhileAModalIsOpenFromATask() async {
        var ran = false
        await NSApp.performFromEventLoop {
            DispatchQueue.main.async { ran = true }
            let deadline = Date(timeIntervalSinceNow: 2)
            while !ran, Date() < deadline { RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.02)) }
            XCTAssertTrue(ran, "視窗開著時，主佇列停住了")
        }
        XCTAssertTrue(ran)
    }

    /// 放下檔案後，系統在巢狀的 run loop 裡跑動畫；匯入在這段期間完成時，訊息要等動畫結束才能顯示。
    func testWaitsForTheDropAnimationToFinish() async {
        var ranDuringAnimation: Bool?
        await withCheckedContinuation { done in
            RunLoop.main.perform {
                MainActor.assumeIsolated {
                    Self.isNested = true
                    Task { @MainActor in
                        await NSApp.performFromEventLoop { ranDuringAnimation = Self.isNested }
                        done.resume()
                    }
                    RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.3))
                    Self.isNested = false
                }
            }
        }
        XCTAssertEqual(ranDuringAnimation, false, "訊息在拖放動畫途中就顯示了")
    }

    func testFailureLinesUseThePunctuationOfTheLanguage() throws {
        let path = try XCTUnwrap(Bundle.main.path(forResource: "en", ofType: "lproj"))
        let english = try XCTUnwrap(Bundle(path: path))
        let format = english.localizedString(forKey: "• %@：%@", value: nil, table: nil)
        XCTAssertEqual(String(format: format, "notes.txt", "Unsupported file format"), "• notes.txt: Unsupported file format")
    }
}
