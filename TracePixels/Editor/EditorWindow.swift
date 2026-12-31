import AppKit

/// 編輯器視窗。`NSWindow` 自己就實作了 `undo:`／`redo:`（作用在視窗的 `undoManager`），而且在回應鏈中
/// 排在視窗控制器前面，所以選單的「復原」「重做」送不到 `EditorWindowController`。這裡覆寫它們：
/// 正在輸入文字時交給輸入框自己的復原紀錄，其他時候交給文件。
final class EditorWindow: NSWindow {
    private var textUndoManager: UndoManager? { (firstResponder as? NSTextView)?.undoManager }
    private var editor: EditorWindowController? { windowController as? EditorWindowController }

    @objc func undo(_ sender: Any?) {
        if let text = textUndoManager { text.undo() } else { editor?.undo(sender) }
    }

    @objc func redo(_ sender: Any?) {
        if let text = textUndoManager { text.redo() } else { editor?.redo(sender) }
    }

    override func validateMenuItem(_ item: NSMenuItem) -> Bool {
        switch item.action {
        case #selector(undo(_:)): return textUndoManager?.canUndo ?? editor?.validateMenuItem(item) ?? false
        case #selector(redo(_:)): return textUndoManager?.canRedo ?? editor?.validateMenuItem(item) ?? false
        default: return super.validateMenuItem(item)
        }
    }
}
