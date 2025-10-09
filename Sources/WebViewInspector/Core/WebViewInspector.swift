//
//  WebViewInspector.swift
//  WebViewInspector
//
//  Main singleton API class for WebView Inspector
//

import Foundation
import WebKit

// MARK: - WebView Inspector Singleton

/// Main singleton class for WebView Inspector functionality
public final class WebViewInspector {

    // MARK: - Singleton

    /// Shared instance of WebView Inspector
    public static let shared = WebViewInspector()

    // MARK: - Properties

    private let implementation = WebViewInspectorImpl()

    /// Current inspector delegate
    public weak var delegate: WebViewInspectorDelegate? {
        get { implementation.delegate }
        set { implementation.delegate = newValue }
    }

    /// Check if inspector is currently visible
    public static var isVisible: Bool {
        return shared.implementation.isVisible
    }

    // MARK: - Initialization

    private init() {}

    // MARK: - Configuration Methods

    /// Initialize inspector with development configuration
    /// - Parameters:
    ///   - maxConsoleLogCount: Maximum number of console logs to keep (default: 500)
    ///   - enableScriptHistory: Enable script history tracking (default: true)
    ///   - debugMode: Enable debug logging (default: true)
    public static func initializeDevelopment(
        maxConsoleLogCount: Int = 500,
        enableScriptHistory: Bool = true,
        debugMode: Bool = true
    ) {
        let config = WebViewInspectorConfig(
            maxConsoleLogCount: maxConsoleLogCount,
            enableScriptHistory: enableScriptHistory,
            enableAutoResultLogging: true,
            enableBase64ScriptEncoding: false,
            enableUnicodeQuoteNormalization: true,
            debugMode: debugMode
        )
        shared.implementation.initialize(config: config)
    }

    /// Initialize inspector with production configuration
    /// - Parameters:
    ///   - maxConsoleLogCount: Maximum number of console logs to keep (default: 100)
    ///   - enableAutoResultLogging: Enable automatic result logging (default: false)
    public static func initializeProduction(
        maxConsoleLogCount: Int = 100,
        enableAutoResultLogging: Bool = false
    ) {
        let config = WebViewInspectorConfig(
            maxConsoleLogCount: maxConsoleLogCount,
            enableScriptHistory: false,
            enableAutoResultLogging: enableAutoResultLogging,
            enableBase64ScriptEncoding: true,
            enableUnicodeQuoteNormalization: true,
            debugMode: false
        )
        shared.implementation.initialize(config: config)
    }

    /// Initialize inspector with custom configuration
    /// - Parameter config: Custom configuration for the inspector
    public static func initialize(config: WebViewInspectorConfig) {
        shared.implementation.initialize(config: config)
    }

    // MARK: - WebView Management Methods

    /// Register a WebView with the inspector
    /// - Parameters:
    ///   - id: Unique identifier for the WebView
    ///   - webView: The WKWebView instance to register
    ///   - url: Current URL of the WebView (optional)
    public static func registerWebView(_ id: String, webView: WKWebView, url: String? = nil) {
        shared.implementation.registerWebView(id, webView: webView, url: url)
    }

    /// Unregister a WebView from the inspector
    /// - Parameter id: Identifier of the WebView to unregister
    public static func unregisterWebView(_ id: String) {
        shared.implementation.unregisterWebView(id)
    }

    /// Update the URL of a registered WebView
    /// - Parameters:
    ///   - id: Identifier of the WebView
    ///   - url: New URL for the WebView
    public static func updateWebViewUrl(_ id: String, url: String?) {
        shared.implementation.updateWebViewUrl(id, url: url)
    }

    /// Set the active WebView for script execution
    /// - Parameter id: Identifier of the WebView to set as active
    public static func setActiveWebView(_ id: String) {
        shared.implementation.setActiveWebView(id)
    }

    /// Get list of all registered WebViews
    /// - Returns: Array of WebView instances
    public static func getRegisteredWebViews() -> [WebViewInspectorInstance] {
        return shared.implementation.getRegisteredWebViews()
    }

    // MARK: - Inspector Control Methods

    /// Show the inspector overlay
    public static func show() {
        shared.implementation.show()
    }

    /// Hide the inspector overlay
    public static func hide() {
        shared.implementation.hide()
    }

    /// Toggle inspector visibility
    public static func toggle() {
        shared.implementation.toggle()
    }

    // MARK: - Console Management Methods

    /// Add a custom console message to the inspector
    /// - Parameters:
    ///   - webViewId: Identifier of the WebView
    ///   - message: Console message to add
    public static func addConsoleLog(_ webViewId: String, message: WebViewInspectorConsoleMessage) {
        shared.implementation.addConsoleLog(webViewId, message: message)
    }

    /// Add a custom console message with specified level
    /// - Parameters:
    ///   - webViewId: Identifier of the WebView
    ///   - level: Console message level
    ///   - message: Message text
    ///   - timestamp: Message timestamp (default: current time)
    public static func addCustomConsoleLog(
        _ webViewId: String,
        level: WebViewInspectorConsoleLevel,
        message: String,
        timestamp: Date = Date()
    ) {
        let consoleMessage = WebViewInspectorConsoleMessage(
            webViewId: webViewId,
            level: level,
            message: message,
            timestamp: timestamp
        )
        shared.implementation.addConsoleLog(webViewId, message: consoleMessage)
    }

    /// Clear all console logs
    public static func clearConsoleLogs() {
        shared.implementation.clearConsoleLogs()
    }

    /// Get current console logs
    /// - Returns: Array of console messages
    public static func getConsoleLogs() -> [WebViewInspectorConsoleMessage] {
        return shared.implementation.getConsoleLogs()
    }

    // MARK: - Script Execution Methods

    /// Execute JavaScript in the active WebView (async/await)
    /// - Parameter script: JavaScript code to execute
    /// - Returns: Result of script execution as string
    /// - Throws: WebViewInspectorError if execution fails
    public static func executeScript(_ script: String) async throws -> String? {
        return try await shared.implementation.executeScript(script)
    }

    /// Execute JavaScript in the active WebView (completion handler)
    /// - Parameters:
    ///   - script: JavaScript code to execute
    ///   - completion: Completion handler with result or error
    public static func executeScript(_ script: String, completion: @escaping (String?, Error?) -> Void) {
        shared.implementation.executeScript(script, completion: completion)
    }

    // MARK: - Delegate Management

    /// Set delegate for inspector events
    /// - Parameter delegate: Delegate to receive inspector events
    public static func setDelegate(_ delegate: WebViewInspectorDelegate?) {
        shared.delegate = delegate
    }

    // MARK: - Utility Methods

    /// Get script history manager for advanced operations
    /// - Returns: Script history manager instance
    public static func getScriptHistoryManager() -> WebViewInspectorScriptHistoryManager {
        return WebViewInspectorScriptHistoryManager()
    }

    /// Get script history controller for UI operations
    /// - Returns: Script history controller instance
    public static func getScriptHistoryController() -> WebViewInspectorScriptHistoryController {
        return WebViewInspectorScriptHistoryController()
    }
}

// MARK: - Convenience Extensions

public extension WebViewInspector {

    /// Quick setup for development with a single WebView
    /// - Parameters:
    ///   - webView: WebView to register and monitor
    ///   - id: Identifier for the WebView (default: "main")
    ///   - url: Current URL of the WebView
    static func quickSetupDevelopment(webView: WKWebView, id: String = "main", url: String? = nil) {
        initializeDevelopment()
        registerWebView(id, webView: webView, url: url)
        show()
    }

    /// Quick setup for production with a single WebView
    /// - Parameters:
    ///   - webView: WebView to register and monitor
    ///   - id: Identifier for the WebView (default: "main")
    ///   - url: Current URL of the WebView
    static func quickSetupProduction(webView: WKWebView, id: String = "main", url: String? = nil) {
        initializeProduction()
        registerWebView(id, webView: webView, url: url)
    }
}