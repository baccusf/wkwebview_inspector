//
//  WebViewExtensionTests.swift
//  WebViewInspectorTests
//

import WebKit
import XCTest
@testable import WebViewInspector

final class WebViewExtensionTests: XCTestCase {

    override func setUp() {
        super.setUp()
        WebViewInspector.dispose()
        WebViewInspector.initializeDevelopment()
    }

    override func tearDown() {
        super.tearDown()
        WebViewInspector.dispose()
    }

    @MainActor
    func test_registerInspector_generatesAutoIdsAndWeaklyTracksWebViews() {
        let wv1 = WKWebView()
        let wv2 = WKWebView()

        let id1 = wv1.registerInspector(url: "https://one.dev")
        let id2 = wv2.registerInspector(url: "https://two.dev")

        XCTAssertEqual(id1, "webview_1")
        XCTAssertEqual(id2, "webview_2")
        XCTAssertEqual(wv1.inspectorWebViewId, "webview_1")
        XCTAssertEqual(wv2.inspectorWebViewId, "webview_2")
        XCTAssertEqual(WebViewInspector.getRegisteredWebViews().count, 2)

        wv1.updateInspectorUrl(URL(string: "https://one.dev/updated"))
        let updated = WebViewInspector.getRegisteredWebViews().first { $0.id == "webview_1" }
        XCTAssertEqual(updated?.url, "https://one.dev/updated")

        wv1.logInspectorConsole(level: .warning, message: "from extension")
        XCTAssertEqual(WebViewInspector.getConsoleLogs().first?.webViewId, "webview_1")
        XCTAssertEqual(WebViewInspector.getConsoleLogs().first?.level, .warning)

        wv1.unregisterInspector()
        XCTAssertNil(wv1.inspectorWebViewId)
        XCTAssertEqual(WebViewInspector.getRegisteredWebViews().count, 1)

        wv2.unregisterInspector()
    }

    @MainActor
    func test_registerInspector_controlsObserveUrlAndStartTimeNetworkMonitoring() {
        let wv = WKWebView()
        let id = wv.registerInspector(
            id: "custom_wv",
            url: "https://start.dev",
            observeURL: true,
            enableNetworkMonitoring: true
        )

        XCTAssertEqual(id, "custom_wv")
        XCTAssertTrue(WebViewInspector.isNetworkMonitoringEnabled(for: "custom_wv"))

        wv.unregisterInspector()
        XCTAssertFalse(WebViewInspector.isNetworkMonitoringEnabled(for: "custom_wv"))
    }
}
