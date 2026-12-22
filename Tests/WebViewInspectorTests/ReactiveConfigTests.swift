//
//  ReactiveConfigTests.swift
//  WebViewInspectorTests
//
//  Unit tests for v2.0.0 reactive runtime config updates (copyWith, updateConfig,
//  setTheme, setLocalizations, configPublisher), log trimming, thread safety,
//  and URL fragment normalization.
//

import Combine
import XCTest
@testable import WebViewInspector

final class ReactiveConfigTests: XCTestCase {

    private var cancellables: Set<AnyCancellable> = []

    override func tearDown() {
        cancellables.removeAll()
        WebViewInspector.dispose()
        super.tearDown()
    }

    func test_configCopyWithPreservesUnspecifiedFields() {
        let base = WebViewInspectorConfig(
            maxConsoleLogCount: 250,
            enableScriptHistory: false,
            maxScriptHistoryCount: 8,
            enableAutoResultLogging: false,
            enableBase64ScriptEncoding: true,
            enableUnicodeQuoteNormalization: false,
            debugMode: true,
            enableNetworkMonitoring: true,
            maxNetworkLogCount: 50,
            slowRequestThreshold: 2.5,
            localizations: .korean,
            theme: .light
        )

        let updated = base.copyWith(localizations: .japanese, theme: .dark)

        XCTAssertEqual(updated.maxConsoleLogCount, 250)
        XCTAssertFalse(updated.enableScriptHistory)
        XCTAssertEqual(updated.maxScriptHistoryCount, 8)
        XCTAssertFalse(updated.enableAutoResultLogging)
        XCTAssertTrue(updated.enableBase64ScriptEncoding)
        XCTAssertFalse(updated.enableUnicodeQuoteNormalization)
        XCTAssertTrue(updated.debugMode)
        XCTAssertTrue(updated.enableNetworkMonitoring)
        XCTAssertEqual(updated.maxNetworkLogCount, 50)
        XCTAssertEqual(updated.slowRequestThreshold, 2.5)
        XCTAssertEqual(updated.localizations, .japanese)
        XCTAssertEqual(updated.theme.borderRadius, WebViewInspectorTheme.dark.borderRadius)
    }

    func test_updateConfigEmitsPublisherPreservesStateAndTrimsLogs() {
        let impl = WebViewInspectorImpl()
        impl.initialize(config: WebViewInspectorConfig(
            maxConsoleLogCount: 10,
            maxNetworkLogCount: 10,
            localizations: .english,
            theme: .dark
        ))

        let dummyWebView = NSObject()
        impl.registerWebView("main", webView: dummyWebView, url: "https://example.com")

        for idx in 1...6 {
            impl.addConsoleLog("main", message: WebViewInspectorConsoleMessage(webViewId: "main", level: .log, message: "msg-\(idx)"))
            impl.addNetworkLog(WebViewInspectorNetworkLog(webViewId: "main", method: "GET", url: "https://example.com/\(idx)"))
        }

        var receivedConfigs: [WebViewInspectorConfig] = []
        impl.configPublisher
            .dropFirst()
            .sink { receivedConfigs.append($0) }
            .store(in: &cancellables)

        impl.updateConfig(impl.config.copyWith(
            maxConsoleLogCount: 3,
            maxScriptHistoryCount: 25,
            maxNetworkLogCount: 2,
            localizations: .korean,
            theme: .light
        ))

        XCTAssertEqual(receivedConfigs.count, 1)
        XCTAssertEqual(receivedConfigs.first?.localizations, .korean)
        XCTAssertEqual(impl.getRegisteredWebViews().count, 1)
        XCTAssertEqual(impl.getConsoleLogs().count, 3)
        XCTAssertEqual(impl.getNetworkLogs().count, 2)
        XCTAssertEqual(impl.scriptHistoryManager.maxHistoryCount, 25)
        impl.dispose()
    }

    func test_facadeSetThemeAndSetLocalizationsPreserveLogs() {
        WebViewInspector.initializeDevelopment(localizations: .english, theme: .dark)
        WebViewInspector.addCustomConsoleLog("main", level: .info, message: "preserved")

        WebViewInspector.setLocalizations(.korean)
        WebViewInspector.setTheme(.light)

        XCTAssertEqual(WebViewInspector.instance.config.localizations, .korean)
        XCTAssertEqual(WebViewInspector.getConsoleLogs().count, 1)
        XCTAssertEqual(WebViewInspector.getConsoleLogs().first?.message, "preserved")
    }

    func test_urlWithoutFragmentNormalization() {
        XCTAssertEqual(
            WebViewInspectorImpl.urlWithoutFragment("https://example.com/page#section-1"),
            "https://example.com/page"
        )
        XCTAssertEqual(
            WebViewInspectorImpl.urlWithoutFragment("https://example.com/page#section-2"),
            "https://example.com/page"
        )
        XCTAssertNotEqual(
            WebViewInspectorImpl.urlWithoutFragment("https://example.com/page-a"),
            WebViewInspectorImpl.urlWithoutFragment("https://example.com/page-b")
        )
        XCTAssertNil(WebViewInspectorImpl.urlWithoutFragment(nil))
        XCTAssertNil(WebViewInspectorImpl.urlWithoutFragment(""))
    }

    func test_concurrentStateAccessRemainsRaceFree() async {
        let impl = WebViewInspectorImpl()
        impl.initialize(config: WebViewInspectorConfig(maxConsoleLogCount: 100, maxNetworkLogCount: 100))

        await withTaskGroup(of: Void.self) { group in
            for i in 0..<25 {
                group.addTask {
                    impl.addConsoleLog("w1", message: WebViewInspectorConsoleMessage(webViewId: "w1", level: .log, message: "c-\(i)"))
                }
                group.addTask {
                    impl.addNetworkLog(WebViewInspectorNetworkLog(webViewId: "w1", method: "GET", url: "https://ex.com/\(i)"))
                }
                group.addTask {
                    _ = impl.getConsoleLogs()
                    _ = impl.getNetworkLogs()
                }
            }
        }

        XCTAssertEqual(impl.getConsoleLogs().count, 25)
        XCTAssertEqual(impl.getNetworkLogs().count, 25)
        impl.dispose()
    }
}
