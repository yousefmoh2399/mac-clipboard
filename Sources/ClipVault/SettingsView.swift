import SwiftUI
import AppKit

/// Button that records the next key combination the user presses.
struct ShortcutRecorder: View {
    @ObservedObject var settings = Settings.shared
    @State private var recording = false
    @State private var monitor: Any?
    var onChanged: () -> Void

    var body: some View {
        Button(recording ? "Press keys… (Esc to cancel)" : settings.hotKeyDescription) {
            recording ? stop() : start()
        }
        .buttonStyle(.bordered)
        .frame(minWidth: 130)
    }

    private func start() {
        recording = true
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            if event.keyCode == 53 { // Esc
                stop()
                return nil
            }
            let modifiers = KeyNames.carbonModifiers(from: event.modifierFlags)
            // Require at least one modifier so normal typing isn't captured.
            guard modifiers != 0 else { return nil }
            settings.hotKeyCode = UInt32(event.keyCode)
            settings.hotKeyModifiers = modifiers
            stop()
            onChanged()
            return nil
        }
    }

    private func stop() {
        recording = false
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
    }
}

struct SettingsView: View {
    @ObservedObject var settings = Settings.shared
    @State private var launchAtLogin = LaunchAtLogin.isEnabled
    @State private var accessibility = PasteService.accessibilityGranted
    @State private var newExcludedApp = ""
    @ObservedObject private var store = HistoryStore.shared
    var onShortcutChanged: () -> Void

    var body: some View {
        Form {
            Section {
                HStack(spacing: 14) {
                    AppGlyph(size: 52)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("ClipVault").font(.title3.weight(.semibold))
                        Text("Your clipboard history, in the menu bar.")
                            .font(.subheadline).foregroundStyle(.secondary)
                    }
                    Spacer()
                }
                .padding(.vertical, 4)
            }
            Section("Shortcut") {
                HStack {
                    Text("Open ClipVault")
                    Spacer()
                    ShortcutRecorder(onChanged: onShortcutChanged)
                }
                Text("Tip: ⌘⇧V feels like Windows+V. Pick any two or more keys.")
                    .font(.caption).foregroundStyle(.secondary)
            }

            Section("History") {
                Stepper("Keep up to \(settings.historyLimit) items",
                        value: $settings.historyLimit, in: 20...2000, step: 20)
                    .onChange(of: settings.historyLimit) { _ in
                        HistoryStore.shared.applyLimit()
                    }
                Toggle("Pause recording (⌘⇧P anywhere)", isOn: $settings.paused)
                Stepper("Skip images over \(settings.maxImageMB) MB",
                        value: $settings.maxImageMB, in: 1...50)
                Button("Clear history (keep pinned)", role: .destructive) {
                    HistoryStore.shared.clearAll()
                }
            }

            Section("System") {
                Toggle("Launch ClipVault at login", isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) { value in
                        if !LaunchAtLogin.set(value) {
                            launchAtLogin = LaunchAtLogin.isEnabled
                        }
                    }
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Paste directly into apps")
                        Text(accessibility
                             ? "Accessibility permission granted."
                             : "Needs Accessibility permission. Without it, ClipVault copies and you press ⌘V.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    if !accessibility {
                        Button("Grant…") {
                            PasteService.requestAccessibility()
                            PasteService.openAccessibilitySettings()
                        }
                    }
                }
            }

            Section("Excluded apps") {
                Text("Copies made while these apps are frontmost are never recorded. Add a bundle ID, e.g. com.1password.1password.")
                    .font(.caption).foregroundStyle(.secondary)
                ForEach(settings.excludedBundleIDs, id: \.self) { bundleID in
                    HStack {
                        Text(bundleID).font(.system(size: 12, design: .monospaced))
                        Spacer()
                        Button {
                            settings.excludedBundleIDs.removeAll { $0 == bundleID }
                        } label: { Image(systemName: "minus.circle.fill") }
                        .buttonStyle(.plain)
                        .foregroundStyle(.red)
                    }
                }
                HStack {
                    TextField("com.example.app", text: $newExcludedApp)
                        .textFieldStyle(.roundedBorder)
                    Button("Add") {
                        let id = newExcludedApp.trimmingCharacters(in: .whitespaces)
                        if !id.isEmpty, !settings.excludedBundleIDs.contains(id) {
                            settings.excludedBundleIDs.append(id)
                        }
                        newExcludedApp = ""
                    }
                    .disabled(newExcludedApp.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }

            Section("About") {
                let stats = store.stats
                LabeledContent("Version", value: AppInfo.version)
                LabeledContent("History",
                               value: "\(stats.items) items · \(stats.pinned) pinned · \(stats.images) images")
                LabeledContent("Storage",
                               value: ByteCountFormatter.string(
                                   fromByteCount: stats.storageBytes, countStyle: .file))
                Button("Check for updates on GitHub…") {
                    NSWorkspace.shared.open(AppInfo.releasesURL)
                }
            }

            Section {
                Text("Everything stays on this Mac. No account, no network, no tracking. Passwords and concealed clipboard items are never recorded.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .frame(width: 500, height: 680)
        .onAppear { accessibility = PasteService.accessibilityGranted }
    }
}
