import XCTest
@testable import ClipVault

final class HistoryLogicTests: XCTestCase {
    func testDedupeMovesToFrontAndKeepsPin() {
        var items: [ClipItem] = []
        items = HistoryLogic.inserting(ClipItem(kind: .text, text: "a"), into: items, limit: 10)
        items = HistoryLogic.inserting(ClipItem(kind: .text, text: "b"), into: items, limit: 10)
        items[1].pinned = true // pin "a"
        items = HistoryLogic.inserting(ClipItem(kind: .text, text: "a"), into: items, limit: 10)
        XCTAssertEqual(items.count, 2)
        XCTAssertEqual(items.first?.text, "a")
        XCTAssertTrue(items.first?.pinned ?? false)
    }

    func testTrimKeepsPinned() {
        var items: [ClipItem] = []
        for i in 0..<10 {
            items = HistoryLogic.inserting(ClipItem(kind: .text, text: "\(i)"), into: items, limit: 5)
        }
        XCTAssertEqual(items.count, 5)
        XCTAssertEqual(items.first?.text, "9")
    }

    func testClassify() {
        XCTAssertEqual(ClipClassifier.classify(text: "https://example.com/x"), .link)
        XCTAssertEqual(ClipClassifier.classify(text: "#0d9488"), .color)
        XCTAssertEqual(ClipClassifier.classify(text: "hello world"), .text)
    }

    func testSearch() {
        let items = [ClipItem(kind: .text, text: "Invoice March"),
                     ClipItem(kind: .text, text: "Meeting notes")]
        XCTAssertEqual(HistoryLogic.search(items, query: "invoice").count, 1)
        XCTAssertEqual(HistoryLogic.search(items, query: "").count, 2)
    }

    func testFilterAndPlainText() {
        let items = [ClipItem(kind: .text, text: "hello"),
                     ClipItem(kind: .link, text: "https://example.com"),
                     ClipItem(kind: .files, filePaths: ["/tmp/a.txt", "/tmp/b.pdf"])]
        XCTAssertEqual(HistoryLogic.filter(items, by: .links).count, 1)
        XCTAssertEqual(HistoryLogic.filter(items, by: .all).count, 3)
        XCTAssertEqual(items[2].plainText, "/tmp/a.txt\n/tmp/b.pdf")
    }
}
