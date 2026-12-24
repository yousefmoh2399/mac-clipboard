import Carbon
import AppKit

/// Global hot keys via Carbon `RegisterEventHotKey` — the native,
/// dependency-free way. Works without Accessibility permission.
/// Two slots: 1 = open panel (user-chosen), 2 = pause/resume (⌘⇧P).
final class HotKeyManager {
    static let shared = HotKeyManager()
    private var refs: [UInt32: EventHotKeyRef] = [:]
    private var handlerRef: EventHandlerRef?
    var onPressed: (() -> Void)?
    var onPausePressed: (() -> Void)?

    private init() {}

    func register(keyCode: UInt32, modifiers: UInt32) {
        installHandlerIfNeeded()
        registerSlot(id: 1, keyCode: keyCode, modifiers: modifiers)
        // Fixed pause/resume shortcut: ⌘⇧P (kVK_ANSI_P = 35)
        registerSlot(id: 2, keyCode: 35, modifiers: UInt32(cmdKey | shiftKey))
    }

    private func registerSlot(id: UInt32, keyCode: UInt32, modifiers: UInt32) {
        if let old = refs[id] { UnregisterEventHotKey(old) }
        var ref: EventHotKeyRef?
        let hotKeyID = EventHotKeyID(signature: OSType(0x434C5654), id: id) // "CLVT"
        RegisterEventHotKey(keyCode, modifiers, hotKeyID,
                            GetApplicationEventTarget(), 0, &ref)
        refs[id] = ref
    }

    private func installHandlerIfNeeded() {
        guard handlerRef == nil else { return }
        var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard),
                                      eventKind: UInt32(kEventHotKeyPressed))
        let selfPtr = Unmanaged.passUnretained(self).toOpaque()
        InstallEventHandler(GetApplicationEventTarget(), { _, event, userData in
            guard let userData, let event else { return noErr }
            var hotKeyID = EventHotKeyID()
            GetEventParameter(event, EventParamName(kEventParamDirectObject),
                              EventParamType(typeEventHotKeyID), nil,
                              MemoryLayout<EventHotKeyID>.size, nil, &hotKeyID)
            let manager = Unmanaged<HotKeyManager>.fromOpaque(userData).takeUnretainedValue()
            DispatchQueue.main.async {
                if hotKeyID.id == 2 { manager.onPausePressed?() }
                else { manager.onPressed?() }
            }
            return noErr
        }, 1, &eventType, selfPtr, &handlerRef)
    }

    func unregister() {
        for ref in refs.values { UnregisterEventHotKey(ref) }
        refs.removeAll()
        if let handlerRef { RemoveEventHandler(handlerRef) }
        handlerRef = nil
    }
}
