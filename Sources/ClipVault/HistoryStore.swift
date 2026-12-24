import Foundation
import AppKit

/// Local-only persistence: JSON index + image files in Application Support.
final class HistoryStore: ObservableObject {
    static let shared = HistoryStore()
    @Published private(set) var items: [ClipItem] = []

    private let fm = FileManager.default
    private(set) lazy var baseDir: URL = {
        let dir = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("ClipVault", isDirectory: true)
        try? fm.createDirectory(at: dir.appendingPathComponent("images"),
                                withIntermediateDirectories: true)
        return dir
    }()
    private var indexURL: URL { baseDir.appendingPathComponent("history.json") }
    private let saveQueue = DispatchQueue(label: "clipvault.save", qos: .utility)
    private var pendingSave: DispatchWorkItem?
    /// Decoded thumbnails, capped so memory stays tiny.
    private let thumbCache: NSCache<NSString, NSImage> = {
        let c = NSCache<NSString, NSImage>()
        c.countLimit = 60
        c.totalCostLimit = 8 * 1024 * 1024
        return c
    }()

    private init() { load() }

    func load() {
        guard let data = try? Data(contentsOf: indexURL),
              let decoded = try? JSONDecoder().decode([ClipItem].self, from: data)
        else { return }
        items = decoded
    }

    func add(_ item: ClipItem) {
        items = HistoryLogic.inserting(item, into: items, limit: Settings.shared.historyLimit)
        pruneImageFiles()
        save()
    }

    func togglePin(_ item: ClipItem) {
        guard let i = items.firstIndex(where: { $0.id == item.id }) else { return }
        items[i].pinned.toggle()
        save()
    }

    func delete(_ item: ClipItem) {
        items.removeAll { $0.id == item.id }
        if let name = item.imageFileName {
            try? fm.removeItem(at: baseDir.appendingPathComponent("images/\(name)"))
        }
        save()
    }

    func clearAll(keepPinned: Bool = true) {
        let removed = keepPinned ? items.filter { !$0.pinned } : items
        for item in removed {
            if let name = item.imageFileName {
                try? fm.removeItem(at: baseDir.appendingPathComponent("images/\(name)"))
            }
        }
        items = keepPinned ? items.filter { $0.pinned } : []
        save()
    }

    func applyLimit() {
        items = HistoryLogic.trimmed(items, limit: Settings.shared.historyLimit)
        pruneImageFiles()
        save()
    }

    // MARK: Images

    func storeImage(_ data: Data) -> String? {
        // Name by content hash so identical images de-duplicate naturally.
        let name = "\(data.hashValue.magnitude)-\(data.count).png"
        let url = baseDir.appendingPathComponent("images/\(name)")
        if !fm.fileExists(atPath: url.path) {
            do { try data.write(to: url) } catch { return nil }
        }
        return name
    }

    /// Small cached thumbnail for list rows (never decodes full-size twice).
    func thumbnail(for item: ClipItem) -> NSImage? {
        guard let name = item.imageFileName else { return nil }
        if let cached = thumbCache.object(forKey: name as NSString) { return cached }
        guard let full = NSImage(contentsOf: baseDir.appendingPathComponent("images/\(name)"))
        else { return nil }
        let side: CGFloat = 72
        let scale = min(side / max(full.size.width, 1), side / max(full.size.height, 1), 1)
        let thumb = NSImage(size: NSSize(width: full.size.width * scale,
                                         height: full.size.height * scale))
        thumb.lockFocus()
        full.draw(in: NSRect(origin: .zero, size: thumb.size))
        thumb.unlockFocus()
        thumbCache.setObject(thumb, forKey: name as NSString,
                             cost: Int(thumb.size.width * thumb.size.height * 4))
        return thumb
    }

    func image(for item: ClipItem) -> NSImage? {
        guard let name = item.imageFileName else { return nil }
        return NSImage(contentsOf: baseDir.appendingPathComponent("images/\(name)"))
    }

    /// Lightweight stats for Settings.
    var stats: (items: Int, pinned: Int, images: Int, storageBytes: Int64) {
        var bytes: Int64 = 0
        let dir = baseDir.appendingPathComponent("images")
        for file in (try? fm.contentsOfDirectory(atPath: dir.path)) ?? [] {
            let attrs = try? fm.attributesOfItem(atPath: dir.appendingPathComponent(file).path)
            bytes += (attrs?[.size] as? NSNumber)?.int64Value ?? 0
        }
        return (items.count, items.filter { $0.pinned }.count,
                items.filter { $0.kind == .image }.count, bytes)
    }

    func imageData(for item: ClipItem) -> Data? {
        guard let name = item.imageFileName else { return nil }
        return try? Data(contentsOf: baseDir.appendingPathComponent("images/\(name)"))
    }

    private func pruneImageFiles() {
        let used = Set(items.compactMap { $0.imageFileName })
        let dir = baseDir.appendingPathComponent("images")
        for file in (try? fm.contentsOfDirectory(atPath: dir.path)) ?? [] where !used.contains(file) {
            try? fm.removeItem(at: dir.appendingPathComponent(file))
        }
    }

    /// Debounced, off-main-thread save: rapid copies coalesce into one write.
    private func save() {
        pendingSave?.cancel()
        let snapshot = items
        let url = indexURL
        let work = DispatchWorkItem {
            if let data = try? JSONEncoder().encode(snapshot) {
                try? data.write(to: url, options: .atomic)
            }
        }
        pendingSave = work
        saveQueue.asyncAfter(deadline: .now() + 0.4, execute: work)
    }
}
