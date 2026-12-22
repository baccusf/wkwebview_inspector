//
//  WebViewInspectorProtocol.swift
//  WebViewInspector
//
//  Protocol definitions for WebView Inspector (Combine + Delegate reactive interface)
//  with future-proof default implementations for v2.0.0 capabilities.
//

import Combine
import Foundation
import WebKit

// MARK: - WebView Inspector Protocol

/// Main protocol for WebView Inspector functionality.
public protocol WebViewInspectorProtocol: AnyObject, Sendable {

    // MARK: - Configuration & State

    /// Current inspector configuration.
    var config: WebViewInspectorConfig { get }

    /// Active WebView identifier (if any).
    var activeWebViewId: String? { get }

    /// Check if inspector overlay is visible.
    var isVisible: Bool { get }

    /// Check if inspector is enabled.
    var isEnabled: Bool { get }

    /// Whether newly registered WebViews and navigations automatically start network monitoring.
    var isNetworkAutoStartEnabled: Bool { get }

    /// Whether interactive HTML element pick mode is currently active.
    var isElementPickerActive: Bool { get }

    /// Most recently selected DOM element snapshot, if any.
    var selectedElement: WebViewInspectorElementInfo? { get }

    // MARK: - Reactive Combine Publishers

    var configPublisher: AnyPublisher<WebViewInspectorConfig, Never> { get }
    var consoleLogsPublisher: AnyPublisher<[WebViewInspectorConsoleMessage], Never> { get }
    var networkLogsPublisher: AnyPublisher<[WebViewInspectorNetworkLog], Never> { get }
    var networkAutoStartPublisher: AnyPublisher<Bool, Never> { get }
    var activeWebViewIdPublisher: AnyPublisher<String?, Never> { get }
    var isVisiblePublisher: AnyPublisher<Bool, Never> { get }
    var isEnabledPublisher: AnyPublisher<Bool, Never> { get }
    var webViewsPublisher: AnyPublisher<[WebViewInspectorInstance], Never> { get }
    var isElementPickerActivePublisher: AnyPublisher<Bool, Never> { get }
    var selectedElementPublisher: AnyPublisher<WebViewInspectorElementInfo?, Never> { get }

    // MARK: - Initialization & Lifecycle

    /// Initialize inspector with configuration.
    func initialize(config: WebViewInspectorConfig)

    /// Updates the active configuration at runtime without losing registered WebViews,
    /// console/network logs, or selected DOM element state.
    func updateConfig(_ config: WebViewInspectorConfig)

    /// Dispose inspector resources (idempotent).
    func dispose()

    // MARK: - WebView Management

    /// Prepare a `WKWebViewConfiguration` before creating `WKWebView` so console logs and
    /// (optionally) network requests are captured from 0ms of the very first page load.
    @MainActor
    func prepareConfiguration(
        _ configuration: WKWebViewConfiguration,
        webViewId: String,
        enableNetworkMonitoring: Bool?
    )

    /// Register a WebView with the inspector.
    /// - Parameter enableNetworkMonitoring: Overrides auto-start for this WebView (`nil` follows `isNetworkAutoStartEnabled`).
    func registerWebView(
        _ id: String,
        webView: AnyObject,
        url: String?,
        enableNetworkMonitoring: Bool?
    )

    /// Unregister a WebView from the inspector.
    func unregisterWebView(_ id: String)

    /// Update WebView URL.
    func updateWebViewUrl(_ id: String, url: String?)

    /// Set active WebView for inspector.
    func setActiveWebView(_ id: String)

    /// Get list of registered WebViews.
    func getRegisteredWebViews() -> [WebViewInspectorInstance]

    // MARK: - Inspector Control

    func show()
    func hide()
    func toggle()
    func enable()
    func disable()
    func toggleEnabled()

    // MARK: - Console Management

    func addConsoleLog(_ webViewId: String, message: WebViewInspectorConsoleMessage)
    func addConsoleLogs(_ webViewId: String, messages: [WebViewInspectorConsoleMessage])
    func clearConsoleLogs()
    func getConsoleLogs() -> [WebViewInspectorConsoleMessage]

    // MARK: - Network Monitoring

    func addNetworkLog(_ log: WebViewInspectorNetworkLog)
    func clearNetworkLogs()
    func getNetworkLogs() -> [WebViewInspectorNetworkLog]
    func isNetworkMonitoringEnabled(for webViewId: String) -> Bool
    @discardableResult
    func enableNetworkMonitoring(for webViewId: String) async -> Bool
    @discardableResult
    func disableNetworkMonitoring(for webViewId: String) async -> Bool
    func setNetworkAutoStart(_ enabled: Bool)

    // MARK: - Element Inspector & Live DOM Editing

    @discardableResult
    func startElementPicker(webViewId: String?) async -> Bool
    @discardableResult
    func stopElementPicker(clearHighlight: Bool) async -> Bool
    @discardableResult
    func clearElementHighlight() async -> Bool
    @discardableResult
    func selectRelativeElement(
        _ direction: WebViewInspectorElementDirection,
        childIndex: Int?
    ) async -> WebViewInspectorElementInfo?
    @discardableResult
    func toggleSelectedElementVisibility() async -> WebViewInspectorElementInfo?
    @discardableResult
    func deleteSelectedElement() async -> WebViewInspectorElementInfo?
    @discardableResult
    func undoElementDelete() async -> WebViewInspectorElementInfo?
    @discardableResult
    func duplicateSelectedElement() async -> WebViewInspectorElementInfo?
    @discardableResult
    func setSelectedElementText(_ text: String) async -> WebViewInspectorElementInfo?
    @discardableResult
    func setSelectedElementAttribute(name: String, value: String) async -> WebViewInspectorElementInfo?
    @discardableResult
    func removeSelectedElementAttribute(name: String) async -> WebViewInspectorElementInfo?
    @discardableResult
    func setSelectedElementStyle(property: String, value: String) async -> WebViewInspectorElementInfo?
    @discardableResult
    func insertChildHtmlIntoSelectedElement(_ html: String) async -> WebViewInspectorElementInfo?

    // MARK: - Script Execution & History

    func executeScript(_ script: String) async throws -> String?
    func executeScript(_ script: String, completion: @escaping @Sendable (String?, Error?) -> Void)
    var scriptHistoryManager: WebViewInspectorScriptHistoryManager { get }
}

// MARK: - Backward-Compatible Default Implementations

/// Safe default implementations so existing custom mocks and subclasses conforming to
/// `WebViewInspectorProtocol` remain source-compatible across minor/major additions.
public extension WebViewInspectorProtocol {
    func registerWebView(_ id: String, webView: AnyObject, url: String?) {
        registerWebView(id, webView: webView, url: url, enableNetworkMonitoring: nil)
    }

    var isElementPickerActive: Bool { false }
    var selectedElement: WebViewInspectorElementInfo? { nil }

    var configPublisher: AnyPublisher<WebViewInspectorConfig, Never> {
        Just(config).eraseToAnyPublisher()
    }

    var isElementPickerActivePublisher: AnyPublisher<Bool, Never> {
        Just(false).eraseToAnyPublisher()
    }

    var selectedElementPublisher: AnyPublisher<WebViewInspectorElementInfo?, Never> {
        Just(nil).eraseToAnyPublisher()
    }

    func updateConfig(_ config: WebViewInspectorConfig) {
        initialize(config: config)
    }

    @discardableResult
    func startElementPicker(webViewId: String? = nil) async -> Bool { false }

    @discardableResult
    func stopElementPicker(clearHighlight: Bool = false) async -> Bool { false }

    @discardableResult
    func clearElementHighlight() async -> Bool { false }

    @discardableResult
    func selectRelativeElement(
        _ direction: WebViewInspectorElementDirection,
        childIndex: Int? = nil
    ) async -> WebViewInspectorElementInfo? { nil }

    @discardableResult
    func toggleSelectedElementVisibility() async -> WebViewInspectorElementInfo? { nil }

    @discardableResult
    func deleteSelectedElement() async -> WebViewInspectorElementInfo? { nil }

    @discardableResult
    func undoElementDelete() async -> WebViewInspectorElementInfo? { nil }

    @discardableResult
    func duplicateSelectedElement() async -> WebViewInspectorElementInfo? { nil }

    @discardableResult
    func setSelectedElementText(_ text: String) async -> WebViewInspectorElementInfo? { nil }

    @discardableResult
    func setSelectedElementAttribute(name: String, value: String) async -> WebViewInspectorElementInfo? { nil }

    @discardableResult
    func removeSelectedElementAttribute(name: String) async -> WebViewInspectorElementInfo? { nil }

    @discardableResult
    func setSelectedElementStyle(property: String, value: String) async -> WebViewInspectorElementInfo? { nil }

    @discardableResult
    func insertChildHtmlIntoSelectedElement(_ html: String) async -> WebViewInspectorElementInfo? { nil }
}

// MARK: - WebView Inspector Delegate

/// Delegate protocol for WebView Inspector events.
public protocol WebViewInspectorDelegate: AnyObject {

    /// Called when console logs are updated.
    func inspectorDidUpdateConsoleLogs(_ logs: [WebViewInspectorConsoleMessage])

    /// Called when network logs are updated.
    func inspectorDidUpdateNetworkLogs(_ logs: [WebViewInspectorNetworkLog])

    /// Called when active WebView changes.
    func inspectorDidChangeActiveWebView(_ webViewId: String)

    /// Called when inspector visibility changes.
    func inspectorDidChangeVisibility(_ isVisible: Bool)

    /// Called when script is executed.
    func inspectorDidExecuteScript(_ script: String, result: String?, error: Error?)

    /// Called when an HTML element is selected or mutated via the Element Inspector.
    func inspectorDidSelectElement(_ element: WebViewInspectorElementInfo?)
}

// MARK: - Default Delegate Implementation

public extension WebViewInspectorDelegate {

    func inspectorDidUpdateConsoleLogs(_ logs: [WebViewInspectorConsoleMessage]) {}

    func inspectorDidUpdateNetworkLogs(_ logs: [WebViewInspectorNetworkLog]) {}

    func inspectorDidChangeActiveWebView(_ webViewId: String) {}

    func inspectorDidChangeVisibility(_ isVisible: Bool) {}

    func inspectorDidExecuteScript(_ script: String, result: String?, error: Error?) {}

    func inspectorDidSelectElement(_ element: WebViewInspectorElementInfo?) {}
}
