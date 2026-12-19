import XCTest
@testable import ScoutCore

final class BrowserAddressSuggestionTests: XCTestCase {
    func testSiteScopeUsesOnlyHostLabels() {
        let now = Date()
        let history = ["notexample.com", "example.com.evil.org", "jobs.example.com", "example.com"]
            .map { BrowserHistoryEntry(url: "https://\($0)/example.com/engineer", visited: now) }
        func results(_ query: String) -> Set<String> {
            Set(browserAddressSuggestions(query: query, bookmarks: [], history: history, now: now).map(\.url))
        }
        XCTAssertEqual(results("engineer SITE:Example.com"), Set(history.suffix(2).map(\.url)))
        XCTAssertEqual(results("site:jobs.example.com"), [history[2].url])
        XCTAssertTrue(results("site:").isEmpty)
        XCTAssertTrue(results("site:example.com designer").isEmpty)
    }

    func testJobSlugPhraseRanksAboveScatteredWords() {
        let now = Date()
        let phrase = BrowserHistoryEntry(url: "https://example.com/jobs/customer-support", visited: now.addingTimeInterval(-60))
        let scattered = BrowserHistoryEntry(url: "https://example.org/customer/team/support", visited: now)
        let matches = browserAddressSuggestions(query: "customer support", bookmarks: [], history: [scattered, phrase], now: now)
        XCTAssertEqual(matches.map(\.url), [phrase.url, scattered.url])
    }

    func testDecodedPathPrefixRanksBeforeIncidentalSubstringAndSkipsDuplicateHistory() {
        let now = Date()
        let exact = BrowserHistoryEntry(url: "https://example.com/r%C3%A9sum%C3%A9", visited: now.addingTimeInterval(-100))
        let partial = BrowserHistoryEntry(url: "https://example.org/jobs/resume", visited: now)
        let matches = browserAddressSuggestions(query: "resume", bookmarks: [], history: [partial, exact, exact], now: now)
        XCTAssertEqual(matches.map(\.url), [exact.url, partial.url])
    }

    func testLargeHistoryKeepsOnlyTheBestUniqueRecentMatches() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let entries = (0..<2_000).flatMap { index -> [BrowserHistoryEntry] in
            let entry = BrowserHistoryEntry(
                url: "https://jobs-\(index).example/jobs/support",
                visited: now.addingTimeInterval(-Double(index) * 60)
            )
            return [entry, entry]
        }
        let suggestions = browserAddressSuggestions(query: "support", bookmarks: [], history: entries, limit: 5, now: now)
        XCTAssertEqual(suggestions.map(\.url), (0..<5).map { "https://jobs-\($0).example/jobs/support" })
    }

    func testKeyboardSelectionIsBounded() {
        XCTAssertNil(browserSuggestionSelection(current: nil, direction: 1, count: 0))
        XCTAssertEqual(browserSuggestionSelection(current: nil, direction: 1, count: 5), 0)
        XCTAssertEqual(browserSuggestionSelection(current: nil, direction: -1, count: 5), 4)
        XCTAssertEqual(browserSuggestionSelection(current: 4, direction: 1, count: 5), 4)
        XCTAssertEqual(browserSuggestionSelection(current: 0, direction: -1, count: 5), 0)
        XCTAssertEqual(browserSuggestionSelection(current: 2, direction: -1, count: 5), 1)
        XCTAssertEqual(browserSuggestionSelection(current: 8, direction: 1, count: 2), 0)
    }

    func testBookmarksFirstAndNoDuplicateAddresses() {
        let now = Date()
        let saved = BrowserBookmark(url: "https://careers.example.com/jobs", name: "Example careers")
        let recent = BrowserHistoryEntry(url: saved.url, visited: now)
        let other = BrowserHistoryEntry(url: "https://other.example.com/jobs", visited: now)
        let matches = browserAddressSuggestions(query: "example", bookmarks: [saved], history: [recent, other], now: now)
        XCTAssertEqual(matches.map(\.url), [saved.url, other.url])
        XCTAssertTrue(matches[0].isBookmark)
    }

    func testSensitiveExpiredAndMalformedURLsExcluded() {
        let now = Date()
        let history = [
            BrowserHistoryEntry(url: "https://example.com/login", visited: now),
            BrowserHistoryEntry(url: "https://example.com/jobs?token=secret", visited: now),
            BrowserHistoryEntry(url: "https://example.com/old", visited: now.addingTimeInterval(-91 * 86400)),
            BrowserHistoryEntry(url: "http://example.com/jobs", visited: now),
            BrowserHistoryEntry(url: "https://example.com/jobs", visited: now)
        ]
        XCTAssertEqual(browserAddressSuggestions(query: "", bookmarks: [], history: history, now: now).map(\.url),
                       ["https://example.com/jobs"])
        XCTAssertTrue(browserAddressSuggestions(query: "other", bookmarks: [], history: history, now: now).isEmpty)
        XCTAssertTrue(browserAddressSuggestions(query: "", bookmarks: [], history: history, limit: 0, now: now).isEmpty)
    }
}
