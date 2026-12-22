//
//  WebViewInspectorImpl.swift
//  WebViewInspector
//
//  Core implementation of WebView Inspector: thread-safe state management,
//  reactive Combine publishers, runtime config updates, and WebView lifecycle.
//  Domain-specific logic is modularized in +Console, +Network, and +Element extensions.
//

import Combine
import Foundation
import WebKit

#if canImport(UIKit)
import UIKit
#endif

// MARK: - Inspector Implementation

/// Core implementation of WebView Inspector functionality.
public final class WebViewInspectorImpl: WebViewInspectorProtocol, @unchecked Sendable {

    // MARK: - Constants

    internal static let consoleHandlerName = "__wkWebViewInspectorConsole"
    internal static let consoleUserScriptMarker = "/* __WK_WEBVIEW_INSPECTOR_CONSOLE_HOOK__ */"

    // MARK: - Synchronization

    internal let stateLock = NSRecursiveLock()

    internal func withStateLock<T>(_ body: () throws -> T) rethrows -> T {
        stateLock.lock()
        defer { stateLock.unlock() }
        return try body()
    }

    // MARK: - Backing State (guarded by stateLock)

    internal var _config: WebViewInspectorConfig = .development
    internal var _activeWebViewId: String?
    internal var _isVisible: Bool = false
    internal var _isEnabled: Bool = false
    internal var _isNetworkAutoStartEnabled: Bool = false
    internal var _isElementPickerActive: Bool = false
    internal var _elementPickerWebViewId: String?
    internal var _selectedElement: WebViewInspectorElementInfo?

    internal var registeredWebViews: [String: WebViewInspectorInstance] = [:]
    internal var registrationOrder: [String] = []
    internal var consoleLogs: [WebViewInspectorConsoleMessage] = []
    internal var networkLogs: [WebViewInspectorNetworkLog] = []
    internal var networkEnabledWebViews: Set<String> = []
    internal var networkPausedWebViews: Set<String> = []
    internal var preparedNetworkWebViews: Set<String> = []
    internal var isDisposed: Bool = false

    // MARK: - Public Thread-Safe State Accessors

    public var config: WebViewInspectorConfig {
        withStateLock { _config }
    }

    public var activeWebViewId: String? {
        withStateLock { _activeWebViewId }
    }

    public var isVisible: Bool {
        withStateLock { _isVisible }
    }

    public var isEnabled: Bool {
        withStateLock { _isEnabled }
    }

    public var isNetworkAutoStartEnabled: Bool {
        withStateLock { _isNetworkAutoStartEnabled }
    }

    public var isElementPickerActive: Bool {
        withStateLock { _isElementPickerActive }
    }

    public var selectedElement: WebViewInspectorElementInfo? {
        withStateLock { _selectedElement }
    }

    public let scriptHistoryManager: WebViewInspectorScriptHistoryManager

    #if canImport(UIKit)
    internal var overlayWindow: WebViewInspectorOverlayWindow?
    #endif

    public weak var delegate: WebViewInspectorDelegate?

    // MARK: - Combine Subjects

    internal let configSubject = CurrentValueSubject<WebViewInspectorConfig, Never>(.development)
    internal let consoleLogsSubject = CurrentValueSubject<[WebViewInspectorConsoleMessage], Never>([])
    internal let networkLogsSubject = CurrentValueSubject<[WebViewInspectorNetworkLog], Never>([])
    internal let networkAutoStartSubject = CurrentValueSubject<Bool, Never>(false)
    internal let activeWebViewIdSubject = CurrentValueSubject<String?, Never>(nil)
    internal let isVisibleSubject = CurrentValueSubject<Bool, Never>(false)
    internal let isEnabledSubject = CurrentValueSubject<Bool, Never>(false)
    internal let webViewsSubject = CurrentValueSubject<[WebViewInspectorInstance], Never>([])
    internal let elementPickerActiveSubject = CurrentValueSubject<Bool, Never>(false)
    internal let selectedElementSubject = CurrentValueSubject<WebViewInspectorElementInfo?, Never>(nil)

    public var configPublisher: AnyPublisher<WebViewInspectorConfig, Never> {
        configSubject.eraseToAnyPublisher()
    }

    public var consoleLogsPublisher: AnyPublisher<[WebViewInspectorConsoleMessage], Never> {
        consoleLogsSubject.eraseToAnyPublisher()
    }

    public var networkLogsPublisher: AnyPublisher<[WebViewInspectorNetworkLog], Never> {
        networkLogsSubject.eraseToAnyPublisher()
    }

    public var networkAutoStartPublisher: AnyPublisher<Bool, Never> {
        networkAutoStartSubject.eraseToAnyPublisher()
    }

    public var activeWebViewIdPublisher: AnyPublisher<String?, Never> {
        activeWebViewIdSubject.eraseToAnyPublisher()
    }

    public var isVisiblePublisher: AnyPublisher<Bool, Never> {
        isVisibleSubject.eraseToAnyPublisher()
    }

    public var isEnabledPublisher: AnyPublisher<Bool, Never> {
        isEnabledSubject.eraseToAnyPublisher()
    }

    public var webViewsPublisher: AnyPublisher<[WebViewInspectorInstance], Never> {
        webViewsSubject.eraseToAnyPublisher()
    }

    public var isElementPickerActivePublisher: AnyPublisher<Bool, Never> {
        elementPickerActiveSubject.eraseToAnyPublisher()
    }

    public var selectedElementPublisher: AnyPublisher<WebViewInspectorElementInfo?, Never> {
        selectedElementSubject.eraseToAnyPublisher()
    }

    // MARK: - Initialization & Runtime Config

    public init(
        scriptHistoryManager: WebViewInspectorScriptHistoryManager = WebViewInspectorScriptHistoryManager(
            maxHistoryCount: 15,
            includeDefaultSnippets: true
        )
    ) {
        self.scriptHistoryManager = scriptHistoryManager
    }

    public func initialize(config: WebViewInspectorConfig) {
        withStateLock {
            self.isDisposed = false
            self._config = config
            self.scriptHistoryManager.maxHistoryCount = config.maxScriptHistoryCount
            self._isNetworkAutoStartEnabled = config.enableNetworkMonitoring
        }
        self.configSubject.send(config)
        self.networkAutoStartSubject.send(config.enableNetworkMonitoring)

        if config.debugMode {
            print("🚀 WebViewInspector initialized (networkAutoStart: \(config.enableNetworkMonitoring))")
        }
    }

    public func updateConfig(_ config: WebViewInspectorConfig) {
        var trimmedConsole: [WebViewInspectorConsoleMessage]?
        var trimmedNetwork: [WebViewInspectorNetworkLog]?

        let shouldEmit: Bool = withStateLock {
            guard !isDisposed else { return false }
            self._config = config
            self.scriptHistoryManager.maxHistoryCount = config.maxScriptHistoryCount

            if consoleLogs.count > config.maxConsoleLogCount {
                consoleLogs.removeLast(consoleLogs.count - config.maxConsoleLogCount)
                trimmedConsole = consoleLogs
            }
            if networkLogs.count > config.maxNetworkLogCount {
                networkLogs.removeLast(networkLogs.count - config.maxNetworkLogCount)
                trimmedNetwork = networkLogs
            }
            return true
        }

        guard shouldEmit else { return }

        if let trimmedConsole = trimmedConsole {
            consoleLogsSubject.send(trimmedConsole)
            delegate?.inspectorDidUpdateConsoleLogs(trimmedConsole)
        }
        if let trimmedNetwork = trimmedNetwork {
            networkLogsSubject.send(trimmedNetwork)
            delegate?.inspectorDidUpdateNetworkLogs(trimmedNetwork)
        }
        configSubject.send(config)
    }

    public func dispose() {
        let wkWebViewsToClean: [WKWebView] = withStateLock {
            guard !isDisposed else { return [] }
            isDisposed = true

            let views = registeredWebViews.values.compactMap { $0.wkWebView }
            registeredWebViews.removeAll()
            registrationOrder.removeAll()
            networkEnabledWebViews.removeAll()
            networkPausedWebViews.removeAll()
            preparedNetworkWebViews.removeAll()
            _activeWebViewId = nil
            _isEnabled = false
            _isVisible = false
            _isElementPickerActive = false
            _elementPickerWebViewId = nil
            _selectedElement = nil
            return views
        }

        #if canImport(UIKit)
        DispatchQueue.main.async { [weak self] in
            self?.overlayWindow?.hide()
            self?.overlayWindow = nil
        }
        #endif

        for wkWebView in wkWebViewsToClean {
            Task { @MainActor in
                self.cleanupConsoleHook(from: wkWebView)
                await WebViewInspectorNetworkService.uninstallHook(webView: wkWebView)
                await WebViewInspectorElementService.cleanup(webView: wkWebView)
            }
        }

        activeWebViewIdSubject.send(nil)
        isEnabledSubject.send(false)
        isVisibleSubject.send(false)
        webViewsSubject.send([])
        elementPickerActiveSubject.send(false)
        selectedElementSubject.send(nil)
    }

    // MARK: - Pre-Creation WKWebViewConfiguration Preparation

    @MainActor
    public func prepareConfiguration(
        _ configuration: WKWebViewConfiguration,
        webViewId: String,
        enableNetworkMonitoring: Bool? = nil
    ) {
        installConsoleHook(on: configuration.userContentController, webViewId: webViewId)

        let shouldEnableNetwork: Bool = withStateLock {
            let resolved = enableNetworkMonitoring ?? _isNetworkAutoStartEnabled
            if resolved {
                preparedNetworkWebViews.insert(webViewId)
                networkEnabledWebViews.insert(webViewId)
                networkPausedWebViews.remove(webViewId)
            }
            return resolved
        }

        if shouldEnableNetwork {
            WebViewInspectorNetworkService.prepareConfiguration(
                configuration,
                webViewId: webViewId,
                onLog: { [weak self] log in
                    self?.addNetworkLog(log)
                }
            )
        }
    }

    // MARK: - WebView Management

    public func registerWebView(
        _ id: String,
        webView: AnyObject,
        url: String? = nil,
        enableNetworkMonitoring: Bool? = nil
    ) {
        let resolvedUrl: String?
        if let explicitUrl = url {
            resolvedUrl = explicitUrl
        } else if Thread.isMainThread, let wk = webView as? WKWebView {
            resolvedUrl = MainActor.assumeIsolated { wk.url?.absoluteString }
        } else {
            resolvedUrl = nil
        }

        var didBecomeActive = false
        var didBecomeEnabled = false
        var shouldStartNetwork = false
        var isDebug = false

        withStateLock {
            pruneDeallocatedWebViewsLocked()

            let isFirst = _activeWebViewId == nil
            let instance = WebViewInspectorInstance(
                id: id,
                webView: webView,
                url: resolvedUrl,
                isActive: isFirst || _activeWebViewId == id
            )

            if registeredWebViews[id] == nil {
                registrationOrder.append(id)
            }
            registeredWebViews[id] = instance

            if isFirst {
                _activeWebViewId = id
                didBecomeActive = true
            }

            if !_isEnabled {
                _isEnabled = true
                didBecomeEnabled = true
            }

            if let explicit = enableNetworkMonitoring {
                shouldStartNetwork = explicit
                if !explicit {
                    networkPausedWebViews.insert(id)
                    networkEnabledWebViews.remove(id)
                }
            } else {
                shouldStartNetwork = _isNetworkAutoStartEnabled || preparedNetworkWebViews.contains(id)
            }

            if shouldStartNetwork {
                networkPausedWebViews.remove(id)
                networkEnabledWebViews.insert(id)
            }
            isDebug = _config.debugMode
        }

        if didBecomeActive {
            activeWebViewIdSubject.send(id)
            delegate?.inspectorDidChangeActiveWebView(id)
        }
        if didBecomeEnabled {
            isEnabledSubject.send(true)
        }

        if let wkWebView = webView as? WKWebView {
            Task { @MainActor [weak self, weak wkWebView] in
                guard let self = self, let wkWebView = wkWebView else { return }
                self.injectConsoleMonitoringScript(wkWebView, webViewId: id)
            }
        }

        notifyWebViewListChanged()

        if shouldStartNetwork && (webView is WKWebView) {
            Task { [weak self] in
                await self?.enableNetworkMonitoring(for: id)
            }
        }

        if isDebug {
            print("📱 WebView registered: \(id) - \(resolvedUrl ?? "no URL") (network: \(shouldStartNetwork))")
        }
    }

    public func unregisterWebView(_ id: String) {
        var removedWkWebView: WKWebView?
        var activeChanged = false
        var nextActiveId: String?
        var isDebug = false

        withStateLock {
            removedWkWebView = registeredWebViews[id]?.wkWebView
            registeredWebViews.removeValue(forKey: id)
            registrationOrder.removeAll { $0 == id }
            networkEnabledWebViews.remove(id)
            networkPausedWebViews.remove(id)
            preparedNetworkWebViews.remove(id)

            if _activeWebViewId == id {
                let nextActive = registrationOrder.first { registeredWebViews[$0]?.webView != nil }
                _activeWebViewId = nextActive
                if let nextId = nextActive {
                    registeredWebViews[nextId]?.isActive = true
                }
                nextActiveId = nextActive
                activeChanged = true
            }
            isDebug = _config.debugMode
        }

        cleanupElementStateForUnregisteredWebView(id, removedWebView: removedWkWebView)

        if let wkWebView = removedWkWebView {
            Task { @MainActor [weak self, weak wkWebView] in
                guard let wkWebView = wkWebView else { return }
                self?.cleanupConsoleHook(from: wkWebView)
                await WebViewInspectorNetworkService.uninstallHook(webView: wkWebView)
            }
        }

        if activeChanged {
            if let nextId = nextActiveId {
                delegate?.inspectorDidChangeActiveWebView(nextId)
            }
            activeWebViewIdSubject.send(nextActiveId)
        }

        notifyWebViewListChanged()

        if isDebug {
            print("📱 WebView unregistered: \(id)")
        }
    }

    public func updateWebViewUrl(_ id: String, url: String?) {
        var shouldReinstallNetwork = false
        var shouldClearStaleSelection = false
        var isDebug = false

        let exists: Bool = withStateLock {
            guard let existing = registeredWebViews[id] else { return false }
            let oldBase = Self.urlWithoutFragment(existing.url)
            let newBase = Self.urlWithoutFragment(url)
            registeredWebViews[id]?.url = url

            if oldBase != newBase && _selectedElement?.webViewId == id {
                shouldClearStaleSelection = true
            }

            if (networkEnabledWebViews.contains(id) ||
                (_isNetworkAutoStartEnabled && !networkPausedWebViews.contains(id))),
               registeredWebViews[id]?.wkWebView != nil {
                shouldReinstallNetwork = true
            }
            isDebug = _config.debugMode
            return true
        }

        guard exists else { return }

        if shouldClearStaleSelection {
            clearSelectedElementForNavigation(webViewId: id)
        }

        notifyWebViewListChanged()

        if shouldReinstallNetwork {
            Task { [weak self] in
                await self?.enableNetworkMonitoring(for: id)
            }
        }

        if isDebug {
            print("📱 WebView URL updated: \(id) - \(url ?? "no URL")")
        }
    }

    public func setActiveWebView(_ id: String) {
        var isDebug = false
        let updated: Bool = withStateLock {
            guard registeredWebViews[id] != nil else { return false }
            for key in registeredWebViews.keys {
                registeredWebViews[key]?.isActive = (key == id)
            }
            _activeWebViewId = id
            isDebug = _config.debugMode
            return true
        }

        guard updated else { return }

        activeWebViewIdSubject.send(id)
        delegate?.inspectorDidChangeActiveWebView(id)
        notifyWebViewListChanged()

        if isDebug {
            print("🎯 Active WebView changed to: \(id)")
        }
    }

    public func getRegisteredWebViews() -> [WebViewInspectorInstance] {
        return withStateLock {
            pruneDeallocatedWebViewsLocked()
            return registrationOrder.compactMap { registeredWebViews[$0] }
        }
    }

    // MARK: - Inspector Control

    public func show() {
        #if canImport(UIKit)
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            let shouldShow: Bool = self.withStateLock {
                guard !self._isVisible else { return false }
                self._isVisible = true
                return true
            }
            guard shouldShow else { return }

            if self.overlayWindow == nil {
                self.overlayWindow = WebViewInspectorOverlayWindow(inspector: self)
            }

            self.overlayWindow?.show()
            self.isVisibleSubject.send(true)
            self.delegate?.inspectorDidChangeVisibility(true)

            if self.config.debugMode {
                print("👁️ Inspector shown")
            }
        }
        #else
        let shouldShow: Bool = withStateLock {
            guard !_isVisible else { return false }
            _isVisible = true
            return true
        }
        guard shouldShow else { return }
        isVisibleSubject.send(true)
        delegate?.inspectorDidChangeVisibility(true)
        #endif
    }

    public func hide() {
        cleanupElementHighlightOnHideOrDispose()

        #if canImport(UIKit)
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            let shouldHide: Bool = self.withStateLock {
                guard self._isVisible else { return false }
                self._isVisible = false
                return true
            }
            guard shouldHide else { return }

            self.overlayWindow?.hide()
            self.isVisibleSubject.send(false)
            self.delegate?.inspectorDidChangeVisibility(false)

            if self.config.debugMode {
                print("👁️ Inspector hidden")
            }
        }
        #else
        let shouldHide: Bool = withStateLock {
            guard _isVisible else { return false }
            _isVisible = false
            return true
        }
        guard shouldHide else { return }
        isVisibleSubject.send(false)
        delegate?.inspectorDidChangeVisibility(false)
        #endif
    }

    public func toggle() {
        if isVisible {
            hide()
        } else {
            show()
        }
    }

    public func enable() {
        let shouldEnable: Bool = withStateLock {
            guard !_isEnabled else { return false }
            _isEnabled = true
            return true
        }
        guard shouldEnable else { return }
        isEnabledSubject.send(true)
    }

    public func disable() {
        cleanupElementHighlightOnHideOrDispose()

        let wasVisible: Bool = withStateLock {
            _isEnabled = false
            return _isVisible
        }
        isEnabledSubject.send(false)
        if wasVisible {
            hide()
        }
    }

    public func toggleEnabled() {
        if isEnabled {
            disable()
        } else {
            enable()
        }
    }

    // MARK: - Internal Helpers

    internal func pruneDeallocatedWebViewsLocked() {
        let deadIds = registrationOrder.filter { registeredWebViews[$0]?.webView == nil }
        guard !deadIds.isEmpty else { return }
        for id in deadIds {
            registeredWebViews.removeValue(forKey: id)
            registrationOrder.removeAll { $0 == id }
            networkEnabledWebViews.remove(id)
            networkPausedWebViews.remove(id)
            preparedNetworkWebViews.remove(id)
            if _selectedElement?.webViewId == id {
                _selectedElement = nil
            }
            if _elementPickerWebViewId == id {
                _isElementPickerActive = false
                _elementPickerWebViewId = nil
            }
        }
        if let active = _activeWebViewId, registeredWebViews[active] == nil {
            _activeWebViewId = registrationOrder.first
            if let next = _activeWebViewId {
                registeredWebViews[next]?.isActive = true
            }
            let nextActive = _activeWebViewId
            DispatchQueue.main.async { [weak self] in
                self?.activeWebViewIdSubject.send(nextActive)
            }
        }
    }

    internal func notifyWebViewListChanged() {
        let current = getRegisteredWebViews()
        webViewsSubject.send(current)
    }

    internal static func urlWithoutFragment(_ url: String?) -> String? {
        guard let url = url, !url.isEmpty else { return nil }
        if let hashIndex = url.firstIndex(of: "#") {
            return String(url[..<hashIndex])
        }
        return url
    }
}

// MARK: - Error Types

public enum WebViewInspectorError: Error, LocalizedError, Equatable, Sendable {
    case noActiveWebView
    case scriptExecutionFailed(String)
    case invalidConfiguration
    case notInitialized

    public var errorDescription: String? {
        switch self {
        case .noActiveWebView:
            return "No active WebView available for script execution"
        case .scriptExecutionFailed(let message):
            return "Script execution failed: \(message)"
        case .invalidConfiguration:
            return "Invalid inspector configuration"
        case .notInitialized:
            return "WebViewInspector is not initialized"
        }
    }
}
