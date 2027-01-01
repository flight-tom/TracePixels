import CoreGraphics
import Foundation

/// 含陰影的視窗擷取。系統不提供陰影的大小，而畫布放不下時會把視窗連同陰影一起縮小，
/// 所以擷取時先給比視窗大的畫布（內容靠左上角），再由這裡裁掉多出來的透明部分（FR-003）。
public enum WindowShadow {
    /// 從左上角裁到最後一個看得見的像素，但不小於 `minimum`（視窗本身的像素尺寸）。
    /// 看得見的像素碰到右緣或下緣時回傳 nil：畫布不夠大，內容可能已經被縮小，要用更大的畫布重新擷取。
    public static func cropped(_ image: CGImage, minimum: PixelSize) -> CGImage? {
        guard let visible = visibleExtent(of: image),
              visible.width < image.width, visible.height < image.height
        else { return nil }
        // 直接裁切原圖，保留像素與色彩空間。
        return image.cropping(to: CGRect(
            x: 0, y: 0,
            width: min(image.width, max(visible.width, minimum.width)),
            height: min(image.height, max(visible.height, minimum.height))))
    }

    /// 從左上角算起、能涵蓋所有 alpha 大於 0 的像素的尺寸。全透明時為 0×0。
    private static func visibleExtent(of image: CGImage) -> PixelSize? {
        let width = image.width, height = image.height
        // 用 calloc 取得歸零的緩衝區，理由同 `Renderer`。
        guard let base = calloc(width * height, 1) else { return nil }
        defer { free(base) }
        guard let context = CGContext(
            data: base, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width,
            space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.alphaOnly.rawValue)
        else { return nil }
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))

        let alpha = base.assumingMemoryBound(to: UInt8.self)
        var extent = PixelSize(width: 0, height: 0)
        for y in 0..<height {
            let row = alpha + y * width
            var x = width - 1
            while x >= 0, row[x] == 0 { x -= 1 }
            guard x >= 0 else { continue }
            extent.width = max(extent.width, x + 1)
            extent.height = y + 1
        }
        return extent
    }
}
