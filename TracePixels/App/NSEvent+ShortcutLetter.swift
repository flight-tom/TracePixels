import AppKit
import Carbon

extension NSEvent {
    /// 單鍵快速鍵用的英文字母（小寫）。
    ///
    /// 注音等輸入法下，`charactersIgnoringModifiers` 是注音符號（按 R 得到「ㄐ」），直接比對會讓快速鍵失效；
    /// 這時改用使用者的英文鍵盤配置換算同一個鍵。字元本來就是英文時以字元為準，Dvorak 等配置才不會按錯。
    var shortcutLetter: String? {
        guard let typed = charactersIgnoringModifiers?.lowercased(), !typed.isEmpty else { return nil }
        if typed.allSatisfy(\.isASCII) { return typed }
        return Self.asciiCharacter(forKeyCode: keyCode) ?? typed
    }

    private static func asciiCharacter(forKeyCode keyCode: UInt16) -> String? {
        guard let source = TISCopyCurrentASCIICapableKeyboardLayoutInputSource()?.takeRetainedValue(),
              let property = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData) else { return nil }
        let data = Unmanaged<CFData>.fromOpaque(property).takeUnretainedValue() as Data
        var deadKeys: UInt32 = 0
        var length = 0
        var characters = [UniChar](repeating: 0, count: 4)
        let status = data.withUnsafeBytes { buffer -> OSStatus in
            guard let layout = buffer.bindMemory(to: UCKeyboardLayout.self).baseAddress else { return OSStatus(paramErr) }
            return UCKeyTranslate(
                layout, keyCode, UInt16(kUCKeyActionDown), 0, UInt32(LMGetKbdType()),
                OptionBits(kUCKeyTranslateNoDeadKeysMask), &deadKeys, characters.count, &length, &characters)
        }
        guard status == noErr, length > 0 else { return nil }
        return String(utf16CodeUnits: characters, count: length).lowercased()
    }
}
