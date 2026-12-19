import XCTest
@testable import ScoutCore

final class ReviewedFormContactTests: XCTestCase {
    func testContactValuesAreScopedToSavedDetails() {
        XCTAssertEqual(ReviewedForm.contactValues([
            "name": "Ada Byron Lovelace", "email": "ada@example.test", "phone": "  ",
            "pitch": "Draft for a different job", "password": "Do not fill"
        ]), [
            "name": "Ada Byron Lovelace", "first_name": "Ada", "last_name": "Byron Lovelace",
            "email": "ada@example.test"
        ])
        XCTAssertEqual(ReviewedForm.contactValues(["name": "Ada"])["last_name"], nil)
        XCTAssertTrue(ReviewedForm.contactValues(["name": " "]).isEmpty)
    }
}

#if os(macOS) && canImport(WebKit)
import WebKit

private final class ReviewedFormTestNavigation: NSObject, WKNavigationDelegate {
    let didLoad: XCTestExpectation

    init(_ didLoad: XCTestExpectation) {
        self.didLoad = didLoad
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        didLoad.fulfill()
    }
}

final class ReviewedFormWebKitTests: XCTestCase {
    @MainActor
    func testPreviewWritesOnlyReviewedUnchangedFieldsAndDoesNotSubmit() async throws {
        let web = WKWebView(frame: CGRect(x: 0, y: 0, width: 800, height: 600))
        let loaded = expectation(description: "Load synthetic job application form")
        let navigation = ReviewedFormTestNavigation(loaded)
        web.navigationDelegate = navigation
        defer { web.navigationDelegate = nil }
        web.loadHTMLString("""
        <form onsubmit="document.body.dataset.submitted='yes'; return false">
          <input id="first" name="firstname">
          <label for="email">E-mail address</label><input id="email" type="email">
          <input id="last" autocomplete="family-name">
          <input id="existing" autocomplete="tel" value="Keep">
          <input id="sensitive" aria-label="Reference email" type="email">
        </form>
        """, baseURL: nil)
        await fulfillment(of: [loaded], timeout: 12)
        let values = #"{"first_name":"Ada","last_name":"Lovelace","email":"ada@example.test","phone":"5551234"}"#
        let previewResult = try await evaluate(ReviewedForm.script(values: values), in: web)
        let preview = try XCTUnwrap(previewResult as? [[String: String]])
        XCTAssertEqual(preview.compactMap { $0["value"] }, ["Ada", "ada@example.test", "Lovelace"])
        let before = try await evaluate("document.querySelector('#first').value", in: web)
        XCTAssertEqual(before as? String, "")
        _ = try await evaluate("""
        (() => {
          const e = document.querySelector('#last');
          e.replaceWith(e.cloneNode());
          return true;
        })()
        """, in: web)
        let plan = try JSONEncoder().encode(preview.filter { $0["value"] != "ada@example.test" })
        let result = try await evaluate(ReviewedForm.script(values: values, plan: String(decoding: plan, as: UTF8.self)), in: web)
        XCTAssertEqual(result as? [String: Int], ["filled": 1, "skipped": 1, "total": 2])
        let after = try await evaluate("""
        ['first','email','last','existing','sensitive'].map(id => document.getElementById(id).value)
          .concat(document.body.dataset.submitted || 'no')
        """, in: web)
        XCTAssertEqual(after as? [String], ["Ada", "", "", "Keep", "", "no"])
    }

    @MainActor
    private func evaluate(_ javascript: String, in web: WKWebView) async throws -> Any {
        try await withCheckedThrowingContinuation { continuation in
            web.evaluateJavaScript(javascript, in: nil, in: .defaultClient) {
                continuation.resume(with: $0)
            }
        }
    }
}
#endif
