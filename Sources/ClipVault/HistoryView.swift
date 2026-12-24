import SwiftUI
import AppKit

/// The menu-bar panel, designed like a native Apple utility (Spotlight /
/// Control Center): vibrancy material, pill search field, quiet section
/// headers, rounded accent selection, SF Symbols in soft tinted tiles,
/// minimal footer. System colors + SF type only, so light/dark mode and
/// the user's accent color work automatically.
struct HistoryView: View {
    @ObservedObject var store = HistoryStore.shared
    @ObservedObject var settings = Settings.shared
    /// (item, plainText, copyOnly) — a single click copies AND pastes.
    var onPick: (ClipItem, Bool, Bool) -> Void
    var onClose: () -> Void
    var onOpenSettings: () -> Void

    @State private var query = ""
    @State private var filter: ClipFilter = .all
    @State private var selection: UUID?
    @State private var justCopiedID: UUID?
    @State private var previewItem: ClipItem?
    @State private var keyMonitor: Any?
    @FocusState private var searchFocused: Bool

    private var filtered: [ClipItem] {
        HistoryLogic.search(HistoryLogic.filter(store.items, by: filter), query: query)
    }
    private var ordered: [ClipItem] { pinned + recent }
    private var pinned: [ClipItem] { filtered.filter { $0.pinned } }
    private var recent: [ClipItem] { filtered.filter { !$0.pinned } }

    var body: some View {
        VStack(spacing: 0) {
            searchField
                .padding(.horizontal, Design.inset)
                .padding(.top, Design.inset)
                .padding(.bottom, 8)
            filterChips
                .padding(.horizontal, Design.inset)
                .padding(.bottom, 6)
            if filtered.isEmpty { emptyState } else { list }
            footer
        }
        .frame(width: Design.panelWidth, height: Design.panelHeight)
        .background(.regularMaterial)
        .onAppear {
            searchFocused = true
            selection = filtered.first?.id
            installKeyMonitor()
        }
        .onDisappear { removeKeyMonitor() }
        .sheet(item: $previewItem) { item in
            ClipPreview(item: item) { plain, copyOnly in
                previewItem = nil
                pick(item, plainText: plain, copyOnly: copyOnly)
            }
        }
        .onMoveCommand { move($0) }
        .onExitCommand { onClose() }
        .onChange(of: query) { _ in selection = filtered.first?.id }
        .onChange(of: filter) { _ in selection = filtered.first?.id }
    }

    private var filterChips: some View {
        HStack(spacing: 6) {
            ForEach(ClipFilter.allCases) { f in
                Button(f.rawValue) { filter = f }
                    .font(.system(size: 12, weight: filter == f ? .semibold : .regular))
                    .foregroundStyle(filter == f ? Color.white : .secondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(filter == f
                                               ? Color.accentColor
                                               : Color.primary.opacity(0.06)))
                    .buttonStyle(.plain)
            }
            Spacer()
            Text("Click to paste · ⌘1–9 quick paste")
                .font(.system(size: 11))
                .foregroundStyle(.tertiary)
        }
        .animation(.easeOut(duration: 0.15), value: filter)
    }

    /// ⌘1…⌘9 pastes the first nine visible items; ⌘⌫ deletes the selection.
    private func installKeyMonitor() {
        removeKeyMonitor()
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            guard event.modifierFlags.contains(.command) else { return event }
            let digitKeys: [UInt16: Int] = [18: 1, 19: 2, 20: 3, 21: 4, 23: 5,
                                            22: 6, 26: 7, 28: 8, 25: 9]
            if let n = digitKeys[event.keyCode], n <= ordered.count {
                pick(ordered[n - 1])
                return nil
            }
            if event.keyCode == 51, // ⌘⌫
               let item = ordered.first(where: { $0.id == selection }) {
                store.delete(item)
                selection = filtered.first?.id
                return nil
            }
            return event
        }
    }

    private func removeKeyMonitor() {
        if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
        keyMonitor = nil
    }

    /// Single click = copy + paste immediately, with a brief ✓ confirmation.
    private func pick(_ item: ClipItem, plainText: Bool = false, copyOnly: Bool = false) {
        selection = item.id
        justCopiedID = item.id
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) {
            onPick(item, plainText, copyOnly)
        }
    }

    private var searchField: some View {
        HStack(spacing: 7) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(.secondary)
            TextField("Search clipboard", text: $query)
                .textFieldStyle(.plain)
                .font(.system(size: 14))
                .focused($searchFocused)
                .onSubmit { pickSelected() }
            if !query.isEmpty {
                Button { query = "" } label: {
                    Image(systemName: "xmark.circle.fill")
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .help("Clear search")
            } else if settings.paused {
                Label("Paused", systemImage: "pause.circle.fill")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.orange)
            }
        }
        .padding(.horizontal, 11)
        .frame(height: 36)
        .background(.quaternary.opacity(0.45),
                    in: RoundedRectangle(cornerRadius: Design.cornerLarge, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Design.cornerLarge, style: .continuous)
                .strokeBorder(searchFocused ? Color.accentColor.opacity(0.55) : .clear,
                              lineWidth: 1.5)
        )
        .animation(.easeOut(duration: 0.15), value: searchFocused)
    }

    private var list: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: Design.rowSpacing) {
                    if !pinned.isEmpty {
                        PanelSectionHeader(title: "Pinned")
                        ForEach(pinned) { row($0) }
                    }
                    if !recent.isEmpty {
                        if !pinned.isEmpty { PanelSectionHeader(title: "Recent") }
                        ForEach(recent) { row($0) }
                    }
                }
                .padding(.horizontal, 8)
                .padding(.bottom, 8)
            }
            .scrollIndicators(.hidden)
            .onChange(of: selection) { id in
                if let id {
                    withAnimation(.easeOut(duration: 0.15)) {
                        proxy.scrollTo(id, anchor: .center)
                    }
                }
            }
        }
    }

    private func row(_ item: ClipItem) -> some View {
        let quickIndex = ordered.firstIndex { $0.id == item.id }
        return ClipRow(item: item, isSelected: selection == item.id,
                       quickNumber: (quickIndex != nil && quickIndex! < 9)
                           ? quickIndex! + 1 : nil,
                       justCopied: justCopiedID == item.id)
            .id(item.id)
            .contentShape(RoundedRectangle(cornerRadius: Design.corner, style: .continuous))
            // One click copies AND pastes into the previous app.
            .onTapGesture { pick(item) }
            .contextMenu {
                Button("Paste") { pick(item) }
                Button("Paste as Plain Text") { pick(item, plainText: true) }
                Button("Copy Only") { pick(item, copyOnly: true) }
                Button("Preview…") { previewItem = item }
                Divider()
                Button(item.pinned ? "Unpin" : "Pin") { store.togglePin(item) }
                Button("Delete", role: .destructive) { store.delete(item) }
            }
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "doc.on.clipboard")
                .font(.system(size: 40, weight: .light))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(.tertiary)
            Text(store.items.isEmpty ? "Nothing copied yet" : "No results")
                .font(.system(size: 15, weight: .semibold))
            Text(store.items.isEmpty
                 ? "Copy anything and it will appear here."
                 : "Try a different search.")
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(24)
    }

    private var footer: some View {
        VStack(spacing: 0) {
            Divider().opacity(0.6)
            HStack(spacing: 4) {
                Text("\(filtered.count) item\(filtered.count == 1 ? "" : "s")")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                KeyChip(text: settings.hotKeyDescription).padding(.leading, 4)
                Spacer()
                HoverIconButton(symbol: settings.paused ? "play.circle" : "pause.circle",
                                help: settings.paused ? "Resume recording" : "Pause recording",
                                isActive: settings.paused) { settings.paused.toggle() }
                HoverIconButton(symbol: "trash",
                                help: "Clear history (pinned items are kept)") { store.clearAll() }
                HoverIconButton(symbol: "gearshape", help: "Settings") { onOpenSettings() }
                HoverIconButton(symbol: "power", help: "Quit ClipVault") { NSApp.terminate(nil) }
            }
            .padding(.horizontal, Design.inset)
            .padding(.vertical, 7)
        }
    }

    private func move(_ direction: MoveCommandDirection) {
        guard !filtered.isEmpty else { return }
        let index = ordered.firstIndex { $0.id == selection } ?? 0
        switch direction {
        case .down: selection = ordered[min(index + 1, ordered.count - 1)].id
        case .up:   selection = ordered[max(index - 1, 0)].id
        default: break
        }
    }

    private func pickSelected() {
        if let item = filtered.first(where: { $0.id == selection }) ?? filtered.first {
            pick(item)
        }
    }
}

struct ClipRow: View {
    let item: ClipItem
    var isSelected = false
    var quickNumber: Int?
    var justCopied = false
    @State private var hovering = false

    var body: some View {
        HStack(spacing: 11) {
            icon
            VStack(alignment: .leading, spacing: 1) {
                Text(item.preview.isEmpty ? "—" : item.preview)
                    .font(.system(size: 13.5))
                    .foregroundStyle(isSelected ? Color.white : .primary)
                    .lineLimit(2)
                    .truncationMode(.tail)
                Text(subtitle)
                    .font(.system(size: 11.5))
                    .foregroundStyle(isSelected ? Color.white.opacity(0.75) : .secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 8)
            if justCopied {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 16))
                    .foregroundStyle(isSelected ? Color.white : .green)
                    .transition(.scale.combined(with: .opacity))
            } else if let quickNumber {
                KeyChip(text: "⌘\(quickNumber)")
            }
            if item.pinned {
                Image(systemName: "pin.fill")
                    .font(.system(size: 11))
                    .foregroundStyle(isSelected ? Color.white.opacity(0.9) : .orange)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(
            RoundedRectangle(cornerRadius: Design.corner, style: .continuous)
                .fill(isSelected ? Color.accentColor
                                 : (hovering ? Color.primary.opacity(0.05) : .clear))
        )
        .onHover { hovering = $0 }
        .animation(.easeOut(duration: 0.12), value: isSelected)
        .animation(.easeOut(duration: 0.12), value: hovering)
    }

    private var subtitle: String {
        let time = item.date.formatted(.relative(presentation: .named))
        if let app = item.sourceApp { return "\(app) · \(time)" }
        return time
    }

    @ViewBuilder private var icon: some View {
        switch item.kind {
        case .image:
            if let image = HistoryStore.shared.thumbnail(for: item) {
                Image(nsImage: image)
                    .resizable().scaledToFill()
                    .frame(width: 36, height: 36)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(.separator.opacity(0.4), lineWidth: 0.5))
            } else { tile }
        case .files:
            if let path = item.filePaths?.first {
                Image(nsImage: NSWorkspace.shared.icon(forFile: path))
                    .resizable().frame(width: 32, height: 32)
                    .frame(width: 36, height: 36)
            } else { tile }
        case .color:
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(Color(hex: item.text ?? "") ?? .gray)
                .frame(width: 36, height: 36)
                .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .strokeBorder(.separator.opacity(0.4), lineWidth: 0.5))
        case .text, .link:
            tile
        }
    }

    /// SF Symbol in a soft tinted squircle, like Settings/Finder sidebars.
    private var tile: some View {
        let tint = Design.tileColor(for: item.kind)
        return Image(systemName: Design.symbol(for: item.kind))
            .font(.system(size: 16, weight: .medium))
            .symbolRenderingMode(.hierarchical)
            .foregroundStyle(isSelected ? Color.white : tint)
            .frame(width: 36, height: 36)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(isSelected ? Color.white.opacity(0.22) : tint.opacity(0.13))
            )
    }
}

extension Color {
    init?(hex: String) {
        var h = hex.trimmingCharacters(in: .whitespaces)
        if h.hasPrefix("#") { h.removeFirst() }
        guard let value = UInt64(h, radix: 16) else { return nil }
        switch h.count {
        case 3:
            self.init(red: Double((value >> 8) & 0xF) / 15,
                      green: Double((value >> 4) & 0xF) / 15,
                      blue: Double(value & 0xF) / 15)
        case 6, 8:
            self.init(red: Double((value >> 16) & 0xFF) / 255,
                      green: Double((value >> 8) & 0xFF) / 255,
                      blue: Double(value & 0xFF) / 255)
        default:
            return nil
        }
    }
}


/// Expanded preview (context menu → Preview…): full text or image,
/// with Paste / Paste as Plain Text actions.
struct ClipPreview: View {
    let item: ClipItem
    var onPaste: (Bool, Bool) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(item.kind.rawValue.capitalized)
                    .font(.headline)
                Spacer()
                if let app = item.sourceApp {
                    Text(app).font(.subheadline).foregroundStyle(.secondary)
                }
            }
            Group {
                if item.kind == .image, let image = HistoryStore.shared.image(for: item) {
                    Image(nsImage: image)
                        .resizable().scaledToFit()
                        .frame(maxWidth: 520, maxHeight: 360)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                } else {
                    ScrollView {
                        Text(item.plainText.isEmpty ? item.preview : item.plainText)
                            .font(.system(size: 13.5))
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(maxHeight: 320)
                }
            }
            HStack {
                Button("Copy Only") { onPaste(false, true) }
                Spacer()
                Button("Paste as Plain Text") { onPaste(true, false) }
                Button("Paste") { onPaste(false, false) }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .frame(width: 560)
    }
}
