//
//  WebViewInspectorImpl.swift
//  WebViewInspector
//
//  Core implementation of WebView Inspector with reactive Combine publishers,
//  safe JS execution, per-WebView console/network hooks, and clean lifecycle.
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

    private static let consoleHandlerName = "__wkWebViewInspectorConsole"
    private static let consoleUserScriptMarker = "/* __WK_WEBVIEW_INSPECTOR_CONSOLE_HOOK__ */"

    // MARK: - State Properties

    public private(set) var config: WebViewInspectorConfig = .development
    public private(set) var activeWebViewId: String?
    public private(set) var isVisible: Bool = false
    public private(set) var isEnabled: Bool = false
    public private(set) var isNetworkAutoStartEnabled: Bool = false

    private var registeredWebViews: [String: WebViewInspectorInstance] = [:]
    private var registrationOrder: [String] = []
    private var consoleLogs: [WebViewInspectorConsoleMessage] = []
    private var networkLogs: [WebViewInspectorNetworkLog] = []
    private var networkEnabledWebViews: Set<String> = []
    private var networkPausedWebViews: Set<String> = []
    private var preparedNetworkWebViews: Set<String> = []
    private var isDisposed: Bool = false

    public let scriptHistoryManager: WebViewInspectorScriptHistoryManager

    #if canImport(UIKit)
    private var overlayWindow: WebViewInspectorOverlayWindow?
    #endif

    public weak var delegate: WebViewInspectorDelegate?

    // MARK: - Combine Subjects

    private let consoleLogsSubject = CurrentValueSubject<[WebViewInspectorConsoleMessage], Never>([])
    private let networkLogsSubject = CurrentValueSubject<[WebViewInspectorNetworkLog], Never>([])
    private let networkAutoStartSubject = CurrentValueSubject<Bool, Never>(false)
    private let activeWebViewIdSubject = CurrentValueSubject<String?, Never>(nil)
    private let isVisibleSubject = CurrentValueSubject<Bool, Never>(false)
    private let isEnabledSubject = CurrentValueSubject<Bool, Never>(false)
    private let webViewsSubject = CurrentValueSubject<[WebViewInspectorInstance], Never>([])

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

    // MARK: - Initialization

    public init(
        scriptHistoryManager: WebViewInspectorScriptHistoryManager = WebViewInspectorScriptHistoryManager(
            maxHistoryCount: 15,
            includeDefaultSnippets: true
        )
    ) {
        self.scriptHistoryManager = scriptHistoryManager
    }

    public func initialize(config: WebViewInspectorConfig) {
        self.isDisposed = false
        self.config = config
        self.scriptHistoryManager.maxHistoryCount = config.maxScriptHistoryCount
        self.isNetworkAutoStartEnabled = config.enableNetworkMonitoring
        self.networkAutoStartSubject.send(config.enableNetworkMonitoring)

        if config.debugMode {
            print("🚀 WebViewInspector initialized (networkAutoStart: \(config.enableNetworkMonitoring))")
        }
    }

    public func dispose() {
        guard !isDisposed else { return }
        isDisposed = true

        #if canImport(UIKit)
        DispatchQueue.main.async { [weak self] in
            self?.overlayWindow?.hide()
            self?.overlayWindow = nil
        }
        #endif

        hide()

        let webViewIds = Array(registeredWebViews.keys)
        for id in webViewIds {
            if let wkWebView = registeredWebViews[id]?.wkWebView {
                Task { @MainActor in
                    self.cleanupConsoleHook(from: wkWebView)
                    await WebViewInspectorNetworkService.uninstallHook(webView: wkWebView)
                }
            }
        }

        registeredWebViews.removeAll()
        registrationOrder.removeAll()
        networkEnabledWebViews.removeAll()
        networkPausedWebViews.removeAll()
        preparedNetworkWebViews.removeAll()
        activeWebViewId = nil
        isEnabled = false
        isVisible = false

        activeWebViewIdSubject.send(nil)
        isEnabledSubject.send(false)
        isVisibleSubject.send(false)
        webViewsSubject.send([])
    }

    // MARK: - Pre-Creation WKWebViewConfiguration Preparation

    @MainActor
    public func prepareConfiguration(
        _ configuration: WKWebViewConfiguration,
        webViewId: String,
        enableNetworkMonitoring: Bool? = nil
    ) {
        installConsoleHook(on: configuration.userContentController, webViewId: webViewId)

        let shouldEnableNetwork = enableNetworkMonitoring ?? isNetworkAutoStartEnabled
        if shouldEnableNetwork {
            preparedNetworkWebViews.insert(webViewId)
            networkEnabledWebViews.insert(webViewId)
            networkPausedWebViews.remove(webViewId)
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
        pruneDeallocatedWebViews()

        let resolvedUrl: String?
        if let explicitUrl = url {
            resolvedUrl = explicitUrl
        } else if Thread.isMainThread, let wk = webView as? WKWebView {
            resolvedUrl = MainActor.assumeIsolated { wk.url?.absoluteString }
        } else {
            resolvedUrl = nil
        }
        let isFirst = activeWebViewId == nil
        let instance = WebViewInspectorInstance(
            id: id,
            webView: webView,
            url: resolvedUrl,
            isActive: isFirst || activeWebViewId == id
        )

        if registeredWebViews[id] == nil {
            registrationOrder.append(id)
        }
        registeredWebViews[id] = instance

        if isFirst {
            activeWebViewId = id
            activeWebViewIdSubject.send(id)
            delegate?.inspectorDidChangeActiveWebView(id)
        }

        if !isEnabled {
            isEnabled = true
            isEnabledSubject.send(true)
        }

        if let wkWebView = webView as? WKWebView {
            Task { @MainActor [weak self, weak wkWebView] in
                guard let self = self, let wkWebView = wkWebView else { return }
                self.injectConsoleMonitoringScript(wkWebView, webViewId: id)
            }
        }

        notifyWebViewListChanged()

        // Determine whether network monitoring should start immediately (independent of overlay visibility)
        let shouldStartNetwork: Bool
        if let explicit = enableNetworkMonitoring {
            shouldStartNetwork = explicit
            if !explicit {
                networkPausedWebViews.insert(id)
                networkEnabledWebViews.remove(id)
            }
        } else {
            shouldStartNetwork = isNetworkAutoStartEnabled || preparedNetworkWebViews.contains(id)
        }

        if shouldStartNetwork {
            networkPausedWebViews.remove(id)
            networkEnabledWebViews.insert(id)
            if webView is WKWebView {
                Task { [weak self] in
                    await self?.enableNetworkMonitoring(for: id)
                }
            }
        }

        if config.debugMode {
            print("📱 WebView registered: \(id) - \(resolvedUrl ?? "no URL") (network: \(shouldStartNetwork))")
        }
    }

    public func unregisterWebView(_ id: String) {
        if let wkWebView = registeredWebViews[id]?.wkWebView {
            Task { @MainActor [weak self, weak wkWebView] in
                guard let wkWebView = wkWebView else { return }
                self?.cleanupConsoleHook(from: wkWebView)
                await WebViewInspectorNetworkService.uninstallHook(webView: wkWebView)
            }
        }

        registeredWebViews.removeValue(forKey: id)
        registrationOrder.removeAll { $0 == id }
        networkEnabledWebViews.remove(id)
        networkPausedWebViews.remove(id)
        preparedNetworkWebViews.remove(id)

        if activeWebViewId == id {
            let nextActive = registrationOrder.first { registeredWebViews[$0]?.webView != nil }
            activeWebViewId = nextActive
            if let nextId = nextActive {
                registeredWebViews[nextId]?.isActive = true
                delegate?.inspectorDidChangeActiveWebView(nextId)
            }
            activeWebViewIdSubject.send(nextActive)
        }

        notifyWebViewListChanged()

        if config.debugMode {
            print("📱 WebView unregistered: \(id)")
        }
    }

    public func updateWebViewUrl(_ id: String, url: String?) {
        guard registeredWebViews[id] != nil else { return }
        registeredWebViews[id]?.url = url
        notifyWebViewListChanged()

        if networkEnabledWebViews.contains(id) ||
            (isNetworkAutoStartEnabled && !networkPausedWebViews.contains(id)) {
            if registeredWebViews[id]?.wkWebView != nil {
                Task { [weak self] in
                    await self?.enableNetworkMonitoring(for: id)
                }
            }
        }

        if config.debugMode {
            print("📱 WebView URL updated: \(id) - \(url ?? "no URL")")
        }
    }

    public func setActiveWebView(_ id: String) {
        guard registeredWebViews[id] != nil else { return }

        for key in registeredWebViews.keys {
            registeredWebViews[key]?.isActive = (key == id)
        }

        activeWebViewId = id
        activeWebViewIdSubject.send(id)
        delegate?.inspectorDidChangeActiveWebView(id)
        notifyWebViewListChanged()

        if config.debugMode {
            print("🎯 Active WebView changed to: \(id)")
        }
    }

    public func getRegisteredWebViews() -> [WebViewInspectorInstance] {
        pruneDeallocatedWebViews()
        return registrationOrder.compactMap { registeredWebViews[$0] }
    }

    // MARK: - Inspector Control

    public func show() {
        #if canImport(UIKit)
        DispatchQueue.main.async { [weak self] in
            guard let self = self, !self.isVisible else { return }

            if self.overlayWindow == nil {
                self.overlayWindow = WebViewInspectorOverlayWindow(inspector: self)
            }

            self.overlayWindow?.show()
            self.isVisible = true
            self.isVisibleSubject.send(true)
            self.delegate?.inspectorDidChangeVisibility(true)

            if self.config.debugMode {
                print("👁️ Inspector shown")
            }
        }
        #else
        guard !isVisible else { return }
        isVisible = true
        isVisibleSubject.send(true)
        delegate?.inspectorDidChangeVisibility(true)
        #endif
    }

    public func hide() {
        #if canImport(UIKit)
        DispatchQueue.main.async { [weak self] in
            guard let self = self, self.isVisible else { return }

            self.overlayWindow?.hide()
            self.isVisible = false
            self.isVisibleSubject.send(false)
            self.delegate?.inspectorDidChangeVisibility(false)

            if self.config.debugMode {
                print("👁️ Inspector hidden")
            }
        }
        #else
        guard isVisible else { return }
        isVisible = false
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
        guard !isEnabled else { return }
        isEnabled = true
        isEnabledSubject.send(true)
    }

    public func disable() {
        isEnabled = false
        isEnabledSubject.send(false)
        if isVisible {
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

    // MARK: - Console Management

    public func addConsoleLog(_ webViewId: String, message: WebViewInspectorConsoleMessage) {
        addConsoleLogs(webViewId, messages: [message])
    }

    public func addConsoleLogs(_ webViewId: String, messages: [WebViewInspectorConsoleMessage]) {
        guard !messages.isEmpty else { return }

        for message in messages {
            let resolved = message.webViewId.isEmpty
                ? WebViewInspectorConsoleMessage(
                    id: message.id,
                    webViewId: webViewId,
                    level: message.level,
                    message: message.message,
                    source: message.source,
                    line: message.line,
                    timestamp: message.timestamp
                )
                : message
            consoleLogs.insert(resolved, at: 0)
        }

        if consoleLogs.count > config.maxConsoleLogCount {
            consoleLogs.removeLast(consoleLogs.count - config.maxConsoleLogCount)
        }

        consoleLogsSubject.send(consoleLogs)
        delegate?.inspectorDidUpdateConsoleLogs(consoleLogs)

        if let callback = config.onConsoleLog {
            for message in messages {
                callback(message)
            }
        }

        #if canImport(UIKit)
        DispatchQueue.main.async { [weak self] in
            self?.overlayWindow?.updateConsoleLogs()
        }
        #endif
    }

    public func clearConsoleLogs() {
        consoleLogs.removeAll()
        consoleLogsSubject.send(consoleLogs)
        delegate?.inspectorDidUpdateConsoleLogs(consoleLogs)

        #if canImport(UIKit)
        DispatchQueue.main.async { [weak self] in
            self?.overlayWindow?.updateConsoleLogs()
        }
        #endif
    }

    public func getConsoleLogs() -> [WebViewInspectorConsoleMessage] {
        return consoleLogs
    }

    // MARK: - Network Monitoring

    public func addNetworkLog(_ log: WebViewInspectorNetworkLog) {
        networkLogs.insert(log, at: 0)
        if networkLogs.count > config.maxNetworkLogCount {
            networkLogs.removeLast(networkLogs.count - config.maxNetworkLogCount)
        }

        networkLogsSubject.send(networkLogs)
        delegate?.inspectorDidUpdateNetworkLogs(networkLogs)
        config.onNetworkLog?(log)
    }

    public func clearNetworkLogs() {
        networkLogs.removeAll()
        networkLogsSubject.send(networkLogs)
        delegate?.inspectorDidUpdateNetworkLogs(networkLogs)
    }

    public func getNetworkLogs() -> [WebViewInspectorNetworkLog] {
        return networkLogs
    }

    public func isNetworkMonitoringEnabled(for webViewId: String) -> Bool {
        guard !webViewId.isEmpty else { return false }
        return networkEnabledWebViews.contains(webViewId)
    }

    @discardableResult
    public func enableNetworkMonitoring(for webViewId: String) async -> Bool {
        guard let instance = registeredWebViews[webViewId] else {
            return false
        }

        networkPausedWebViews.remove(webViewId)
        networkEnabledWebViews.insert(webViewId)

        guard let wkWebView = instance.wkWebView else {
            return true
        }

        return await WebViewInspectorNetworkService.installHook(
            webViewId: webViewId,
            webView: wkWebView,
            onLog: { [weak self] log in
                self?.addNetworkLog(log)
            }
        )
    }

    @discardableResult
    public func disableNetworkMonitoring(for webViewId: String) async -> Bool {
        networkEnabledWebViews.remove(webViewId)
        preparedNetworkWebViews.remove(webViewId)
        if !webViewId.isEmpty {
            networkPausedWebViews.insert(webViewId)
        }

        guard let wkWebView = registeredWebViews[webViewId]?.wkWebView else {
            return registeredWebViews[webViewId] != nil
        }

        return await WebViewInspectorNetworkService.uninstallHook(webView: wkWebView)
    }

    public func setNetworkAutoStart(_ enabled: Bool) {
        guard isNetworkAutoStartEnabled != enabled else { return }
        isNetworkAutoStartEnabled = enabled
        if enabled {
            networkPausedWebViews.removeAll()
        }
        networkAutoStartSubject.send(enabled)
    }

    // MARK: - Script Execution

    public func executeScript(_ script: String) async throws -> String? {
        guard let activeId = activeWebViewId,
              let instance = registeredWebViews[activeId],
              let webView = instance.wkWebView else {
            throw WebViewInspectorError.noActiveWebView
        }

        let trimmed = script.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        // Save to script history if enabled
        if config.enableScriptHistory {
            scriptHistoryManager.addScript(trimmed)
        }

        // Always log user input `> script` BEFORE evaluation so ordering is deterministic
        let inputLog = WebViewInspectorConsoleMessage(
            webViewId: activeId,
            level: .log,
            message: "> \(script)",
            timestamp: Date()
        )
        addConsoleLog(activeId, message: inputLog)

        var processedScript = script
        if config.enableUnicodeQuoteNormalization {
            processedScript = WebViewInspectorScriptUtils.normalizeUnicodeQuotes(processedScript)
        }

        let safeScript = WebViewInspectorScriptUtils.wrapScriptForSafeSerialization(processedScript)
        let finalScript = config.enableBase64ScriptEncoding
            ? WebViewInspectorScriptUtils.encodeScriptAsBase64Wrapper(safeScript)
            : safeScript

        do {
            let outcome = try await evaluateOnMain(webView: webView, script: finalScript)

            switch outcome {
            case .executionError(let errMsg):
                let error = WebViewInspectorError.scriptExecutionFailed(errMsg)
                addConsoleLog(
                    activeId,
                    message: WebViewInspectorConsoleMessage(
                        webViewId: activeId,
                        level: .error,
                        message: ">> Error: \(errMsg)",
                        source: "WebViewInspector",
                        line: 0,
                        timestamp: Date()
                    )
                )
                config.onError?(error, activeId)
                delegate?.inspectorDidExecuteScript(script, result: nil, error: error)
                return nil

            case .formatted(let formattedResult):
                if config.enableAutoResultLogging {
                    addConsoleLog(
                        activeId,
                        message: WebViewInspectorConsoleMessage(
                            webViewId: activeId,
                            level: .log,
                            message: ">> \(formattedResult)",
                            timestamp: Date()
                        )
                    )
                }

                config.onScriptExecuted?(script, activeId)
                delegate?.inspectorDidExecuteScript(script, result: formattedResult, error: nil)
                return formattedResult
            }
        } catch {
            let enhanced = WebViewInspectorScriptUtils.createEnhancedErrorMessage(
                originalError: error.localizedDescription,
                script: script
            )
            addConsoleLog(
                activeId,
                message: WebViewInspectorConsoleMessage(
                    webViewId: activeId,
                    level: .error,
                    message: enhanced,
                    source: "WebViewInspector",
                    line: 0,
                    timestamp: Date()
                )
            )
            config.onError?(error, activeId)
            delegate?.inspectorDidExecuteScript(script, result: nil, error: error)
            throw error
        }
    }

    public func executeScript(_ script: String, completion: @escaping @Sendable (String?, Error?) -> Void) {
        Task {
            do {
                let result = try await executeScript(script)
                completion(result, nil)
            } catch {
                completion(nil, error)
            }
        }
    }

    // MARK: - Private Helpers

    private enum ScriptEvaluationOutcome: Sendable {
        case executionError(String)
        case formatted(String)
    }

    @MainActor
    private func evaluateOnMain(webView: WKWebView, script: String) async throws -> ScriptEvaluationOutcome {
        let rawResult = try await webView.evaluateJavaScript(script)
        if let dict = rawResult as? [String: Any],
           let type = dict["type"] as? String,
           type == "EXECUTION_ERROR" {
            return .executionError(dict["error"] as? String ?? "Unknown error")
        }
        return .formatted(WebViewInspectorScriptUtils.formatEvaluationResult(rawResult))
    }

    private func pruneDeallocatedWebViews() {
        let deadIds = registrationOrder.filter { registeredWebViews[$0]?.webView == nil }
        guard !deadIds.isEmpty else { return }
        for id in deadIds {
            registeredWebViews.removeValue(forKey: id)
            registrationOrder.removeAll { $0 == id }
            networkEnabledWebViews.remove(id)
            networkPausedWebViews.remove(id)
            preparedNetworkWebViews.remove(id)
        }
        if let active = activeWebViewId, registeredWebViews[active] == nil {
            activeWebViewId = registrationOrder.first
            if let next = activeWebViewId {
                registeredWebViews[next]?.isActive = true
            }
            activeWebViewIdSubject.send(activeWebViewId)
        }
    }

    private func notifyWebViewListChanged() {
        let current = getRegisteredWebViews()
        webViewsSubject.send(current)
        #if canImport(UIKit)
        DispatchQueue.main.async { [weak self] in
            self?.overlayWindow?.updateWebViewSelector()
        }
        #endif
    }

    // MARK: - Console Hook Injection & Cleanup

    @MainActor
    private func installConsoleHook(on controller: WKUserContentController, webViewId: String) {
        let script = buildConsoleMonitoringScript()

        // Remove any existing inspector console handler & scripts before re-adding
        controller.removeScriptMessageHandler(forName: Self.consoleHandlerName)
        removeConsoleUserScripts(from: controller)

        let userScript = WKUserScript(
            source: script,
            injectionTime: .atDocumentStart,
            forMainFrameOnly: false
        )
        controller.addUserScript(userScript)
        controller.add(
            ConsoleMessageHandler(inspector: self, webViewId: webViewId),
            name: Self.consoleHandlerName
        )
    }

    @MainActor
    private func injectConsoleMonitoringScript(_ wkWebView: WKWebView, webViewId: String) {
        installConsoleHook(on: wkWebView.configuration.userContentController, webViewId: webViewId)
        // Also evaluate immediately for already-loaded documents
        wkWebView.evaluateJavaScript(buildConsoleMonitoringScript(), completionHandler: nil)
    }

    @MainActor
    private func cleanupConsoleHook(from wkWebView: WKWebView) {
        let controller = wkWebView.configuration.userContentController
        controller.removeScriptMessageHandler(forName: Self.consoleHandlerName)
        removeConsoleUserScripts(from: controller)
    }

    @MainActor
    private func removeConsoleUserScripts(from controller: WKUserContentController) {
        let existing = controller.userScripts
        let preserved = existing.filter { !$0.source.contains(Self.consoleUserScriptMarker) }
        guard preserved.count != existing.count else { return }
        controller.removeAllUserScripts()
        for script in preserved {
            controller.addUserScript(script)
        }
    }

    private func buildConsoleMonitoringScript() -> String {
        return """
        \(Self.consoleUserScriptMarker)
        (function() {
            if (window.__wkWebViewInspectorConsoleHooked) {
                return;
            }
            window.__wkWebViewInspectorConsoleHooked = true;
            var HANDLER = '\(Self.consoleHandlerName)';

            function formatArg(arg) {
                if (arg === undefined) return 'undefined';
                if (arg === null) return 'null';
                if (typeof arg === 'string') return arg;
                if (typeof arg === 'object') {
                    try {
                        var seen = new WeakSet();
                        return JSON.stringify(arg, function(_, val) {
                            if (typeof val === 'object' && val !== null) {
                                if (seen.has(val)) return '[Circular]';
                                seen.add(val);
                            }
                            return val;
                        });
                    } catch (_) {
                        return String(arg);
                    }
                }
                return String(arg);
            }

            function post(level, args) {
                try {
                    if (window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers[HANDLER]) {
                        var parts = [];
                        for (var i = 0; i < args.length; i++) {
                            parts.push(formatArg(args[i]));
                        }
                        window.webkit.messageHandlers[HANDLER].postMessage({
                            level: level,
                            message: parts.join(' '),
                            timestamp: Date.now()
                        });
                    }
                } catch (_) {}
            }

            var levels = [
                ['log', 'log'],
                ['warn', 'warning'],
                ['error', 'error'],
                ['info', 'info'],
                ['debug', 'debug']
            ];

            for (var i = 0; i < levels.length; i++) {
                (function(fnName, levelName) {
                    var orig = console[fnName];
                    if (typeof orig !== 'function') return;
                    console[fnName] = function() {
                        orig.apply(console, arguments);
                        post(levelName, arguments);
                    };
                })(levels[i][0], levels[i][1]);
            }
        })();
        """
    }
}

// MARK: - Console Message Handler

private final class ConsoleMessageHandler: NSObject, WKScriptMessageHandler {
    private weak var inspector: WebViewInspectorImpl?
    private let webViewId: String

    init(inspector: WebViewInspectorImpl, webViewId: String) {
        self.inspector = inspector
        self.webViewId = webViewId
        super.init()
    }

    func userContentController(
        _ userContentController: WKUserContentController,
        didReceive message: WKScriptMessage
    ) {
        guard let messageBody = message.body as? [String: Any],
              let levelString = messageBody["level"] as? String,
              let messageText = messageBody["message"] as? String,
              let level = WebViewInspectorConsoleLevel(rawValue: levelString) else {
            return
        }

        let timestamp: Date
        if let ms = messageBody["timestamp"] as? Double {
            timestamp = Date(timeIntervalSince1970: ms / 1000.0)
        } else {
            timestamp = Date()
        }

        let consoleMessage = WebViewInspectorConsoleMessage(
            webViewId: webViewId,
            level: level,
            message: messageText,
            timestamp: timestamp
        )

        inspector?.addConsoleLog(webViewId, message: consoleMessage)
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
