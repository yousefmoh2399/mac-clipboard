import Foundation

enum ClipKind: String, Codable {
    case text, image, files, link, color
}

struct ClipItem: Identifiable, Codable, Equatable {
    var id: UUID
    var date: Date
    var kind: ClipKind
    var text: String?
    var filePaths: [String]?
    var imageFileName: String?
    var pinned: Bool
    var sourceApp: String?

    init(kind: ClipKind, text: String? = nil, filePaths: [String]? = nil,
         imageFileName: String? = nil, pinned: Bool = false, sourceApp: String? = nil) {
        self.id = UUID()
        self.date = Date()
        self.kind = kind
        self.text = text
        self.filePaths = filePaths
        self.imageFileName = imageFileName
        self.pinned = pinned
        self.sourceApp = sourceApp
    }

    /// Identity used for de-duplication: same content = same key.
    var dedupeKey: String {
        switch kind {
        case .text, .link, .color: return "t:" + (text ?? "")
        case .files: return "f:" + (filePaths ?? []).joined(separator: "|")
        case .image: return "i:" + (imageFileName ?? id.uuidString)
        }
    }

    var preview: String {
        switch kind {
        case .text, .link, .color:
            return (text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        case .files:
            let names = (filePaths ?? []).map { ($0 as NSString).lastPathComponent }
            return names.joined(separator: ", ")
        case .image:
            return "Image"
        }
    }

    var searchableText: String {
        (preview + " " + (sourceApp ?? "")).lowercased()
    }

    /// Plain-text representation used by "Paste as Plain Text".
    var plainText: String {
        switch kind {
        case .text, .link, .color: return text ?? ""
        case .files: return (filePaths ?? []).joined(separator: "\n")
        case .image: return imageFileName ?? "Image"
        }
    }
}

enum ClipClassifier {
    static func classify(text: String) -> ClipKind {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if isHexColor(t) { return .color }
        if let url = URL(string: t), let scheme = url.scheme?.lowercased(),
           ["http", "https"].contains(scheme), url.host != nil, !t.contains(" ") {
            return .link
        }
        return .text
    }

    static func isHexColor(_ s: String) -> Bool {
        var hex = s
        if hex.hasPrefix("#") { hex.removeFirst() }
        guard [3, 6, 8].contains(hex.count) else { return false }
        return hex.allSatisfy { $0.isHexDigit }
    }
}

/// Pure history logic (unit-tested): newest first, pinned survive trimming.
struct HistoryLogic {
    static func inserting(_ item: ClipItem, into items: [ClipItem], limit: Int) -> [ClipItem] {
        var result = items.filter { $0.dedupeKey != item.dedupeKey }
        // Keep the pinned flag if the same content was pinned before.
        var newItem = item
        if let old = items.first(where: { $0.dedupeKey == item.dedupeKey }), old.pinned {
            newItem.pinned = true
        }
        result.insert(newItem, at: 0)
        return trimmed(result, limit: limit)
    }

    static func trimmed(_ items: [ClipItem], limit: Int) -> [ClipItem] {
        guard limit > 0, items.count > limit else { return items }
        var kept: [ClipItem] = []
        var unpinnedKept = 0
        let unpinnedLimit = max(0, limit - items.filter { $0.pinned }.count)
        for item in items {
            if item.pinned {
                kept.append(item)
            } else if unpinnedKept < unpinnedLimit {
                kept.append(item)
                unpinnedKept += 1
            }
        }
        return kept
    }

    static func filter(_ items: [ClipItem], by filter: ClipFilter) -> [ClipItem] {
        filter == .all ? items : items.filter { filter.matches($0) }
    }

    static func search(_ items: [ClipItem], query: String) -> [ClipItem] {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        guard !q.isEmpty else { return items }
        return items.filter { $0.searchableText.contains(q) }
    }
}


/// Panel filter chips.
enum ClipFilter: String, CaseIterable, Identifiable {
    case all = "All", text = "Text", images = "Images", files = "Files", links = "Links"
    var id: String { rawValue }
    func matches(_ item: ClipItem) -> Bool {
        switch self {
        case .all: return true
        case .text: return item.kind == .text || item.kind == .color
        case .images: return item.kind == .image
        case .files: return item.kind == .files
        case .links: return item.kind == .link
        }
    }
}
