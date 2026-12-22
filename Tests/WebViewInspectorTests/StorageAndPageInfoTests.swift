//
//  StorageAndPageInfoTests.swift
//  WebViewInspectorTests
//

import XCTest
@testable import WebViewInspector

final class StorageAndPageInfoTests: XCTestCase {

    func test_pageInfoUrlNormalization() {
        XCTAssertEqual(WebViewInspectorPageInfoService.normalizeUrl("apple.com"), "https://apple.com")
        XCTAssertEqual(WebViewInspectorPageInfoService.normalizeUrl("  https://swift.org  "), "https://swift.org")
        XCTAssertEqual(WebViewInspectorPageInfoService.normalizeUrl("http://localhost:3000"), "http://localhost:3000")
        XCTAssertEqual(WebViewInspectorPageInfoService.normalizeUrl("about:blank"), "about:blank")
        XCTAssertEqual(WebViewInspectorPageInfoService.normalizeUrl("   "), "")
    }

    func test_pageInfoDecodingAndFormatting() {
        let json = """
        {"title":"Demo","url":"https://example.com","readyState":"complete","viewportWidth":390,"viewportHeight":844,"devicePixelRatio":3.0,"domNodeCount":128,"userAgent":"WKWebView","loadTimeMs":245}
        """
        let info = WebViewInspectorPageInfoService.decodePageInfo(json)
        XCTAssertFalse(info.hasError)
        XCTAssertEqual(info.title, "Demo")
        XCTAssertEqual(info.url, "https://example.com")
        XCTAssertEqual(info.readyState, "complete")
        XCTAssertEqual(info.formattedViewport, "390 × 844 @ 3.0x")
        XCTAssertEqual(info.formattedLoadTime, "245 ms")
        XCTAssertEqual(info.domNodeCount, 128)
    }

    func test_cookieHostMatching() {
        XCTAssertTrue(WebViewInspectorStorageService.cookieMatchesHost(cookieDomain: ".example.com", host: "api.example.com"))
        XCTAssertTrue(WebViewInspectorStorageService.cookieMatchesHost(cookieDomain: "example.com", host: "example.com"))
        XCTAssertFalse(WebViewInspectorStorageService.cookieMatchesHost(cookieDomain: "example.com", host: "notexample.com"))
        XCTAssertFalse(WebViewInspectorStorageService.cookieMatchesHost(cookieDomain: "other.org", host: "example.com"))
    }

    func test_storageResultDecodingAndScriptBuilders() {
        let payload = """
        {"ok":true,"items":[{"key":"token","value":"abc"},{"key":"theme","value":"dark"}]}
        """
        let decoded = WebViewInspectorStorageService.decodeFetchResult(payload)
        XCTAssertFalse(decoded.hasError)
        XCTAssertEqual(decoded.entries.count, 2)
        XCTAssertEqual(decoded.entries.first?.key, "token")

        let errorPayload = "{\"ok\":false,\"error\":\"SecurityError\"}"
        let errResult = WebViewInspectorStorageService.decodeFetchResult(errorPayload)
        XCTAssertTrue(errResult.hasError)
        XCTAssertEqual(errResult.error, "SecurityError")

        let setScript = WebViewInspectorStorageService.buildSetWebStorageScript(
            objectName: "localStorage",
            key: "k'\"1",
            value: "val\n2"
        )
        XCTAssertTrue(setScript.contains("window.localStorage.setItem"))
    }
}
