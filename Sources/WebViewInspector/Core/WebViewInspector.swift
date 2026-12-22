//
//  WebViewInspector.swift
//  WebViewInspector
//
//  Main singleton API facade for WebView Inspector.
//

import Foundation
import WebKit

#if canImport(UIKit)
import UIKit
#endif

// MARK: - WebView Inspector Singleton

/// Main singleton facade for WebView Inspector functionality.
/// All convenience methods safely no-op when the inspector has not been initialized.
public final class WebViewInspector: @unchecked Sendable {

    // MARK: - Singleton

    /// Shared instance of WebView Inspector.
    public static let shared = WebViewInspector()

    // MARK: - Properties

    internal let implementation = WebViewInspectorImpl()

    private static let initLock = NSLock()
    private nonisolated(unsafe) static var _isInitialized: Bool = false

    /// Whether any `initialize*` method has been called (and not subsequently disposed).
    public static var isInitialized: Bool {
        initLock.lock()
        defer { initLock.unlock() }
        return _isInitialized
    }

    private static func setInitialized(_ value: Bool) {
        initLock.lock()
        _isInitialized = value
        initLock.unlock()
    }

    /// Underlying protocol instance (useful for injecting into `WebViewInspectorPanelView`).
    public static var instance: WebViewInspectorProtocol {
        return shared.implementation
    }

    /// Current inspector delegate.
    public weak var delegate: WebViewInspectorDelegate? {
        get { implementation.delegate }
        set { implementation.delegate = newValue }
    }

    /// Check if inspector overlay is currently visible.
    public static var isVisible: Bool {
        return isInitialized ? shared.implementation.isVisible : false
    }

    /// Check if inspector is currently enabled.
    public static var isEnabled: Bool {
        return isInitialized ? shared.implementation.isEnabled : false
    }

    /// Whether newly registered WebViews and navigations automatically start network monitoring.
    public static var isNetworkAutoStartEnabled: Bool {
        return isInitialized ? shared.implementation.isNetworkAutoStartEnabled : false
    }

    /// Whether interactive HTML element pick mode is currently active.
    public static var isElementPickerActive: Bool {
        return isInitialized ? shared.implementation.isElementPickerActive : false
    }

    /// Most recently selected DOM element snapshot, if any.
    public static var selectedElement: WebViewInspectorElementInfo? {
        return isInitialized ? shared.implementation.selectedElement : nil
    }

    // MARK: - Initialization

    private init() {}

    // MARK: - Configuration Methods

    /// Initialize inspector with development configuration.
    /// - Parameters:
    ///   - maxConsoleLogCount: Maximum number of console logs to keep (default: 500)
    ///   - enableScriptHistory: Enable script history tracking (default: true)
    ///   - maxScriptHistoryCount: Maximum script history items (default: 15)
    ///   - enableNetworkMonitoring: Capture fetch/XHR traffic from WebView start, even before overlay is shown (default: false)
    ///   - maxNetworkLogCount: Maximum number of network logs to retain (default: 200)
    ///   - slowRequestThreshold: Slow request threshold in seconds (default: 3.0)
    ///   - localizations: UI localization preset (default: `.english`)
    ///   - theme: DevTools visual theme (default: `.dark`)
    ///   - debugMode: Enable debug logging (default: true)
    ///   - onScriptExecuted: Optional script execution callback
    ///   - onConsoleLog: Optional console log callback
    ///   - onNetworkLog: Optional network log callback
    ///   - onError: Optional error callback
    public static func initializeDevelopment(
        maxConsoleLogCount: Int = 500,
        enableScriptHistory: Bool = true,
        maxScriptHistoryCount: Int = 15,
        enableNetworkMonitoring: Bool = false,
        maxNetworkLogCount: Int = 200,
        slowRequestThreshold: TimeInterval = 3.0,
        localizations: WebViewInspectorLocalizations = .english,
        theme: WebViewInspectorTheme = .dark,
        debugMode: Bool = true,
        onScriptExecuted: ((String, String) -> Void)? = nil,
        onConsoleLog: ((WebViewInspectorConsoleMessage) -> Void)? = nil,
        onNetworkLog: ((WebViewInspectorNetworkLog) -> Void)? = nil,
        onError: ((Error, String) -> Void)? = nil
    ) {
        let config = WebViewInspectorConfig(
            maxConsoleLogCount: maxConsoleLogCount,
            enableScriptHistory: enableScriptHistory,
            maxScriptHistoryCount: maxScriptHistoryCount,
            enableAutoResultLogging: true,
            enableBase64ScriptEncoding: false,
            enableUnicodeQuoteNormalization: true,
            debugMode: debugMode,
            enableNetworkMonitoring: enableNetworkMonitoring,
            maxNetworkLogCount: maxNetworkLogCount,
            slowRequestThreshold: slowRequestThreshold,
            localizations: localizations,
            theme: theme,
            onScriptExecuted: onScriptExecuted,
            onConsoleLog: onConsoleLog,
            onNetworkLog: onNetworkLog,
            onError: onError
        )
        initialize(config: config)
    }

    /// Initialize inspector with production configuration.
    public static func initializeProduction(
        maxConsoleLogCount: Int = 100,
        enableAutoResultLogging: Bool = false,
        enableScriptHistory: Bool = false,
        enableNetworkMonitoring: Bool = false,
        localizations: WebViewInspectorLocalizations = .english,
        theme: WebViewInspectorTheme = .dark
    ) {
        let config = WebViewInspectorConfig(
            maxConsoleLogCount: maxConsoleLogCount,
            enableScriptHistory: enableScriptHistory,
            maxScriptHistoryCount: 15,
            enableAutoResultLogging: enableAutoResultLogging,
            enableBase64ScriptEncoding: true,
            enableUnicodeQuoteNormalization: true,
            debugMode: false,
            enableNetworkMonitoring: enableNetworkMonitoring,
            localizations: localizations,
            theme: theme
        )
        initialize(config: config)
    }

    /// Initialize inspector with custom configuration.
    public static func initialize(config: WebViewInspectorConfig) {
        setInitialized(true)
        shared.implementation.initialize(config: config)
    }

    /// Updates the active configuration at runtime without losing registered WebViews,
    /// console/network logs, or selected DOM element state.
    public static func updateConfig(_ config: WebViewInspectorConfig) {
        guard isInitialized else { return }
        shared.implementation.updateConfig(config)
    }

    /// Updates the visual theme of all mounted inspector overlays and panels at runtime.
    public static func setTheme(_ theme: WebViewInspectorTheme) {
        guard isInitialized else { return }
        let updated = shared.implementation.config.copyWith(theme: theme)
        shared.implementation.updateConfig(updated)
    }

    /// Updates the UI localizations of all mounted inspector overlays and panels at runtime.
    public static func setLocalizations(_ localizations: WebViewInspectorLocalizations) {
        guard isInitialized else { return }
        let updated = shared.implementation.config.copyWith(localizations: localizations)
        shared.implementation.updateConfig(updated)
    }

    /// Dispose the inspector and clear registered state (idempotent).
    public static func dispose() {
        #if canImport(UIKit)
        hideFloatingButton()
        #endif
        WebViewInspectorRegistry.reset()
        guard isInitialized else { return }
        shared.implementation.dispose()
        setInitialized(false)
    }

    #if canImport(UIKit)
    private nonisolated(unsafe) static var floatingButtonWindow: WebViewInspectorFloatingButtonWindow?
    private nonisolated(unsafe) static var _isFloatingButtonVisible: Bool = false

    /// Whether the draggable floating debug button overlay is currently visible.
    public static var isFloatingButtonVisible: Bool {
        initLock.lock()
        defer { initLock.unlock() }
        return _isFloatingButtonVisible
    }

    /// Show a draggable, edge-snapping floating debug button overlay with live error count badge.
    public static func showFloatingButton(
        theme: WebViewInspectorTheme? = nil,
        initialAlignment: WebViewInspectorFloatingAlignment = .bottomRight,
        onPressed: (@Sendable () -> Void)? = nil
    ) {
        guard isInitialized else { return }
        initLock.lock()
        _isFloatingButtonVisible = true
        initLock.unlock()
        DispatchQueue.main.async {
            if let existing = floatingButtonWindow {
                existing.showButton()
                return
            }
            let window = WebViewInspectorFloatingButtonWindow(
                inspector: shared.implementation,
                theme: theme ?? shared.implementation.config.theme,
                initialAlignment: initialAlignment,
                onPressed: onPressed ?? { WebViewInspector.toggle() }
            )
            floatingButtonWindow = window
            window.showButton()
        }
    }

    /// Hide and release the floating debug button overlay.
    public static func hideFloatingButton() {
        initLock.lock()
        _isFloatingButtonVisible = false
        initLock.unlock()
        DispatchQueue.main.async {
            floatingButtonWindow?.hideButton()
            floatingButtonWindow = nil
        }
    }
    #endif

    // MARK: - Pre-Creation Preparation (0ms Capture)

    /// Prepares a `WKWebViewConfiguration` *before* constructing `WKWebView` so console logs
    /// and (when enabled) network requests are captured from the very first millisecond of page load,
    /// regardless of whether the inspector overlay is shown.
    ///
    /// - Parameters:
    ///   - configuration: The `WKWebViewConfiguration` to prepare.
    ///   - webViewId: Identifier that will be passed to `registerWebView` / `registerInspector`.
    ///   - enableNetworkMonitoring: Pass `true` to capture `fetch`/`XHR` from initial load, `false` to skip,
    ///     or `nil` to follow `config.enableNetworkMonitoring` / `isNetworkAutoStartEnabled`.
    @MainActor
    public static func prepare(
        _ configuration: WKWebViewConfiguration,
        webViewId: String,
        enableNetworkMonitoring: Bool? = nil
    ) {
        guard isInitialized else { return }
        shared.implementation.prepareConfiguration(
            configuration,
            webViewId: webViewId,
            enableNetworkMonitoring: enableNetworkMonitoring
        )
    }

    // MARK: - WebView Management Methods

    /// Register a WebView with the inspector.
    /// - Parameters:
    ///   - id: Unique identifier for the WebView
    ///   - webView: The `WKWebView` instance to register
    ///   - url: Current URL of the WebView (optional)
    ///   - enableNetworkMonitoring: Per-WebView override to collect network logs immediately upon registration
    ///     even before the inspector overlay is shown (`nil` follows `isNetworkAutoStartEnabled`).
    public static func registerWebView(
        _ id: String,
        webView: WKWebView,
        url: String? = nil,
        enableNetworkMonitoring: Bool? = nil
    ) {
        guard isInitialized else { return }
        WebViewInspectorRegistry.associate(id: id, with: webView)
        shared.implementation.registerWebView(
            id,
            webView: webView,
            url: url,
            enableNetworkMonitoring: enableNetworkMonitoring
        )
    }

    /// Unregister a WebView from the inspector.
    public static func unregisterWebView(_ id: String) {
        guard isInitialized else { return }
        if let existing = shared.implementation.getRegisteredWebViews().first(where: { $0.id == id }),
           let wkWebView = existing.wkWebView {
            WebViewInspectorRegistry.disassociate(wkWebView)
        }
        shared.implementation.unregisterWebView(id)
    }

    /// Update the URL of a registered WebView.
    public static func updateWebViewUrl(_ id: String, url: String?) {
        guard isInitialized else { return }
        shared.implementation.updateWebViewUrl(id, url: url)
    }

    /// Set the active WebView for script execution and inspection.
    public static func setActiveWebView(_ id: String) {
        guard isInitialized else { return }
        shared.implementation.setActiveWebView(id)
    }

    /// Get list of all registered WebViews.
    public static func getRegisteredWebViews() -> [WebViewInspectorInstance] {
        guard isInitialized else { return [] }
        return shared.implementation.getRegisteredWebViews()
    }

    // MARK: - Inspector Control Methods

    /// Show the inspector overlay.
    public static func show() {
        guard isInitialized else { return }
        shared.implementation.show()
    }

    /// Hide the inspector overlay.
    public static func hide() {
        guard isInitialized else { return }
        shared.implementation.hide()
    }

    /// Toggle inspector visibility.
    public static func toggle() {
        guard isInitialized else { return }
        shared.implementation.toggle()
    }

    /// Enable the inspector.
    public static func enable() {
        guard isInitialized else { return }
        shared.implementation.enable()
    }

    /// Disable the inspector (hides overlay if visible).
    public static func disable() {
        guard isInitialized else { return }
        shared.implementation.disable()
    }

    // MARK: - Console Management Methods

    /// Add a console message to the inspector.
    public static func addConsoleLog(_ webViewId: String, message: WebViewInspectorConsoleMessage) {
        guard isInitialized else { return }
        shared.implementation.addConsoleLog(webViewId, message: message)
    }

    /// Add multiple console messages in a single batch (single publisher/delegate emission).
    public static func addConsoleLogs(_ webViewId: String, messages: [WebViewInspectorConsoleMessage]) {
        guard isInitialized else { return }
        shared.implementation.addConsoleLogs(webViewId, messages: messages)
    }

    /// Add a custom console message with specified level.
    public static func addCustomConsoleLog(
        _ webViewId: String,
        level: WebViewInspectorConsoleLevel,
        message: String,
        timestamp: Date = Date()
    ) {
        guard isInitialized else { return }
        let consoleMessage = WebViewInspectorConsoleMessage(
            webViewId: webViewId,
            level: level,
            message: message,
            timestamp: timestamp
        )
        shared.implementation.addConsoleLog(webViewId, message: consoleMessage)
    }

    /// Clear all console logs.
    public static func clearConsoleLogs() {
        guard isInitialized else { return }
        shared.implementation.clearConsoleLogs()
    }

    /// Get current console logs.
    public static func getConsoleLogs() -> [WebViewInspectorConsoleMessage] {
        guard isInitialized else { return [] }
        return shared.implementation.getConsoleLogs()
    }

    // MARK: - Network Monitoring Methods

    /// Enable opt-in `fetch`/`XHR` network monitoring for `webViewId`.
    @discardableResult
    public static func enableNetworkMonitoring(_ webViewId: String) async -> Bool {
        guard isInitialized else { return false }
        return await shared.implementation.enableNetworkMonitoring(for: webViewId)
    }

    /// Disable `fetch`/`XHR` network monitoring and restore original browser APIs, preserving logs.
    @discardableResult
    public static func disableNetworkMonitoring(_ webViewId: String) async -> Bool {
        guard isInitialized else { return false }
        return await shared.implementation.disableNetworkMonitoring(for: webViewId)
    }

    /// Check whether network monitoring is currently active for `webViewId`.
    public static func isNetworkMonitoringEnabled(for webViewId: String) -> Bool {
        guard isInitialized else { return false }
        return shared.implementation.isNetworkMonitoringEnabled(for: webViewId)
    }

    /// Update the runtime auto-start setting for WebView network monitoring.
    public static func setNetworkAutoStart(_ enabled: Bool) {
        guard isInitialized else { return }
        shared.implementation.setNetworkAutoStart(enabled)
    }

    /// Clear all captured network request logs.
    public static func clearNetworkLogs() {
        guard isInitialized else { return }
        shared.implementation.clearNetworkLogs()
    }

    /// Get current captured network logs.
    public static func getNetworkLogs() -> [WebViewInspectorNetworkLog] {
        guard isInitialized else { return [] }
        return shared.implementation.getNetworkLogs()
    }

    // MARK: - Element Inspector & Live DOM Editing Methods

    /// Starts interactive HTML element pick mode on `webViewId` (or active WebView when `nil`).
    @discardableResult
    public static func startElementPicker(webViewId: String? = nil) async -> Bool {
        guard isInitialized else { return false }
        return await shared.implementation.startElementPicker(webViewId: webViewId)
    }

    /// Stops interactive HTML element pick mode.
    @discardableResult
    public static func stopElementPicker(clearHighlight: Bool = false) async -> Bool {
        guard isInitialized else { return false }
        return await shared.implementation.stopElementPicker(clearHighlight: clearHighlight)
    }

    /// Removes the Box Model highlight overlay from the active WebView.
    @discardableResult
    public static func clearElementHighlight() async -> Bool {
        guard isInitialized else { return false }
        return await shared.implementation.clearElementHighlight()
    }

    /// Navigates from `window.$0` to its parent, sibling, or child node.
    @discardableResult
    public static func selectRelativeElement(
        _ direction: WebViewInspectorElementDirection,
        childIndex: Int? = nil
    ) async -> WebViewInspectorElementInfo? {
        guard isInitialized else { return nil }
        return await shared.implementation.selectRelativeElement(direction, childIndex: childIndex)
    }

    /// Toggles `display: none` on `window.$0` while preserving its original inline `display`.
    @discardableResult
    public static func toggleSelectedElementVisibility() async -> WebViewInspectorElementInfo? {
        guard isInitialized else { return nil }
        return await shared.implementation.toggleSelectedElementVisibility()
    }

    /// Deletes `window.$0` with 1-level undo support and selects its parent node.
    @discardableResult
    public static func deleteSelectedElement() async -> WebViewInspectorElementInfo? {
        guard isInitialized else { return nil }
        return await shared.implementation.deleteSelectedElement()
    }

    /// Restores the most recently deleted element to its original DOM position.
    @discardableResult
    public static func undoElementDelete() async -> WebViewInspectorElementInfo? {
        guard isInitialized else { return nil }
        return await shared.implementation.undoElementDelete()
    }

    /// Clones `window.$0` (stripping duplicate `id`) right after itself and selects the clone.
    @discardableResult
    public static func duplicateSelectedElement() async -> WebViewInspectorElementInfo? {
        guard isInitialized else { return nil }
        return await shared.implementation.duplicateSelectedElement()
    }

    /// Updates `textContent` on `window.$0`.
    @discardableResult
    public static func setSelectedElementText(_ text: String) async -> WebViewInspectorElementInfo? {
        guard isInitialized else { return nil }
        return await shared.implementation.setSelectedElementText(text)
    }

    /// Sets or updates an HTML attribute on `window.$0`.
    @discardableResult
    public static func setSelectedElementAttribute(name: String, value: String) async -> WebViewInspectorElementInfo? {
        guard isInitialized else { return nil }
        return await shared.implementation.setSelectedElementAttribute(name: name, value: value)
    }

    /// Removes an HTML attribute from `window.$0`.
    @discardableResult
    public static func removeSelectedElementAttribute(name: String) async -> WebViewInspectorElementInfo? {
        guard isInitialized else { return nil }
        return await shared.implementation.removeSelectedElementAttribute(name: name)
    }

    /// Sets (or removes when `value` is empty) an inline CSS style property on `window.$0`.
    @discardableResult
    public static func setSelectedElementStyle(property: String, value: String) async -> WebViewInspectorElementInfo? {
        guard isInitialized else { return nil }
        return await shared.implementation.setSelectedElementStyle(property: property, value: value)
    }

    /// Appends child HTML inside `window.$0`.
    @discardableResult
    public static func insertChildHtmlIntoSelectedElement(_ html: String) async -> WebViewInspectorElementInfo? {
        guard isInitialized else { return nil }
        return await shared.implementation.insertChildHtmlIntoSelectedElement(html)
    }

    // MARK: - Script Execution Methods

    /// Execute JavaScript in the active WebView (async/await).
    public static func executeScript(_ script: String) async throws -> String? {
        guard isInitialized else { throw WebViewInspectorError.notInitialized }
        return try await shared.implementation.executeScript(script)
    }

    /// Execute JavaScript in the active WebView (completion handler).
    public static func executeScript(_ script: String, completion: @escaping @Sendable (String?, Error?) -> Void) {
        guard isInitialized else {
            completion(nil, WebViewInspectorError.notInitialized)
            return
        }
        shared.implementation.executeScript(script, completion: completion)
    }

    // MARK: - Delegate Management

    /// Set delegate for inspector events.
    public static func setDelegate(_ delegate: WebViewInspectorDelegate?) {
        shared.delegate = delegate
    }

    // MARK: - Utility Methods

    /// Get script history manager for advanced operations.
    public static func getScriptHistoryManager() -> WebViewInspectorScriptHistoryManager {
        return shared.implementation.scriptHistoryManager
    }

    /// Get script history controller for UI operations.
    public static func getScriptHistoryController() -> WebViewInspectorScriptHistoryController {
        return WebViewInspectorScriptHistoryController(manager: shared.implementation.scriptHistoryManager)
    }
}

// MARK: - Convenience Extensions

public extension WebViewInspector {

    /// Quick setup for development with a single WebView.
    static func quickSetupDevelopment(
        webView: WKWebView,
        id: String = "main",
        url: String? = nil,
        enableNetworkMonitoring: Bool = false,
        showImmediately: Bool = true
    ) {
        initializeDevelopment(enableNetworkMonitoring: enableNetworkMonitoring)
        registerWebView(id, webView: webView, url: url, enableNetworkMonitoring: enableNetworkMonitoring)
        if showImmediately {
            show()
        }
    }

    /// Quick setup for production with a single WebView.
    static func quickSetupProduction(
        webView: WKWebView,
        id: String = "main",
        url: String? = nil,
        enableNetworkMonitoring: Bool = false
    ) {
        initializeProduction(enableNetworkMonitoring: enableNetworkMonitoring)
        registerWebView(id, webView: webView, url: url, enableNetworkMonitoring: enableNetworkMonitoring)
    }
}
