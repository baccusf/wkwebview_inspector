//
//  NetworkMonitorTests.swift
//  WebViewInspectorTests
//

import WebKit
import XCTest
@testable import WebViewInspector

final class NetworkMonitorTests: XCTestCase {

    func test_networkLogStatusAndSlowChecks() {
        let ok = WebViewInspectorNetworkLog(
            webViewId: "main",
            method: "get",
            url: "https://api.example.com/v1/items?page=1",
            statusCode: 200,
            durationMs: 120
        )
        XCTAssertEqual(ok.method, "GET")
        XCTAssertTrue(ok.isSuccess)
        XCTAssertFalse(ok.isError)
        XCTAssertFalse(ok.isSlow(threshold: 3.0))
        XCTAssertEqual(ok.displayUrl, "api.example.com/v1/items?page=1")

        let slowErr = WebViewInspectorNetworkLog(
            webViewId: "main",
            method: "POST",
            url: "https://api.example.com/v1/orders",
            statusCode: 500,
            durationMs: 3500
        )
        XCTAssertTrue(slowErr.isError)
        XCTAssertFalse(slowErr.isSuccess)
        XCTAssertTrue(slowErr.isSlow(threshold: 3.0))
    }

    func test_toCurlCommand_escapesPosixSingleQuotes() {
        let log = WebViewInspectorNetworkLog(
            webViewId: "main",
            method: "POST",
            url: "https://api.example.com/v1/users?q=o'reilly",
            requestHeaders: [
                "Authorization": "Bearer tok'en",
                "Content-Type": "application/json"
            ],
            requestBody: "{\"name\":\"O'Brien\"}"
        )

        let curl = log.toCurlCommand()
        XCTAssertTrue(curl.hasPrefix("curl -X POST 'https://api.example.com/v1/users?q=o'\\''reilly'"))
        XCTAssertTrue(curl.contains("-H 'Authorization: Bearer tok'\\''en'"))
        XCTAssertTrue(curl.contains("-H 'Content-Type: application/json'"))
        XCTAssertTrue(curl.contains("--data-raw '{\"name\":\"O'\\''Brien\"}'"))
    }

    func test_fromJsPayload_parsesAllFields() {
        let payload: [String: Any] = [
            "id": "req_1",
            "type": "xhr",
            "method": "patch",
            "url": "https://example.com/profile",
            "status": 204,
            "statusText": "No Content",
            "durationMs": 85,
            "requestHeaders": ["X-Test": "1"],
            "responseHeaders": ["Server": "nginx"],
            "timestamp": 1_700_000_000_000
        ]
        let log = WebViewInspectorNetworkLog.fromJsPayload(webViewId: "tab1", payload: payload)
        XCTAssertEqual(log.id, "req_1")
        XCTAssertEqual(log.webViewId, "tab1")
        XCTAssertEqual(log.type, "xhr")
        XCTAssertEqual(log.method, "PATCH")
        XCTAssertEqual(log.statusCode, 204)
        XCTAssertEqual(log.durationMs, 85)
        XCTAssertEqual(log.requestHeaders["X-Test"], "1")
        XCTAssertEqual(log.responseHeaders["Server"], "nginx")
    }

    @MainActor
    func test_removeInspectorUserScripts_preservesHostScripts() {
        let controller = WKUserContentController()
        let hostScript = WKUserScript(source: "window.hostFlag = true;", injectionTime: .atDocumentStart, forMainFrameOnly: true)
        controller.addUserScript(hostScript)

        let inspectorScript = WKUserScript(
            source: WebViewInspectorNetworkService.buildHookScript(),
            injectionTime: .atDocumentStart,
            forMainFrameOnly: false
        )
        controller.addUserScript(inspectorScript)
        XCTAssertEqual(controller.userScripts.count, 2)

        WebViewInspectorNetworkService.removeInspectorUserScripts(from: controller)
        XCTAssertEqual(controller.userScripts.count, 1)
        XCTAssertEqual(controller.userScripts.first?.source, "window.hostFlag = true;")
    }

    func test_stopPreservesLogsAndAutoStartToggleWorks() async {
        let impl = WebViewInspectorImpl()
        impl.initialize(config: WebViewInspectorConfig(enableNetworkMonitoring: false))
        let mockWV = NSObject()
        impl.registerWebView("main", webView: mockWV, url: "https://example.com")

        let enabled = await impl.enableNetworkMonitoring(for: "main")
        XCTAssertTrue(enabled)
        XCTAssertTrue(impl.isNetworkMonitoringEnabled(for: "main"))

        impl.addNetworkLog(WebViewInspectorNetworkLog(webViewId: "main", method: "GET", url: "https://example.com/api", statusCode: 200))
        XCTAssertEqual(impl.getNetworkLogs().count, 1)

        // Stop monitoring must preserve previously captured logs
        let disabled = await impl.disableNetworkMonitoring(for: "main")
        XCTAssertTrue(disabled)
        XCTAssertFalse(impl.isNetworkMonitoringEnabled(for: "main"))
        XCTAssertEqual(impl.getNetworkLogs().count, 1)

        // Auto-start runtime toggle
        impl.setNetworkAutoStart(true)
        XCTAssertTrue(impl.isNetworkAutoStartEnabled)
        let mockWV2 = NSObject()
        impl.registerWebView("second", webView: mockWV2, url: "https://example.com/2")
        XCTAssertTrue(impl.isNetworkMonitoringEnabled(for: "second"))
    }
}
