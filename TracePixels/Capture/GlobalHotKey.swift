import AppKit
import Carbon.HIToolbox
import Combine

/// 註冊全域快速鍵，並回報它能不能用。
protocol HotKeyRegistrar: AnyObject {
    func register(_ combo: HotKeyCombo) -> Bool
}

/// 以 Carbon `RegisterEventHotKey` 註冊的全域快速鍵（不需要輔助使用權限）。
final class GlobalHotKey: HotKeyRegistrar {
    private static let signature: OSType = 0x5450584C  // 'TPXL'

    private var hotKeyRef: EventHotKeyRef?
    private var handlerRef: EventHandlerRef?
    fileprivate let handler: () -> Void

    init(handler: @escaping () -> Void) {
        self.handler = handler
        var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(
            GetApplicationEventTarget(), hotKeyCallback, 1, &eventType,
            Unmanaged.passUnretained(self).toOpaque(), &handlerRef)
    }

    deinit {
        unregister()
        if let handlerRef { RemoveEventHandler(handlerRef) }
    }

    /// 註冊快速鍵；無法註冊、被其他程式獨占，或與 macOS 的快速鍵相同時回傳 false。
    /// 被占用時仍然註冊，對方結束後就會恢復作用。其他程式以一般方式註冊同一組時，兩邊都收得到，系統也不會告知。
    @discardableResult
    func register(_ combo: HotKeyCombo) -> Bool {
        unregister()
        let isTaken = Self.isHeldExclusively(combo) || SystemShortcuts.contains(combo)
        let id = EventHotKeyID(signature: Self.signature, id: 1)
        let status = RegisterEventHotKey(
            combo.keyCode, combo.modifiers, id, GetApplicationEventTarget(), 0, &hotKeyRef)
        if status != noErr { hotKeyRef = nil }
        return status == noErr && !isTaken
    }

    /// 是否有其他程式獨占這組快速鍵。一般方式的註冊不會因此失敗，只是收不到事件；
    /// 要用獨占方式試一次才知道，試完立刻放掉，以免反過來擋住別人。自己已註冊同一組時也會失敗，所以要先取消。
    private static func isHeldExclusively(_ combo: HotKeyCombo) -> Bool {
        var probe: EventHotKeyRef?
        let status = RegisterEventHotKey(
            combo.keyCode, combo.modifiers, EventHotKeyID(signature: signature, id: 2),
            GetApplicationEventTarget(), OptionBits(kEventHotKeyExclusive), &probe)
        if let probe { UnregisterEventHotKey(probe) }
        return status == eventHotKeyExistsErr
    }

    func unregister() {
        if let hotKeyRef { UnregisterEventHotKey(hotKeyRef) }
        hotKeyRef = nil
    }
}

private let hotKeyCallback: EventHandlerUPP = { _, _, userData in
    guard let userData else { return noErr }
    Unmanaged<GlobalHotKey>.fromOpaque(userData).takeUnretainedValue().handler()
    return noErr
}

/// macOS 自己的快速鍵（「系統設定 › 鍵盤 › 鍵盤快速鍵」）。
enum SystemShortcuts {
    /// Carbon 的 `kEventKeyModifierFnMask`。
    private static let fnFlag = 0x20000

    /// 一定帶著 Fn 旗標的按鍵：使用者不必按 🌐，所以比對時忽略這個旗標。
    private static let keysWithFnFlag: Set<Int> = [
        kVK_LeftArrow, kVK_RightArrow, kVK_UpArrow, kVK_DownArrow,
        kVK_Home, kVK_End, kVK_PageUp, kVK_PageDown, kVK_ForwardDelete, kVK_Help,
        kVK_F1, kVK_F2, kVK_F3, kVK_F4, kVK_F5, kVK_F6, kVK_F7, kVK_F8, kVK_F9, kVK_F10,
        kVK_F11, kVK_F12, kVK_F13, kVK_F14, kVK_F15, kVK_F16, kVK_F17, kVK_F18, kVK_F19, kVK_F20,
    ]

    static func contains(_ combo: HotKeyCombo) -> Bool {
        var list: Unmanaged<CFArray>?
        guard CopySymbolicHotKeys(&list) == noErr,
              let shortcuts = list?.takeRetainedValue() as? [[String: Any]]
        else { return false }
        return contains(combo, in: shortcuts)
    }

    static func contains(_ combo: HotKeyCombo, in shortcuts: [[String: Any]]) -> Bool {
        shortcuts.contains { shortcut in
            guard shortcut[kHISymbolicHotKeyEnabled as String] as? Bool == true,
                  let keyCode = shortcut[kHISymbolicHotKeyCode as String] as? Int, keyCode == Int(combo.keyCode),
                  var modifiers = shortcut[kHISymbolicHotKeyModifiers as String] as? Int
            else { return false }
            if keysWithFnFlag.contains(keyCode) { modifiers &= ~fnFlag }
            return modifiers == Int(combo.modifiers)
        }
    }
}

/// 依偏好設定註冊全域快速鍵，並回報是否被占用，供偏好設定顯示警告。
final class HotKeyController: ObservableObject {
    @Published private(set) var isTaken = false

    private let preferences: Preferences
    private let registrar: HotKeyRegistrar
    private var subscription: AnyCancellable?

    init(preferences: Preferences, registrar: HotKeyRegistrar) {
        self.preferences = preferences
        self.registrar = registrar
        isTaken = !registrar.register(preferences.hotKey)
        subscription = preferences.$hotKey.dropFirst().sink { [weak self] combo in
            guard let self else { return }
            self.isTaken = !self.registrar.register(combo)
        }
    }

    convenience init(preferences: Preferences, onTrigger: @escaping () -> Void) {
        self.init(preferences: preferences, registrar: GlobalHotKey(handler: onTrigger))
    }

    /// 重新檢查：占用的程式可能在 TracePixels 啟動之後才開啟或結束。
    func refresh() {
        isTaken = !registrar.register(preferences.hotKey)
    }
}

extension HotKeyCombo {
    /// 以 ⌃⌥⇧⌘ 與按鍵名稱組成的顯示文字，例如「⌃⇧4」。
    var displayString: String {
        var text = ""
        if modifiers & UInt32(controlKey) != 0 { text += "⌃" }
        if modifiers & UInt32(optionKey) != 0 { text += "⌥" }
        if modifiers & UInt32(shiftKey) != 0 { text += "⇧" }
        if modifiers & UInt32(cmdKey) != 0 { text += "⌘" }
        return text + Self.keyName(for: keyCode)
    }

    private static func keyName(for keyCode: UInt32) -> String {
        let special: [Int: String] = [
            kVK_Return: "↩", kVK_Tab: "⇥", kVK_Space: "Space", kVK_Delete: "⌫", kVK_Escape: "⎋",
            kVK_LeftArrow: "←", kVK_RightArrow: "→", kVK_UpArrow: "↑", kVK_DownArrow: "↓",
            kVK_F1: "F1", kVK_F2: "F2", kVK_F3: "F3", kVK_F4: "F4", kVK_F5: "F5", kVK_F6: "F6",
            kVK_F7: "F7", kVK_F8: "F8", kVK_F9: "F9", kVK_F10: "F10", kVK_F11: "F11", kVK_F12: "F12",
        ]
        if let name = special[Int(keyCode)] { return name }
        let letters: [Int: String] = [
            kVK_ANSI_A: "A", kVK_ANSI_B: "B", kVK_ANSI_C: "C", kVK_ANSI_D: "D", kVK_ANSI_E: "E",
            kVK_ANSI_F: "F", kVK_ANSI_G: "G", kVK_ANSI_H: "H", kVK_ANSI_I: "I", kVK_ANSI_J: "J",
            kVK_ANSI_K: "K", kVK_ANSI_L: "L", kVK_ANSI_M: "M", kVK_ANSI_N: "N", kVK_ANSI_O: "O",
            kVK_ANSI_P: "P", kVK_ANSI_Q: "Q", kVK_ANSI_R: "R", kVK_ANSI_S: "S", kVK_ANSI_T: "T",
            kVK_ANSI_U: "U", kVK_ANSI_V: "V", kVK_ANSI_W: "W", kVK_ANSI_X: "X", kVK_ANSI_Y: "Y",
            kVK_ANSI_Z: "Z", kVK_ANSI_0: "0", kVK_ANSI_1: "1", kVK_ANSI_2: "2", kVK_ANSI_3: "3",
            kVK_ANSI_4: "4", kVK_ANSI_5: "5", kVK_ANSI_6: "6", kVK_ANSI_7: "7", kVK_ANSI_8: "8",
            kVK_ANSI_9: "9", kVK_ANSI_Minus: "-", kVK_ANSI_Equal: "=", kVK_ANSI_Comma: ",",
            kVK_ANSI_Period: ".", kVK_ANSI_Slash: "/", kVK_ANSI_Semicolon: ";", kVK_ANSI_Quote: "'",
            kVK_ANSI_LeftBracket: "[", kVK_ANSI_RightBracket: "]", kVK_ANSI_Backslash: "\\",
            kVK_ANSI_Grave: "`",
        ]
        return letters[Int(keyCode)] ?? "?"
    }

    /// 從按鍵事件建立；沒有 ⌃⌥⌘ 其中之一時回傳 nil（避免全域攔截一般輸入）。
    init?(event: NSEvent) {
        var mods: UInt32 = 0
        let flags = event.modifierFlags
        if flags.contains(.control) { mods |= UInt32(controlKey) }
        if flags.contains(.option) { mods |= UInt32(optionKey) }
        if flags.contains(.shift) { mods |= UInt32(shiftKey) }
        if flags.contains(.command) { mods |= UInt32(cmdKey) }
        guard mods & UInt32(controlKey | optionKey | cmdKey) != 0 else { return nil }
        self.init(keyCode: UInt32(event.keyCode), modifiers: mods)
    }
}
