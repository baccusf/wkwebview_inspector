//
//  SafetyAndConfigTests.swift
//  WebViewInspectorTests
//

import Combine
import WebKit
import XCTest
@testable import WebViewInspector

final class SafetyAndConfigTests: XCTestCase {

    override func tearDown() {
        super.tearDown()
        WebViewInspector.dispose()
    }

    func test_uninitializedStaticMethods_areSafeNoOps() {
        WebViewInspector.dispose()
        XCTAssertFalse(WebViewInspector.isInitialized)
        XCTAssertFalse(WebViewInspector.isVisible)
        XCTAssertFalse(WebViewInspector.isEnabled)
        XCTAssertFalse(WebViewInspector.isNetworkAutoStartEnabled)

        WebViewInspector.show()
        WebViewInspector.hide()
        WebViewInspector.toggle()
        WebViewInspector.enable()
        WebViewInspector.disable()
        WebViewInspector.setNetworkAutoStart(true)
        WebViewInspector.addCustomConsoleLog("main", level: .log, message: "ignored")
        WebViewInspector.clearConsoleLogs()
        WebViewInspector.clearNetworkLogs()

        XCTAssertTrue(WebViewInspector.getRegisteredWebViews().isEmpty)
        XCTAssertTrue(WebViewInspector.getConsoleLogs().isEmpty)
        XCTAssertTrue(WebViewInspector.getNetworkLogs().isEmpty)
        XCTAssertFalse(WebViewInspector.isNetworkMonitoringEnabled(for: "main"))
    }

    func test_batchConsoleLogs_emitsOnceAndPreservesOrder() {
        let impl = WebViewInspectorImpl()
        impl.initialize(config: WebViewInspectorConfig(maxConsoleLogCount: 5))

        var emissionCount = 0
        var lastBatch: [WebViewInspectorConsoleMessage] = []
        let cancellable = impl.consoleLogsPublisher.dropFirst().sink { logs in
            emissionCount += 1
            lastBatch = logs
        }

        let batch = (1...7).map { i in
            WebViewInspectorConsoleMessage(webViewId: "main", level: .log, message: "msg \(i)")
        }
        impl.addConsoleLogs("main", messages: batch)

        XCTAssertEqual(emissionCount, 1)
        XCTAssertEqual(lastBatch.count, 5)
        XCTAssertEqual(lastBatch.first?.message, "msg 7")
        XCTAssertEqual(lastBatch.last?.message, "msg 3")
        cancellable.cancel()
    }

    func test_weakWebViewReference_prunesDeallocatedInstances() {
        let impl = WebViewInspectorImpl()
        impl.initialize(config: .development)

        autoreleasepool {
            let ephemeral = NSObject()
            impl.registerWebView("temp", webView: ephemeral, url: "https://example.com")
            XCTAssertEqual(impl.getRegisteredWebViews().count, 1)
        }

        XCTAssertTrue(impl.getRegisteredWebViews().isEmpty)
    }

    func test_startTimeNetworkMonitoring_parameterControl() {
        let impl = WebViewInspectorImpl()
        // Global enableNetworkMonitoring = false (opt-in default)
        impl.initialize(config: WebViewInspectorConfig(enableNetworkMonitoring: false))
        XCTAssertFalse(impl.isNetworkAutoStartEnabled)

        let wv1 = NSObject()
        let wv2 = NSObject()

        // wv1 follows default (off), wv2 explicitly starts collecting from registration even before overlay is shown
        impl.registerWebView("wv1", webView: wv1, url: "https://a.com")
        impl.registerWebView("wv2", webView: wv2, url: "https://b.com", enableNetworkMonitoring: true)

        XCTAssertFalse(impl.isVisible)
        XCTAssertFalse(impl.isNetworkMonitoringEnabled(for: "wv1"))
        XCTAssertTrue(impl.isNetworkMonitoringEnabled(for: "wv2"))

        // Global enableNetworkMonitoring = true collects for all new WebViews unless explicitly overridden to false
        let impl2 = WebViewInspectorImpl()
        impl2.initialize(config: WebViewInspectorConfig(enableNetworkMonitoring: true))
        XCTAssertTrue(impl2.isNetworkAutoStartEnabled)

        let wv3 = NSObject()
        let wv4 = NSObject()
        impl2.registerWebView("wv3", webView: wv3, url: "https://c.com")
        impl2.registerWebView("wv4", webView: wv4, url: "https://d.com", enableNetworkMonitoring: false)

        XCTAssertTrue(impl2.isNetworkMonitoringEnabled(for: "wv3"))
        XCTAssertFalse(impl2.isNetworkMonitoringEnabled(for: "wv4"))
    }

    @MainActor
    func test_prepareConfiguration_armsDocumentStartConsoleAndNetworkHooks() {
        WebViewInspector.initializeDevelopment(enableNetworkMonitoring: false)
        let config = WKWebViewConfiguration()
        // Explicitly enable network capture at WKWebViewConfiguration creation (0ms capture)
        WebViewInspector.prepare(config, webViewId: "early", enableNetworkMonitoring: true)

        let scripts = config.userContentController.userScripts
        XCTAssertEqual(scripts.count, 2)
        XCTAssertTrue(scripts.allSatisfy { $0.injectionTime == .atDocumentStart })
        XCTAssertTrue(scripts.contains { $0.source.contains(WebViewInspectorNetworkService.userScriptMarker) })
        XCTAssertTrue(WebViewInspector.isNetworkMonitoringEnabled(for: "early"))
    }

    func test_dispose_isIdempotent() {
        let impl = WebViewInspectorImpl()
        impl.initialize(config: .development)
        let wv = NSObject()
        impl.registerWebView("main", webView: wv, url: "https://example.com")

        impl.dispose()
        impl.dispose()

        XCTAssertFalse(impl.isEnabled)
        XCTAssertFalse(impl.isVisible)
        XCTAssertTrue(impl.getRegisteredWebViews().isEmpty)
    }

    func test_scriptHistory_respectsMaxHistoryCount() {
        let suiteName = "WebViewInspectorTests.History.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let manager = WebViewInspectorScriptHistoryManager(
            maxHistoryCount: 3,
            includeDefaultSnippets: false,
            persistToUserDefaults: true,
            userDefaults: defaults
        )
        manager.addScript("s1")
        manager.addScript("s2")
        manager.addScript("s3")
        manager.addScript("s4")

        XCTAssertEqual(manager.getHistory().count, 3)
    }
}
