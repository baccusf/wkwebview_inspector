//
//  WebViewInspectorTests.swift
//  WebViewInspectorTests
//
//  Comprehensive test suite for WebView Inspector
//

import XCTest
@testable import WebViewInspector

final class WebViewInspectorTests: XCTestCase {

    // MARK: - Configuration Tests

    func testDevelopmentConfiguration() {
        let config = WebViewInspectorConfig.development

        XCTAssertEqual(config.maxConsoleLogCount, 500)
        XCTAssertTrue(config.enableScriptHistory)
        XCTAssertTrue(config.enableAutoResultLogging)
        XCTAssertFalse(config.enableBase64ScriptEncoding)
        XCTAssertTrue(config.enableUnicodeQuoteNormalization)
        XCTAssertTrue(config.debugMode)
    }

    func testProductionConfiguration() {
        let config = WebViewInspectorConfig.production

        XCTAssertEqual(config.maxConsoleLogCount, 100)
        XCTAssertFalse(config.enableScriptHistory)
        XCTAssertFalse(config.enableAutoResultLogging)
        XCTAssertTrue(config.enableBase64ScriptEncoding)
        XCTAssertTrue(config.enableUnicodeQuoteNormalization)
        XCTAssertFalse(config.debugMode)
    }

    func testCustomConfiguration() {
        let config = WebViewInspectorConfig(
            maxConsoleLogCount: 250,
            enableScriptHistory: true,
            enableAutoResultLogging: false,
            enableBase64ScriptEncoding: true,
            enableUnicodeQuoteNormalization: false,
            debugMode: true
        )

        XCTAssertEqual(config.maxConsoleLogCount, 250)
        XCTAssertTrue(config.enableScriptHistory)
        XCTAssertFalse(config.enableAutoResultLogging)
        XCTAssertTrue(config.enableBase64ScriptEncoding)
        XCTAssertFalse(config.enableUnicodeQuoteNormalization)
        XCTAssertTrue(config.debugMode)
    }

    // MARK: - Console Message Tests

    func testConsoleMessageCreation() {
        let timestamp = Date()
        let message = WebViewInspectorConsoleMessage(
            webViewId: "test",
            level: .log,
            message: "Test message",
            timestamp: timestamp
        )

        XCTAssertEqual(message.webViewId, "test")
        XCTAssertEqual(message.level, .log)
        XCTAssertEqual(message.message, "Test message")
        XCTAssertEqual(message.timestamp, timestamp)
    }

    func testConsoleMessageFormatting() {
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        let timestamp = dateFormatter.date(from: "2023-01-01 12:30:45")!

        let message = WebViewInspectorConsoleMessage(
            webViewId: "test",
            level: .warning,
            message: "Warning message",
            timestamp: timestamp
        )

        XCTAssertEqual(message.formattedTimestamp, "12:30:45")
        XCTAssertEqual(message.displayString, "[12:30:45] [test] [WARN] Warning message")
    }

    func testConsoleLevels() {
        XCTAssertEqual(WebViewInspectorConsoleLevel.log.displayText, "LOG")
        XCTAssertEqual(WebViewInspectorConsoleLevel.warning.displayText, "WARN")
        XCTAssertEqual(WebViewInspectorConsoleLevel.error.displayText, "ERROR")
        XCTAssertEqual(WebViewInspectorConsoleLevel.info.displayText, "INFO")
    }

    // MARK: - Script History Tests

    func testScriptHistoryCreation() {
        let script = "console.log('Hello World');"
        let timestamp = Date()
        let history = WebViewInspectorScriptHistory(
            script: script,
            usageCount: 1,
            timestamp: timestamp
        )

        XCTAssertEqual(history.script, script)
        XCTAssertEqual(history.usageCount, 1)
        XCTAssertEqual(history.timestamp, timestamp)
    }

    func testScriptHistoryTruncation() {
        let longScript = String(repeating: "a", count: 100)
        let history = WebViewInspectorScriptHistory(script: longScript)

        let truncated = history.truncatedScript()
        XCTAssertEqual(truncated.count, 53) // 50 characters + "..."
        XCTAssertTrue(truncated.hasSuffix("..."))
    }

    func testScriptHistoryTimeString() {
        let history = WebViewInspectorScriptHistory(script: "test")
        let timeString = history.timeAgoString

        // Should be "Just now" for a recently created history
        XCTAssertEqual(timeString, "Just now")
    }

    func testScriptHistoryManager() {
        let manager = WebViewInspectorScriptHistoryManager()

        // Clear any existing history
        manager.clearHistory()

        // Add scripts
        manager.addScript("console.log('First');")
        manager.addScript("console.log('Second');")
        manager.addScript("console.log('First');") // Duplicate to test usage count

        let history = manager.getHistory()

        XCTAssertEqual(history.count, 2)

        // First script should have usage count of 2
        let firstScript = history.first { $0.script == "console.log('First');" }
        XCTAssertNotNil(firstScript)
        XCTAssertEqual(firstScript?.usageCount, 2)

        // Test search
        let searchResults = manager.searchScripts("First")
        XCTAssertEqual(searchResults.count, 1)
        XCTAssertEqual(searchResults.first?.script, "console.log('First');")

        // Test removal
        manager.removeScript("console.log('First');")
        let historyAfterRemoval = manager.getHistory()
        XCTAssertEqual(historyAfterRemoval.count, 1)
        XCTAssertEqual(historyAfterRemoval.first?.script, "console.log('Second');")

        // Clean up
        manager.clearHistory()
    }

    func testScriptHistoryController() {
        let controller = WebViewInspectorScriptHistoryController()

        // Clear any existing history
        controller.clearHistory()

        // Add scripts
        controller.addScript("console.log('Test');")
        let formattedHistory = controller.getFormattedHistory()

        XCTAssertEqual(formattedHistory.count, 1)
        XCTAssertTrue(formattedHistory.first?.display.contains("console.log('Test');") == true)
        XCTAssertEqual(formattedHistory.first?.script, "console.log('Test');")

        // Clean up
        controller.clearHistory()
    }

    // MARK: - Size Mode Tests

    func testSizeModeSizes() {
        let screenWidth: CGFloat = 375
        let maximizedSize = CGSize(width: 350, height: 600)

        let minimalSize = WebViewInspectorSizeMode.minimal.getSize(
            maximizedSize: maximizedSize,
            screenWidth: screenWidth
        )
        XCTAssertEqual(minimalSize, CGSize(width: 350, height: 50))

        let mediumSize = WebViewInspectorSizeMode.medium.getSize(
            maximizedSize: maximizedSize,
            screenWidth: screenWidth
        )
        XCTAssertEqual(mediumSize, CGSize(width: 350, height: 400))

        let maximizedSizeResult = WebViewInspectorSizeMode.maximized.getSize(
            maximizedSize: maximizedSize,
            screenWidth: screenWidth
        )
        XCTAssertEqual(maximizedSizeResult, maximizedSize)
    }

    // MARK: - WebView Instance Tests

    func testWebViewInstanceCreation() {
        let mockWebView = NSObject() // Using NSObject as mock WebView
        let instance = WebViewInspectorInstance(
            id: "test",
            webView: mockWebView,
            url: "https://example.com",
            isActive: true
        )

        XCTAssertEqual(instance.id, "test")
        XCTAssertEqual(instance.url, "https://example.com")
        XCTAssertTrue(instance.isActive)
        XCTAssertNotNil(instance.webView)
    }

    // MARK: - Constants Tests

    func testConstants() {
        XCTAssertEqual(WebViewInspectorConstants.defaultWidgetWidth, 350)
        XCTAssertEqual(WebViewInspectorConstants.defaultWidgetHeight, 400)
        XCTAssertEqual(WebViewInspectorConstants.minimalWidgetWidth, 44)
        XCTAssertEqual(WebViewInspectorConstants.minimalWidgetHeight, 50)
        XCTAssertEqual(WebViewInspectorConstants.headerHeight, 50)
        XCTAssertEqual(WebViewInspectorConstants.defaultPadding, 8)
        XCTAssertEqual(WebViewInspectorConstants.scriptInputMinHeight, 32)
        XCTAssertEqual(WebViewInspectorConstants.scriptInputMaxHeight, 200)
        XCTAssertEqual(WebViewInspectorConstants.animationDuration, 0.3)
        XCTAssertEqual(WebViewInspectorConstants.maxHistoryCount, 100)
        XCTAssertEqual(WebViewInspectorConstants.defaultConsoleLogLimit, 1000)
        XCTAssertEqual(WebViewInspectorConstants.defaultFontSize, 12)
        XCTAssertEqual(WebViewInspectorConstants.smallFontSize, 10)
        XCTAssertEqual(WebViewInspectorConstants.verySmallFontSize, 9)
    }

    #if canImport(UIKit)
    func testUIColors() {
        // Test that colors are defined and accessible
        XCTAssertNotNil(WebViewInspectorColors.background)
        XCTAssertNotNil(WebViewInspectorColors.headerBackground)
        XCTAssertNotNil(WebViewInspectorColors.consoleLog)
        XCTAssertNotNil(WebViewInspectorColors.consoleWarning)
        XCTAssertNotNil(WebViewInspectorColors.consoleError)
        XCTAssertNotNil(WebViewInspectorColors.text)
        XCTAssertNotNil(WebViewInspectorColors.buttonBackground)
        XCTAssertNotNil(WebViewInspectorColors.inputBackground)
        XCTAssertNotNil(WebViewInspectorColors.inputText)
        XCTAssertNotNil(WebViewInspectorColors.separator)
        XCTAssertNotNil(WebViewInspectorColors.activeIndicator)
        XCTAssertNotNil(WebViewInspectorColors.inactiveIndicator)
    }
    #endif

    // MARK: - Implementation Tests

    func testWebViewInspectorImplementation() {
        let implementation = WebViewInspectorImpl()

        // Test initialization
        implementation.initialize(config: .development)

        // Test initial state
        XCTAssertFalse(implementation.isVisible)
        XCTAssertTrue(implementation.getRegisteredWebViews().isEmpty)
        XCTAssertTrue(implementation.getConsoleLogs().isEmpty)

        // Test WebView registration
        let mockWebView = NSObject()
        implementation.registerWebView("test", webView: mockWebView, url: "https://example.com")

        let registeredWebViews = implementation.getRegisteredWebViews()
        XCTAssertEqual(registeredWebViews.count, 1)
        XCTAssertEqual(registeredWebViews.first?.id, "test")
        XCTAssertEqual(registeredWebViews.first?.url, "https://example.com")

        // Test console log addition
        let consoleMessage = WebViewInspectorConsoleMessage(
            webViewId: "test",
            level: .log,
            message: "Test log",
            timestamp: Date()
        )
        implementation.addConsoleLog("test", message: consoleMessage)

        let consoleLogs = implementation.getConsoleLogs()
        XCTAssertEqual(consoleLogs.count, 1)
        XCTAssertEqual(consoleLogs.first?.message, "Test log")

        // Test console log clearing
        implementation.clearConsoleLogs()
        XCTAssertTrue(implementation.getConsoleLogs().isEmpty)

        // Test WebView unregistration
        implementation.unregisterWebView("test")
        XCTAssertTrue(implementation.getRegisteredWebViews().isEmpty)
    }

    // MARK: - Singleton API Tests

    func testSingletonAPIStaticMethods() {
        // Test that static methods don't crash (implementation testing would require WKWebView)
        let registeredWebViews = WebViewInspector.getRegisteredWebViews()
        XCTAssertNotNil(registeredWebViews)

        let consoleLogs = WebViewInspector.getConsoleLogs()
        XCTAssertNotNil(consoleLogs)

        let scriptHistoryManager = WebViewInspector.getScriptHistoryManager()
        XCTAssertNotNil(scriptHistoryManager)

        let scriptHistoryController = WebViewInspector.getScriptHistoryController()
        XCTAssertNotNil(scriptHistoryController)
    }

    // MARK: - Error Tests

    func testErrorTypes() {
        let noActiveWebViewError = WebViewInspectorError.noActiveWebView
        XCTAssertEqual(noActiveWebViewError.errorDescription, "No active WebView available for script execution")

        let scriptFailedError = WebViewInspectorError.scriptExecutionFailed("Test error")
        XCTAssertEqual(scriptFailedError.errorDescription, "Script execution failed: Test error")

        let invalidConfigError = WebViewInspectorError.invalidConfiguration
        XCTAssertEqual(invalidConfigError.errorDescription, "Invalid inspector configuration")
    }
}
