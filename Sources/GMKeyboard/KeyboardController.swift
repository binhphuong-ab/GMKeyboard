import AppKit
import VietEngine

/// Bắt phím toàn hệ thống bằng CGEventTap, đưa qua VietEngine và thay thế
/// ký tự bằng cách gửi backspace + chuỗi Unicode.
final class KeyboardController {
    /// Đánh dấu sự kiện do chính app gửi ra để không xử lý lại.
    private static let marker: Int64 = 0x474D_4B42 // "GMKB"

    var engine = VietEngine()
    var enabled = true { didSet { engine.reset() } }

    private var tap: CFMachPort?
    /// Các phím vật lý đang được giữ (gõ nhanh thường chồng phím).
    private var heldKeys = Set<Int64>()
    /// Mã phím dùng để chở chuỗi Unicode. Tránh phím chữ (nhất là a/e/o...): nếu người dùng
    /// đang giữ đúng phím đó, macOS coi sự kiện là "giữ phím lặp lại" và nuốt mất ký tự.
    private static let carrierKeys: [CGKeyCode] = [50, 42, 10]   // ` \ §
    private let source = CGEventSource(stateID: .privateState)

    var isRunning: Bool { tap != nil }

    /// Tạo event tap. Trả về false nếu chưa có quyền Trợ năng.
    @discardableResult
    func start() -> Bool {
        guard tap == nil else { return true }
        let mask: CGEventMask =
            (1 << CGEventType.keyDown.rawValue) |
            (1 << CGEventType.keyUp.rawValue) |
            (1 << CGEventType.leftMouseDown.rawValue) |
            (1 << CGEventType.rightMouseDown.rawValue) |
            (1 << CGEventType.otherMouseDown.rawValue)

        let callback: CGEventTapCallBack = { proxy, type, event, refcon in
            let me = Unmanaged<KeyboardController>.fromOpaque(refcon!).takeUnretainedValue()
            return me.handle(proxy: proxy, type: type, event: event)
        }
        guard let port = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: mask,
            callback: callback,
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        ) else { return false }

        let src = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, port, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), src, .commonModes)
        CGEvent.tapEnable(tap: port, enable: true)
        tap = port
        return true
    }

    // MARK: - Xử lý sự kiện

    private func handle(proxy: CGEventTapProxy, type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        let pass = Unmanaged.passUnretained(event)

        switch type {
        case .tapDisabledByTimeout, .tapDisabledByUserInput:
            if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
            return pass
        case .keyUp:
            if event.getIntegerValueField(.eventSourceUserData) != Self.marker {
                heldKeys.remove(event.getIntegerValueField(.keyboardEventKeycode))
            }
            return pass
        case .keyDown:
            break
        default:                       // click chuột: con trỏ có thể đã di chuyển
            engine.reset()
            return pass
        }

        if event.getIntegerValueField(.eventSourceUserData) == Self.marker { return pass }
        heldKeys.insert(event.getIntegerValueField(.keyboardEventKeycode))
        guard enabled else { return pass }

        // Phím tắt (⌘ ⌃ ⌥) -> kết thúc từ, để nguyên phím.
        if !event.flags.intersection([.maskCommand, .maskControl, .maskAlternate]).isEmpty {
            engine.reset()
            return pass
        }

        let keyCode = event.getIntegerValueField(.keyboardEventKeycode)

        if keyCode == 51 { // Delete (backspace)
            guard !engine.isEmpty else { return pass }
            let old = engine.output
            engine.backspace()
            let diff = TextDiff(from: old, to: engine.output)
            if diff.backspaces == 1 && diff.insert.isEmpty { return pass }
            send(diff, proxy: proxy)
            return nil
        }

        // Phím điều hướng / chức năng -> kết thúc từ.
        let navigation: Set<Int64> = [36, 48, 53, 76, 115, 116, 117, 119, 121, 123, 124, 125, 126]
        if navigation.contains(keyCode) {
            engine.reset()
            return pass
        }

        guard let ch = character(of: event) else {
            engine.reset()
            return pass
        }

        let old = engine.output
        guard engine.type(ch) else { return pass }
        let diff = TextDiff(from: old, to: engine.output)
        if diff.backspaces == 0 && diff.insert == String(ch) { return pass } // gõ thường
        send(diff, proxy: proxy)
        return nil
    }

    private func character(of event: CGEvent) -> Character? {
        var length = 0
        var buf = [UniChar](repeating: 0, count: 4)
        event.keyboardGetUnicodeString(maxStringLength: buf.count, actualStringLength: &length, unicodeString: &buf)
        guard length == 1 else { return nil }
        return String(utf16CodeUnits: buf, count: 1).first
    }

    // MARK: - Gửi phím

    private func send(_ diff: TextDiff, proxy: CGEventTapProxy) {
        for _ in 0..<diff.backspaces {
            post(keyCode: 51, text: nil, proxy: proxy)
        }
        // Mỗi sự kiện chở tối đa ~20 đơn vị UTF-16.
        var utf16 = Array(diff.insert.utf16)
        while !utf16.isEmpty {
            let chunk = Array(utf16.prefix(16))
            utf16.removeFirst(chunk.count)
            let carrier = Self.carrierKeys.first { !heldKeys.contains(Int64($0)) } ?? 50
            post(keyCode: carrier, text: chunk, proxy: proxy)
        }
    }

    private func post(keyCode: CGKeyCode, text: [UniChar]?, proxy: CGEventTapProxy) {
        for down in [true, false] {
            guard let e = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: down) else { continue }
            e.flags = []
            e.setIntegerValueField(.eventSourceUserData, value: Self.marker)
            if var t = text {
                e.keyboardSetUnicodeString(stringLength: t.count, unicodeString: &t)
            }
            e.tapPostEvent(proxy)
        }
    }
}
