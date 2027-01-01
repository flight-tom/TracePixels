import CoreGraphics
import XCTest
@testable import TracePixelsCore

/// 含陰影的視窗擷取：畫布刻意比視窗大，再依看得見的像素裁切（FR-003）。
final class WindowShadowTests: XCTestCase {
    /// 左上角是 `visible` 大小的半透明區塊，其餘全透明。
    private func canvas(_ width: Int, _ height: Int, visible: (width: Int, height: Int), alpha: UInt8 = 1) -> CGImage {
        TestImages.make(width: width, height: height) { x, y in
            x < visible.width && y < visible.height ? (0, 0, 0, alpha) : (0, 0, 0, 0)
        }
    }

    func testCropsToTheLastVisiblePixelEvenWhenTheShadowIsNearlyTransparent() throws {
        let image = try XCTUnwrap(WindowShadow.cropped(canvas(40, 30, visible: (25, 18)), minimum: PixelSize(width: 10, height: 10)))
        XCTAssertEqual([image.width, image.height], [25, 18])
    }

    /// 沒有陰影或局部透明的視窗：不可以裁到比視窗本身還小。
    func testNeverCropsBelowTheWindowItself() throws {
        let image = try XCTUnwrap(WindowShadow.cropped(canvas(40, 30, visible: (5, 20)), minimum: PixelSize(width: 12, height: 9)))
        XCTAssertEqual([image.width, image.height], [12, 20])
        let empty = try XCTUnwrap(WindowShadow.cropped(canvas(40, 30, visible: (0, 0)), minimum: PixelSize(width: 12, height: 9)))
        XCTAssertEqual([empty.width, empty.height], [12, 9])
    }

    /// 看得見的像素碰到右緣或下緣，表示畫布不夠大、內容可能已經被縮小。
    func testReportsACanvasThatIsTooSmall() {
        let minimum = PixelSize(width: 10, height: 10)
        XCTAssertNil(WindowShadow.cropped(canvas(40, 30, visible: (40, 18)), minimum: minimum))
        XCTAssertNil(WindowShadow.cropped(canvas(40, 30, visible: (25, 30)), minimum: minimum))
    }

    func testKeepsThePixelsAndTheColorSpace() throws {
        let source = TestImages.make(width: 40, height: 30) { x, y in
            x < 20 && y < 15 ? (UInt8(x * 10), UInt8(y * 10), (x + y) % 2 == 0 ? 0 : 255, 255) : (0, 0, 0, 0)
        }
        let p3 = try XCTUnwrap(source.copy(colorSpace: CGColorSpace(name: CGColorSpace.displayP3)!))
        let cropped = try XCTUnwrap(WindowShadow.cropped(p3, minimum: PixelSize(width: 1, height: 1)))
        XCTAssertEqual(cropped.colorSpace?.name, CGColorSpace.displayP3)
        let expected = try XCTUnwrap(p3.cropping(to: CGRect(x: 0, y: 0, width: 20, height: 15)))
        XCTAssertEqual(TestImages.pixels(cropped), TestImages.pixels(expected))
    }
}
