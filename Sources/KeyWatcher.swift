import AppKit
import Carbon.HIToolbox

/// Listens to typing and calls `onHit` when something on the list gets typed, or on yelling.
final class KeyWatcher {
    private let onHit: () -> Void
    private var buffer = TypingBuffer()
    private var listDate: Date?
    private var tap: CFMachPort?

    init(onHit: @escaping () -> Void) { self.onHit = onHit }

    var isWatching: Bool {
        guard let tap else { return false }
        return CGPreflightListenEventAccess() && CGEvent.tapIsEnabled(tap: tap)
    }

    func start() {
        guard tap == nil, CGPreflightListenEventAccess() else { return }
        let types: [CGEventType] = [.keyDown, .leftMouseDown, .rightMouseDown]
        tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap, place: .tailAppendEventTap, options: .listenOnly,
            eventsOfInterest: types.reduce(0) { $0 | (1 << $1.rawValue) },
            callback: { _, type, event, watcher in
                Unmanaged<KeyWatcher>.fromOpaque(watcher!).takeUnretainedValue().handle(type, event)
                return Unmanaged.passUnretained(event)
            },
            userInfo: Unmanaged.passUnretained(self).toOpaque())
        guard let tap else { return }
        CFRunLoopAddSource(CFRunLoopGetMain(), CFMachPortCreateRunLoopSource(nil, tap, 0), .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
    }

    private func handle(_ type: CGEventType, _ event: CGEvent) {
        switch type {
        case .keyDown:
            // On while a password field has focus.
            if IsSecureEventInputEnabled() { buffer.forget() } else { handleKey(event) }
        case .leftMouseDown, .rightMouseDown:
            finish()
        case .tapDisabledByTimeout, .tapDisabledByUserInput:
            if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
        default:
            break
        }
    }

    private func handleKey(_ event: CGEvent) {
        let key = Int(event.getIntegerValueField(.keyboardEventKeycode))
        let flags = event.flags

        switch key {
        case kVK_Return, kVK_ANSI_KeypadEnter, kVK_Tab, kVK_ForwardDelete, kVK_Home, kVK_End,
             kVK_PageUp, kVK_PageDown, kVK_LeftArrow, kVK_RightArrow, kVK_UpArrow, kVK_DownArrow:
            finish()
        case kVK_Escape:
            buffer.forget()
        case kVK_Delete where flags.contains(.maskCommand) || flags.contains(.maskControl):
            buffer.forget()
        case kVK_Delete where flags.contains(.maskAlternate):
            buffer.deleteWord()
        case kVK_Delete:
            buffer.backspace()
        case kVK_ANSI_A where flags.contains(.maskCommand), kVK_ANSI_X where flags.contains(.maskCommand),
             kVK_ANSI_Z where flags.contains(.maskCommand):
            // Probably erasing it, so it doesn't count.
            buffer.forget()
        case _ where flags.contains(.maskCommand):
            finish()
        case _ where flags.contains(.maskControl):
            buffer.forget()
        default:
            var length = 0
            var units = [UniChar](repeating: 0, count: 8)
            event.keyboardGetUnicodeString(
                maxStringLength: units.count, actualStringLength: &length, unicodeString: &units)
            let typed = String(utf16CodeUnits: units, count: length)
            let capsLock = flags.contains(.maskAlphaShift)
            for c in capsLock || flags.contains(.maskShift) ? typed.uppercased() : typed {
                if !isWordCharacter(c) { reloadListIfChanged() }
                if buffer.type(c, capsLock: capsLock) { onHit() }
            }
        }
    }

    private func finish() {
        reloadListIfChanged()
        if buffer.finish() { onHit() }
    }

    private func reloadListIfChanged() {
        guard let date = Files.wordListDate(), date != listDate,
              let text = try? String(contentsOf: Files.wordList, encoding: .utf8) else { return }
        buffer.list = WordList(text)
        listDate = date
    }
}
