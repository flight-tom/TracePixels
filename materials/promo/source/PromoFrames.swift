import AppKit
import XCTest
import TracePixelsCore
@testable import TracePixels

/// 宣傳短片的素材產生器，不是測試：以真正的編輯器視窗與算圖引擎輸出每一步的畫面（2 倍解析度，視窗不顯示）。
/// 用法見 materials/README.md：暫時複製到 TracePixelsTests/，跑完刪除。
@MainActor
final class PromoFrames: XCTestCase {
    func testRender() async throws {
        let dir = URL(fileURLWithPath: try XCTUnwrap(ProcessInfo.processInfo.environment["PROMO_DIR"]))
        let source = try XCTUnwrap(CGImageSourceCreateWithURL(dir.appendingPathComponent("mock.png") as CFURL, nil))
        let image = try XCTUnwrap(CGImageSourceCreateImageAtIndex(source, 0, nil))
        let suite = "PromoFrames-\(UUID().uuidString)"
        let library = FileManager.default.temporaryDirectory.appendingPathComponent(suite)
        defer { UserDefaults().removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: library) }
        try FileManager.default.createDirectory(at: library, withIntermediateDirectories: true)
        NSApp.appearance = NSAppearance(named: .darkAqua)
        let environment = AppEnvironment(preferences: Preferences(defaults: UserDefaults(suiteName: suite)!), library: LibraryStore(directory: library))
        let registry = EditorWindowRegistry(environment: environment)
        // 先存進暫存資料庫，自動保存才不會顯示「尚未儲存」
        let capture = try await environment.library.create(
            image: SendableImage(image), source: .region, scale: 2, now: Date(timeIntervalSince1970: 1_798_700_000))
        let controller = EditorWindowController(capture: capture, image: image, environment: environment, registry: registry)
        let window = controller.window!
        window.setContentSize(NSSize(width: 1250, height: 640)); window.alphaValue = 0; window.orderFrontRegardless()
        func find<V: NSView>(_ t: V.Type, _ v: NSView) -> V? { v as? V ?? v.subviews.lazy.compactMap { find(t, $0) }.first }
        let canvas = find(CanvasView.self, window.contentView!)!, vm = canvas.viewModel
        func settle(_ s: Double) async { try? await Task.sleep(for: .seconds(s)) }
        await settle(0.8)
        func save(_ image: CGImage, _ name: String) throws {
            let d = CGImageDestinationCreateWithURL(dir.appendingPathComponent(name + ".png") as CFURL, "public.png" as CFString, 1, nil)!
            CGImageDestinationAddImage(d, image, nil); XCTAssertTrue(CGImageDestinationFinalize(d))
        }
        let frame = window.contentView!.superview!
        func shoot(_ name: String, _ wait: Double = 0.06) async throws {
            await settle(wait); window.displayIfNeeded()
            let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(frame.bounds.width * 2), pixelsHigh: Int(frame.bounds.height * 2),
                                       bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
            rep.size = frame.bounds.size; frame.cacheDisplay(in: frame.bounds, to: rep)
            try save(rep.cgImage!, name)
        }
        // 影像座標（像素）→ 視窗截圖座標（點，左上為原點）
        let a = canvas.convert(NSPoint(x: 0, y: 0), to: nil), b = canvas.convert(NSPoint(x: canvas.bounds.width, y: canvas.bounds.height), to: nil)
        let map: [String: Double] = ["w": frame.bounds.width, "h": frame.bounds.height, "x0": a.x, "y0": frame.bounds.height - a.y, "x1": b.x, "y1": frame.bounds.height - b.y]
        try JSONSerialization.data(withJSONObject: map, options: .sortedKeys).write(to: dir.appendingPathComponent("map.json"))

        try await shoot("w-start")
        let n = 10
        func ease(_ i: Int) -> Double { let t = Double(i) / Double(n); return t * t * (3 - 2 * t) }
        func grow(_ name: String, _ kind: (Double) -> Annotation.Kind) async throws {
            var id: Annotation.ID?
            for i in 1...n {
                let k = kind(ease(i))
                if let id { vm.mutate { $0.update(id) { $0.kind = k } } } else { id = vm.add(k); vm.selection = [] }
                try await shoot(String(format: "%@%02d", name, i))
            }
        }
        let red = RGBAColor(r: 1, g: 0.27, b: 0.27)
        vm.setTool(.rectangle); vm.applyStyle { $0.color = red; $0.lineWidth = 8 }
        try await grow("rect") { .rectangle(rect: PixelRect(x: 84, y: 1000, width: 1088 * $0, height: 92 * $0), filled: false) }
        vm.setTool(.arrow); vm.applyStyle { $0.color = red; $0.lineWidth = 12 }
        try await grow("arrow") { .arrow(start: PixelPoint(x: 1420, y: 930), end: PixelPoint(x: 1420 - 228 * $0, y: 930 + 100 * $0)) }
        vm.setTool(.text); vm.applyStyle { $0.color = red; $0.fontSize = 60 }
        let note = "Should be $65.00"
        let text = vm.add(.text(rect: PixelRect(x: 1300, y: 840, width: 640, height: 80), string: "S")); vm.selection = []
        for i in stride(from: 2, through: note.count, by: 2) {
            vm.mutate { $0.update(text) { $0.kind = .text(rect: PixelRect(x: 1300, y: 840, width: 640, height: 80), string: String(note.prefix(i))) } }
            try await shoot(String(format: "text%02d", i / 2))
        }
        vm.setTool(.step); vm.applyStyle { $0.color = red; $0.lineWidth = 12 }
        for (i, y) in [862.0, 938.0, 1046.0].enumerated() {
            _ = vm.add(.step(center: PixelPoint(x: 44, y: y), number: i + 1)); vm.selection = []
            try await shoot("step0\(i + 1)")
        }
        vm.setTool(.pixelate)
        try await grow("mail") { .pixelate(rect: PixelRect(x: 1278, y: 494, width: 440 * $0, height: 20 + 28 * $0), strength: 20) }
        try await grow("tel") { .pixelate(rect: PixelRect(x: 1278, y: 600, width: 280 * $0, height: 20 + 24 * $0), strength: 20) }
        try save(try Renderer.flatten(vm.capture, original: image), "flat")
        vm.setTool(.select)
        vm.setFinish { $0.cornerRadius = 36; $0.shadow = .init(blurRadius: 40, offsetX: 0, offsetY: 20, color: RGBAColor(r: 0, g: 0, b: 0, a: 0.5)) }
        try await shoot("finish", 1.2)
        try save(try Renderer.flatten(vm.capture, original: image), "export")
        window.orderOut(nil)
    }
}
