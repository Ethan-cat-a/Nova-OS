import XCTest
@testable import NovaOS

final class CaelvyrTests: XCTestCase {
    @MainActor
    func testContextOmitsCredentialsQueriesAndFragments() {
        let url = URL(string: "https://user:password@www.example.org/topics/blue-moon?token=secret#section")
        XCTAssertEqual(FlowDraggableTabButton.context(url: url, search: nil, sleeping: false), "example.org › blue moon")
    }

    @MainActor
    func testContextForRestoredTabs() {
        XCTAssertEqual(FlowDraggableTabButton.context(url: nil, search: "moon", sleeping: false), "Search · moon")
        XCTAssertEqual(FlowDraggableTabButton.context(url: URL(string: "https://example.org/"), search: nil, sleeping: true), "Asleep · example.org")
        XCTAssertEqual(FlowDraggableTabButton.context(url: nil, search: nil, sleeping: false), "Vaeltrio · Start page")
    }

    func testOnlyReviewedTextEntersUserMessage() throws {
        for excerpt in ["", "A quotation\nwith line breaks"] {
            let data = try CaelvyrClient.payload(question: "Explain", excerpt: excerpt)
            let body = try JSONDecoder().decode([String: [[String: String]]].self, from: data)
            XCTAssertEqual(Array(body.keys), ["messages"])
            let messages = try XCTUnwrap(body["messages"])
            XCTAssertEqual(messages.compactMap { $0["role"] }, ["system", "user"])
            XCTAssertEqual(messages.last?["content"], excerpt.isEmpty ? "Explain" : "Explain\n\nQuoted web excerpt:\n" + excerpt)
        }
    }
}
