import SwiftUI

/// ClipVault design tokens — Apple HIG inspired: system colors, SF type,
/// generous whitespace, consistent corner radii, subtle materials.
/// No custom brand colors: the app inherits the user's accent color,
/// appearance (light/dark) and accessibility settings automatically.
enum Design {
    static let panelWidth: CGFloat = 400
    static let panelHeight: CGFloat = 540
    static let corner: CGFloat = 10        // rows, icon tiles
    static let cornerLarge: CGFloat = 14   // cards, search field
    static let inset: CGFloat = 12         // panel padding
    static let rowSpacing: CGFloat = 2

    /// Soft tinted tile behind each kind icon, like Finder/Settings sidebars.
    static func tileColor(for kind: ClipKind) -> Color {
        switch kind {
        case .text:  return .blue
        case .link:  return .teal
        case .image: return .purple
        case .files: return .orange
        case .color: return .pink
        }
    }

    static func symbol(for kind: ClipKind) -> String {
        switch kind {
        case .text:  return "text.alignleft"
        case .link:  return "link"
        case .image: return "photo"
        case .files: return "doc"
        case .color: return "paintpalette"
        }
    }
}

/// Small keyboard-key chip, e.g. ⌘ ⇧ V — as in macOS Settings.
struct KeyChip: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.system(size: 11, weight: .medium, design: .rounded))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(.quaternary.opacity(0.6),
                        in: RoundedRectangle(cornerRadius: 5, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .strokeBorder(.separator.opacity(0.5), lineWidth: 0.5)
            )
    }
}

/// Circular icon button with a soft hover fill — toolbar style.
struct HoverIconButton: View {
    let symbol: String
    let help: String
    var isActive = false
    let action: () -> Void
    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .medium))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(isActive ? Color.accentColor : .secondary)
                .frame(width: 28, height: 28)
                .background(
                    Circle().fill(hovering ? Color.primary.opacity(0.08) : .clear)
                )
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .help(help)
        .onHover { hovering = $0 }
        .animation(.easeOut(duration: 0.12), value: hovering)
    }
}

/// Section header inside the panel: quiet, uppercase, secondary.
struct PanelSectionHeader: View {
    let title: String
    var body: some View {
        Text(title.uppercased())
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(.secondary)
            .kerning(0.4)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 10)
            .padding(.top, 10)
            .padding(.bottom, 4)
    }
}

/// The app glyph: white clipboard symbol on a blue gradient squircle —
/// the same artwork as the app icon, drawn natively so it stays crisp.
struct AppGlyph: View {
    var size: CGFloat = 64
    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.225, style: .continuous)
            .fill(LinearGradient(colors: [Color(red: 0.20, green: 0.55, blue: 1.0),
                                          Color(red: 0.05, green: 0.35, blue: 0.95)],
                                 startPoint: .top, endPoint: .bottom))
            .frame(width: size, height: size)
            .overlay(
                Image(systemName: "doc.on.clipboard.fill")
                    .font(.system(size: size * 0.46, weight: .medium))
                    .foregroundStyle(.white)
            )
            .overlay(
                RoundedRectangle(cornerRadius: size * 0.225, style: .continuous)
                    .strokeBorder(.white.opacity(0.25), lineWidth: 0.5)
            )
    }
}
