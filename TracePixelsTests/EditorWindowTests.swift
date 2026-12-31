import AppKit
import XCTest
import TracePixelsCore
@testable import TracePixels

/// 編輯器視窗的鍵盤路徑（視窗不顯示，不需要螢幕）：選單的復原／重做要送到文件、
/// 文字編輯不可在視窗留下懸空的復原紀錄、Esc 之後焦點要回到畫布。
@MainActor
final class EditorWindowTests: XCTestCase {
    private let undo = Selector(("undo:"))
    private let redo = Selector(("redo:"))
    private var suite: String!
    private var directory: URL!
    private var controller: EditorWindowController!
    private var registry: EditorWindowRegistry!

    private var window: NSWindow { controller.window! }
    private var canvas: CanvasView { find(CanvasView.self, in: window.contentView!)! }
    private var vm: EditorViewModel { canvas.viewModel }
    private var textView: NSTextView? { canvas.subviews.compactMap { $0 as? NSTextView }.first }

    override func setUp() async throws {
        suite = "TracePixelsTests-\(UUID().uuidString)"
        directory = FileManager.default.temporaryDirectory.appendingPathComponent(suite, isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let environment = AppEnvironment(
            preferences: Preferences(defaults: UserDefaults(suiteName: suite)!), library: LibraryStore(directory: directory))
        registry = EditorWindowRegistry(environment: environment)
        let ctx = CGContext(
            data: nil, width: 800, height: 600, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        let capture = Capture(
            createdAt: Date(timeIntervalSince1970: 0), source: .region,
            pixelSize: PixelSize(width: 800, height: 600), scale: 2)
        controller = EditorWindowController(
            capture: capture, image: ctx.makeImage()!, environment: environment, registry: registry)
        window.makeFirstResponder(canvas)
    }

    override func tearDown() async throws {
        controller = nil
        registry = nil
        UserDefaults().removePersistentDomain(forName: suite)
        try? FileManager.default.removeItem(at: directory)
    }

    // MARK: 輔助

    private func find<V: NSView>(_ type: V.Type, in view: NSView) -> V? {
        if let match = view as? V { return match }
        for child in view.subviews { if let match = find(type, in: child) { return match } }
        return nil
    }

    /// 與選單相同：從第一回應者開始，交給回應鏈上第一個有這個動作的物件。
    private func send(_ action: Selector) {
        window.firstResponder?.tryToPerform(action, with: nil)
    }

    /// 選單項目是否可用：由收到動作的那個物件決定。
    private func isEnabled(_ action: Selector) -> Bool {
        var responder: NSResponder? = window.firstResponder
        while let current = responder, !current.responds(to: action) { responder = current.nextResponder }
        let item = NSMenuItem(title: "", action: action, keyEquivalent: "")
        return (responder as? NSMenuItemValidation)?.validateMenuItem(item) ?? false
    }

    private func addRectangle() {
        vm.add(.rectangle(rect: PixelRect(x: 10, y: 10, width: 50, height: 30), filled: false))
    }

    /// 與 ToolController 建立文字相同的流程，等畫布疊上輸入框後輸入文字。
    private func beginText(typing string: String) throws {
        vm.beginGesture()
        let id = vm.add(.text(rect: PixelRect(x: 20, y: 20, width: 300, height: 60), string: ""))
        vm.startTextEditing(id, isNew: true)
        settle { self.textView != nil }
        let editor = try XCTUnwrap(textView, "畫布上沒有出現輸入框")
        XCTAssertTrue(window.firstResponder === editor)
        editor.insertText(string, replacementRange: editor.selectedRange())
    }

    /// NSTextView 把 Esc 對應到 `complete:`。
    private func pressEscape() {
        textView?.doCommand(by: #selector(NSTextView.complete(_:)))
        settle { self.vm.editingTextID == nil }
    }

    /// `keyCode` 45 是英文鍵盤的 N；注音輸入法下同一個鍵送來的字元是「ㄙ」。
    private func pressKey(_ key: String) {
        let event = NSEvent.keyEvent(
            with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: window.windowNumber,
            context: nil, characters: key, charactersIgnoringModifiers: key, isARepeat: false, keyCode: 45)!
        window.firstResponder?.keyDown(with: event)
    }

    /// 畫布在之後的 run loop 才反映檢視模型的變更；等到條件成立，最多 2 秒，再多跑一輪讓畫布收尾。
    private func settle(until done: () -> Bool) {
        let deadline = Date(timeIntervalSinceNow: 2)
        while !done(), Date() < deadline { RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.02)) }
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.02))
    }

    // MARK: 復原與重做

    func testUndoAndRedoFromTheMenuReachTheDocument() {
        addRectangle()
        send(undo)
        XCTAssertEqual(vm.capture.annotations.count, 0)
        send(redo)
        XCTAssertEqual(vm.capture.annotations.count, 1)
    }

    func testUndoMenuItemsFollowTheDocumentHistory() {
        XCTAssertFalse(isEnabled(undo))
        XCTAssertFalse(isEnabled(redo))
        addRectangle()
        XCTAssertTrue(isEnabled(undo))
        send(undo)
        XCTAssertFalse(isEnabled(undo))
        XCTAssertTrue(isEnabled(redo))
    }

    func testUndoWorksWhenTheWindowItselfHasFocus() {
        addRectangle()
        window.makeFirstResponder(nil)
        send(undo)
        XCTAssertEqual(vm.capture.annotations.count, 0)
    }

    // MARK: 文字編輯中的復原

    func testUndoWhileTypingOnlyAffectsTheText() throws {
        addRectangle()
        try beginText(typing: "abc")
        XCTAssertTrue(isEnabled(undo))
        send(undo)
        XCTAssertEqual(textView?.string, "")
        XCTAssertEqual(vm.capture.annotations.count, 2, "文字編輯中的復原不可以動到文件")
        send(redo)
        XCTAssertEqual(textView?.string, "abc")
    }

    /// 「全選」「剪下」「貼上」靠主選單的快速鍵送到輸入框；選單沒有這些項目時，按鍵完全沒有作用。
    /// 只測全選：剪下與貼上會動到使用者的剪貼簿。
    func testSelectAllFromTheMenuReachesTheTextBeingEdited() throws {
        try beginText(typing: "abc")
        textView?.setSelectedRange(NSRange(location: 3, length: 0))
        send(#selector(NSResponder.selectAll(_:)))
        XCTAssertEqual(textView?.selectedRange(), NSRange(location: 0, length: 3))
    }

    /// v0.2.0 在這裡會當機：輸入框已移除，它的復原紀錄卻還留在視窗的 undoManager。
    func testUndoAfterTypingRemovesTheTextAnnotation() throws {
        try beginText(typing: "abc")
        pressEscape()
        XCTAssertEqual(vm.capture.annotations.count, 1)
        XCTAssertFalse(window.undoManager?.canUndo ?? false, "視窗留下了輸入框的復原紀錄")
        send(undo)
        XCTAssertEqual(vm.capture.annotations.count, 0)
        send(redo)
        XCTAssertEqual(vm.capture.annotations.count, 1)
    }

    // MARK: 焦點

    func testEscapeReturnsFocusToTheCanvasSoToolKeysWork() throws {
        try beginText(typing: "abc")
        pressEscape()
        XCTAssertNil(textView)
        XCTAssertTrue(window.firstResponder === canvas)
        pressKey("n")
        XCTAssertEqual(vm.tool, .step)
    }

    /// 注音輸入法下，按鍵送來的字元是注音符號，單鍵工具快速鍵一樣要有作用。
    func testToolKeysWorkWithTheZhuyinInputMethod() {
        pressKey("ㄙ")
        XCTAssertEqual(vm.tool, .step)
    }

    // MARK: VoiceOver

    /// 輔助使用系統不持有項目；畫布沒有留住它們的話，VoiceOver 讀到的就是空的。
    func testAccessibilityElementsStayAliveAndFollowTheAnnotations() throws {
        addRectangle()
        weak var element: NSAccessibilityElement?
        autoreleasepool { element = canvas.accessibilityChildren()?.first as? NSAccessibilityElement }
        XCTAssertNotNil(element, "標註的輔助使用項目已經被釋放")
        XCTAssertEqual(element?.accessibilityRole(), .button)
        XCTAssertTrue(element?.accessibilityLabel()?.hasPrefix("矩形") ?? false)

        XCTAssertTrue(element?.accessibilityPerformPress() ?? false)
        XCTAssertEqual(vm.selection, Set(vm.capture.annotations.map(\.id)))
        settle { element?.isAccessibilitySelected() ?? false }
        XCTAssertTrue(element?.isAccessibilitySelected() ?? false)

        addRectangle()
        let two = try XCTUnwrap(canvas.accessibilityChildren() as? [NSAccessibilityElement])
        XCTAssertEqual(two.count, 2)
        XCTAssertTrue(two.contains { $0 === element }, "同一個標註要沿用同一個項目")
        send(undo)
        XCTAssertEqual(canvas.accessibilityChildren()?.count, 1)
    }

    /// 點別處結束編輯時，焦點屬於使用者點的地方，不可以被搶回畫布。
    func testLosingFocusCommitsWithoutStealingItBack() throws {
        try beginText(typing: "abc")
        let other = NSTextView(frame: NSRect(x: 0, y: 0, width: 50, height: 20))
        window.contentView?.addSubview(other)
        window.makeFirstResponder(other)
        settle { self.vm.editingTextID == nil }
        XCTAssertNil(vm.editingTextID)
        XCTAssertEqual(vm.capture.annotations.count, 1)
        XCTAssertTrue(window.firstResponder === other)
    }
}
