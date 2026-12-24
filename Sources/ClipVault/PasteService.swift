import AppKit
import ApplicationServices

/// Puts an item back on the pasteboard and, when Accessibility permission is
/// granted, pastes it into the previously active app with a synthetic ⌘V.
/// Without the permission it simply copies — the user presses ⌘V themselves.
enum PasteService {
    static var accessibilityGranted: Bool { AXIsProcessTrusted() }

    static func requestAccessibility() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]
        _ = AXIsProcessTrustedWithOptions(options as CFDictionary)
    }

    static func openAccessibilitySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    static func copy(_ item: ClipItem, monitor: ClipboardMonitor, plainText: Bool = false) {
        let pb = NSPasteboard.general
        monitor.ignoreNextChange = true
        pb.clearContents()
        if plainText {
            pb.setString(item.plainText, forType: .string)
            return
        }
        switch item.kind {
        case .text, .link, .color:
            pb.setString(item.text ?? "", forType: .string)
        case .files:
            let urls = (item.filePaths ?? []).map { NSURL(fileURLWithPath: $0) }
            pb.writeObjects(urls)
        case .image:
            if let data = HistoryStore.shared.imageData(for: item) {
                pb.setData(data, forType: .png)
            }
        }
    }

    static func paste(_ item: ClipItem, monitor: ClipboardMonitor,
                      previousApp: NSRunningApplication?,
                      plainText: Bool = false, copyOnly: Bool = false) {
        copy(item, monitor: monitor, plainText: plainText)
        guard !copyOnly, accessibilityGranted else { return }
        previousApp?.activate()
        // Give the target app a moment to become active before ⌘V.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            let source = CGEventSource(stateID: .combinedSessionState)
            let vKey: CGKeyCode = 9 // kVK_ANSI_V
            let down = CGEvent(keyboardEventSource: source, virtualKey: vKey, keyDown: true)
            down?.flags = .maskCommand
            let up = CGEvent(keyboardEventSource: source, virtualKey: vKey, keyDown: false)
            up?.flags = .maskCommand
            down?.post(tap: .cghidEventTap)
            up?.post(tap: .cghidEventTap)
        }
    }
}
