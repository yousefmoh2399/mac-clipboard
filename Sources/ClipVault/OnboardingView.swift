import SwiftUI

/// First-launch setup: choose the shortcut, launch-at-login, and the
/// optional Accessibility permission — explained before macOS asks.
struct OnboardingView: View {
    @ObservedObject var settings = Settings.shared
    @State private var launchAtLogin = true
    var onShortcutChanged: () -> Void
    var onFinish: () -> Void

    var body: some View {
        VStack(spacing: 18) {
            AppGlyph(size: 84)
                .shadow(color: .black.opacity(0.18), radius: 14, y: 6)
            VStack(spacing: 6) {
                Text("Welcome to ClipVault")
                    .font(.system(size: 26, weight: .bold))
                Text("Every copy is kept — text, images and files —\nright in your menu bar. Free, private, feather-light.")
                    .font(.system(size: 14))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
                    .lineSpacing(3)
            }

            GroupBox {
                VStack(spacing: 14) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Your shortcut").bold()
                            Text("Press these keys anywhere to open your history.")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        ShortcutRecorder(onChanged: onShortcutChanged)
                    }
                    Divider()
                    Toggle("Start ClipVault when I log in", isOn: $launchAtLogin)
                    Divider()
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Paste with one click").bold()
                            Text("Optional: grant Accessibility so ClipVault can paste for you. Without it, it copies and you press ⌘V.")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button("Grant…") {
                            PasteService.requestAccessibility()
                        }
                    }
                }
                .padding(6)
            }

            Button("Start using ClipVault") {
                LaunchAtLogin.set(launchAtLogin)
                settings.hasOnboarded = true
                onFinish()
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .keyboardShortcut(.defaultAction)
        }
        .padding(32)
        .frame(width: 500)
    }
}
