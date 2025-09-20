//
//  WebViewInspectorProtocol.swift
//  WebViewInspector
//
//  Protocol definitions for WebView Inspector
//

import Foundation

// MARK: - WebView Inspector Protocol

/// Main protocol for WebView Inspector functionality
public protocol WebViewInspectorProtocol: AnyObject {

    // MARK: - Initialization

    /// Initialize inspector with configuration
    func initialize(config: WebViewInspectorConfig)

    // MARK: - WebView Management

    /// Register a WebView with the inspector
    func registerWebView(_ id: String, webView: AnyObject, url: String?)

    /// Unregister a WebView from the inspector
    func unregisterWebView(_ id: String)

    /// Update WebView URL
    func updateWebViewUrl(_ id: String, url: String?)

    /// Set active WebView for inspector
    func setActiveWebView(_ id: String)

    /// Get list of registered WebViews
    func getRegisteredWebViews() -> [WebViewInspectorInstance]

    // MARK: - Inspector Control

    /// Show the inspector
    func show()

    /// Hide the inspector
    func hide()

    /// Toggle inspector visibility
    func toggle()

    /// Check if inspector is visible
    var isVisible: Bool { get }

    // MARK: - Console Management

    /// Add console message to the inspector
    func addConsoleLog(_ webViewId: String, message: WebViewInspectorConsoleMessage)

    /// Clear all console logs
    func clearConsoleLogs()

    /// Get current console logs
    func getConsoleLogs() -> [WebViewInspectorConsoleMessage]

    // MARK: - Script Execution

    /// Execute JavaScript in the active WebView
    func executeScript(_ script: String) async throws -> String?

    /// Execute JavaScript with completion handler
    func executeScript(_ script: String, completion: @escaping (String?, Error?) -> Void)
}

// MARK: - WebView Inspector Delegate

/// Delegate protocol for WebView Inspector events
public protocol WebViewInspectorDelegate: AnyObject {

    /// Called when console logs are updated
    func inspectorDidUpdateConsoleLogs(_ logs: [WebViewInspectorConsoleMessage])

    /// Called when active WebView changes
    func inspectorDidChangeActiveWebView(_ webViewId: String)

    /// Called when inspector visibility changes
    func inspectorDidChangeVisibility(_ isVisible: Bool)

    /// Called when script is executed
    func inspectorDidExecuteScript(_ script: String, result: String?, error: Error?)
}

// MARK: - Default Delegate Implementation

public extension WebViewInspectorDelegate {

    func inspectorDidUpdateConsoleLogs(_ logs: [WebViewInspectorConsoleMessage]) {
        // Default empty implementation
    }

    func inspectorDidChangeActiveWebView(_ webViewId: String) {
        // Default empty implementation
    }

    func inspectorDidChangeVisibility(_ isVisible: Bool) {
        // Default empty implementation
    }

    func inspectorDidExecuteScript(_ script: String, result: String?, error: Error?) {
        // Default empty implementation
    }
}