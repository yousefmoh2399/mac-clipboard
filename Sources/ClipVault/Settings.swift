import Foundation
import AppKit
import Carbon

/// User settings persisted in UserDefaults. No network, ever.
final class Settings: ObservableObject {
    static let shared = Settings()
    private let defaults = UserDefaults.standard

    @Published var historyLimit: Int {
        didSet { defaults.set(historyLimit, forKey: "historyLimit") }
    }
    @Published var paused: Bool {
        didSet { defaults.set(paused, forKey: "paused") }
    }
    @Published var hotKeyCode: UInt32 {
        didSet { defaults.set(Int(hotKeyCode), forKey: "hotKeyCode") }
    }
    /// Carbon modifier mask (cmdKey, shiftKey, optionKey, controlKey).
    @Published var hotKeyModifiers: UInt32 {
        didSet { defaults.set(Int(hotKeyModifiers), forKey: "hotKeyModifiers") }
    }
    /// Bundle IDs whose copies are never recorded (e.g. password managers).
    @Published var excludedBundleIDs: [String] {
        didSet { defaults.set(excludedBundleIDs, forKey: "excludedBundleIDs") }
    }
    /// Images larger than this (MB) are skipped to keep history light.
    @Published var maxImageMB: Int {
        didSet { defaults.set(maxImageMB, forKey: "maxImageMB") }
    }
    var hasOnboarded: Bool {
        get { defaults.bool(forKey: "hasOnboarded") }
        set { defaults.set(newValue, forKey: "hasOnboarded") }
    }

    private init() {
        historyLimit = defaults.object(forKey: "historyLimit") as? Int ?? 200
        paused = defaults.bool(forKey: "paused")
        // Default shortcut: ⌘⇧V  (kVK_ANSI_V = 9)
        hotKeyCode = UInt32(defaults.object(forKey: "hotKeyCode") as? Int ?? 9)
        hotKeyModifiers = UInt32(defaults.object(forKey: "hotKeyModifiers") as? Int
                                 ?? Int(cmdKey | shiftKey))
        excludedBundleIDs = defaults.stringArray(forKey: "excludedBundleIDs") ?? []
        maxImageMB = defaults.object(forKey: "maxImageMB") as? Int ?? 10
    }

    var hotKeyDescription: String {
        var s = ""
        if hotKeyModifiers & UInt32(controlKey) != 0 { s += "⌃" }
        if hotKeyModifiers & UInt32(optionKey) != 0 { s += "⌥" }
        if hotKeyModifiers & UInt32(shiftKey) != 0 { s += "⇧" }
        if hotKeyModifiers & UInt32(cmdKey) != 0 { s += "⌘" }
        s += KeyNames.name(for: hotKeyCode)
        return s
    }
}

enum KeyNames {
    private static let map: [UInt32: String] = [
        0: "A", 1: "S", 2: "D", 3: "F", 4: "H", 5: "G", 6: "Z", 7: "X", 8: "C",
        9: "V", 11: "B", 12: "Q", 13: "W", 14: "E", 15: "R", 16: "Y", 17: "T",
        18: "1", 19: "2", 20: "3", 21: "4", 22: "6", 23: "5", 24: "=", 25: "9",
        26: "7", 27: "-", 28: "8", 29: "0", 30: "]", 31: "O", 32: "U", 33: "[",
        34: "I", 35: "P", 37: "L", 38: "J", 39: "'", 40: "K", 41: ";", 42: "\\",
        43: ",", 44: "/", 45: "N", 46: "M", 47: ".", 49: "Space", 36: "↩",
        48: "⇥", 51: "⌫", 53: "⎋", 123: "←", 124: "→", 125: "↓", 126: "↑",
        122: "F1", 120: "F2", 99: "F3", 118: "F4", 96: "F5", 97: "F6", 98: "F7",
        100: "F8", 101: "F9", 109: "F10", 103: "F11", 111: "F12"
    ]
    static func name(for code: UInt32) -> String { map[code] ?? "Key\(code)" }

    static func carbonModifiers(from flags: NSEvent.ModifierFlags) -> UInt32 {
        var m: UInt32 = 0
        if flags.contains(.command) { m |= UInt32(cmdKey) }
        if flags.contains(.shift) { m |= UInt32(shiftKey) }
        if flags.contains(.option) { m |= UInt32(optionKey) }
        if flags.contains(.control) { m |= UInt32(controlKey) }
        return m
    }
}


/// Release/update location. Set `githubRepo` to "owner/ClipVault" once the
/// public repository exists; the update check opens its Releases page.
enum AppInfo {
    static let version = "1.1.0"
    static let githubRepo = "yousefmoh2399/mac-clipboard"
    static var releasesURL: URL {
        URL(string: "https://github.com/\(githubRepo)/releases")!
    }
}
