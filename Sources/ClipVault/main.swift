import AppKit
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private let popover = NSPopover()
    private let monitor = ClipboardMonitor()
    private var previousApp: NSRunningApplication?
    private var settingsWindow: NSWindow?
    private var onboardingWindow: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Menu-bar-only app: no Dock icon, no main window.
        NSApp.setActivationPolicy(.accessory)

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "clipboard",
                                   accessibilityDescription: "ClipVault")
            button.action = #selector(statusItemClicked)
            button.target = self
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }

        popover.behavior = .transient
        popover.animates = true
        popover.contentViewController = NSHostingController(rootView: makeHistoryView())

        monitor.start()
        registerHotKey()

        if !Settings.shared.hasOnboarded {
            showOnboarding()
        }
    }

    private func makeHistoryView() -> HistoryView {
        HistoryView(
            onPick: { [weak self] item, plain, copyOnly in
                self?.pick(item, plainText: plain, copyOnly: copyOnly)
            },
            onClose: { [weak self] in self?.closePopover() },
            onOpenSettings: { [weak self] in
                self?.closePopover()
                self?.showSettings()
            }
        )
    }

    private func registerHotKey() {
        HotKeyManager.shared.onPressed = { [weak self] in self?.togglePopover() }
        HotKeyManager.shared.onPausePressed = { Settings.shared.paused.toggle() }
        HotKeyManager.shared.register(keyCode: Settings.shared.hotKeyCode,
                                      modifiers: Settings.shared.hotKeyModifiers)
    }

    @objc private func statusItemClicked() {
        if NSApp.currentEvent?.type == .rightMouseUp {
            showMenu()
        } else {
            togglePopover()
        }
    }

    private func showMenu() {
        let menu = NSMenu()
        menu.addItem(withTitle: "Open ClipVault  \(Settings.shared.hotKeyDescription)",
                     action: #selector(menuOpen), keyEquivalent: "")
        menu.addItem(withTitle: Settings.shared.paused ? "Resume recording" : "Pause recording",
                     action: #selector(menuPause), keyEquivalent: "")
        menu.addItem(withTitle: "Settings…", action: #selector(menuSettings), keyEquivalent: ",")
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit ClipVault", action: #selector(menuQuit), keyEquivalent: "q")
        for item in menu.items { item.target = self }
        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
    }

    @objc private func menuOpen() { togglePopover() }
    @objc private func menuPause() { Settings.shared.paused.toggle() }
    @objc private func menuSettings() { showSettings() }
    @objc private func menuQuit() { NSApp.terminate(nil) }

    private func togglePopover() {
        if popover.isShown {
            closePopover()
        } else {
            previousApp = NSWorkspace.shared.frontmostApplication
            // Fresh view each open so search/selection reset.
            popover.contentViewController = NSHostingController(rootView: makeHistoryView())
            guard let button = statusItem.button else { return }
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            NSApp.activate(ignoringOtherApps: true)
            popover.contentViewController?.view.window?.makeKey()
        }
    }

    private func closePopover() {
        popover.performClose(nil)
    }

    private func pick(_ item: ClipItem, plainText: Bool = false, copyOnly: Bool = false) {
        closePopover()
        PasteService.paste(item, monitor: monitor, previousApp: previousApp,
                           plainText: plainText, copyOnly: copyOnly)
    }

    private func showSettings() {
        if settingsWindow == nil {
            let view = SettingsView(onShortcutChanged: { [weak self] in self?.registerHotKey() })
            let window = NSWindow(contentViewController: NSHostingController(rootView: view))
            window.title = "ClipVault Settings"
            window.styleMask = [.titled, .closable, .fullSizeContentView]
            window.titlebarAppearsTransparent = true
            window.isMovableByWindowBackground = true
            window.isReleasedWhenClosed = false
            window.center()
            settingsWindow = window
        }
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow?.makeKeyAndOrderFront(nil)
    }

    private func showOnboarding() {
        let view = OnboardingView(
            onShortcutChanged: { [weak self] in self?.registerHotKey() },
            onFinish: { [weak self] in
                self?.onboardingWindow?.close()
                self?.onboardingWindow = nil
            }
        )
        let window = NSWindow(contentViewController: NSHostingController(rootView: view))
        window.title = "ClipVault"
        window.styleMask = [.titled, .closable, .fullSizeContentView]
        window.titlebarAppearsTransparent = true
        window.isMovableByWindowBackground = true
        window.isReleasedWhenClosed = false
        window.center()
        onboardingWindow = window
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
