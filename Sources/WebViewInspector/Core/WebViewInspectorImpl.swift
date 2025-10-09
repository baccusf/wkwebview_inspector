//
//  WebViewInspectorImpl.swift
//  WebViewInspector
//
//  Core implementation of WebView Inspector
//

import Foundation
import WebKit

#if canImport(UIKit)
import UIKit
#endif

// MARK: - Inspector Implementation

/// Core implementation of WebView Inspector functionality
public class WebViewInspectorImpl: WebViewInspectorProtocol {

    // MARK: - Properties

    private var config: WebViewInspectorConfig = .development
    private var registeredWebViews: [String: WebViewInspectorInstance] = [:]
    private var activeWebViewId: String?
    private var consoleLogs: [WebViewInspectorConsoleMessage] = []

    #if canImport(UIKit)
    private var overlayWindow: WebViewInspectorOverlayWindow?
    #endif

    public weak var delegate: WebViewInspectorDelegate?

    public private(set) var isVisible: Bool = false

    // MARK: - Initialization

    public init() {}

    public func initialize(config: WebViewInspectorConfig) {
        self.config = config

        if config.debugMode {
            print("🚀 WebViewInspector initialized with debug mode enabled")
        }
    }

    // MARK: - WebView Management

    public func registerWebView(_ id: String, webView: AnyObject, url: String?) {
        let instance = WebViewInspectorInstance(
            id: id,
            webView: webView,
            url: url,
            isActive: activeWebViewId == id
        )

        registeredWebViews[id] = instance

        // Set as active if it's the first one
        if activeWebViewId == nil {
            setActiveWebView(id)
        }

        // Inject console monitoring script
        injectConsoleMonitoringScript(webView)

        notifyWebViewListChanged()

        if config.debugMode {
            print("📱 WebView registered: \(id) - \(url ?? "no URL")")
        }
    }

    public func unregisterWebView(_ id: String) {
        registeredWebViews.removeValue(forKey: id)

        // If this was the active WebView, select another one
        if activeWebViewId == id {
            activeWebViewId = registeredWebViews.keys.first
            if let newActiveId = activeWebViewId {
                delegate?.inspectorDidChangeActiveWebView(newActiveId)
            }
        }

        notifyWebViewListChanged()

        if config.debugMode {
            print("📱 WebView unregistered: \(id)")
        }
    }

    public func updateWebViewUrl(_ id: String, url: String?) {
        registeredWebViews[id]?.url = url

        notifyWebViewListChanged()

        if config.debugMode {
            print("📱 WebView URL updated: \(id) - \(url ?? "no URL")")
        }
    }

    public func setActiveWebView(_ id: String) {
        // Update active status for all WebViews
        for (webViewId, var instance) in registeredWebViews {
            instance.isActive = (webViewId == id)
            registeredWebViews[webViewId] = instance
        }

        activeWebViewId = id
        delegate?.inspectorDidChangeActiveWebView(id)
        notifyWebViewListChanged()

        if config.debugMode {
            print("🎯 Active WebView changed to: \(id)")
        }
    }

    public func getRegisteredWebViews() -> [WebViewInspectorInstance] {
        return Array(registeredWebViews.values)
    }

    // MARK: - Inspector Control

    public func show() {
        #if canImport(UIKit)
        guard !isVisible else { return }

        if overlayWindow == nil {
            overlayWindow = WebViewInspectorOverlayWindow(inspector: self)
        }

        overlayWindow?.show()
        isVisible = true
        delegate?.inspectorDidChangeVisibility(true)

        if config.debugMode {
            print("👁️ Inspector shown")
        }
        #endif
    }

    public func hide() {
        #if canImport(UIKit)
        guard isVisible else { return }

        overlayWindow?.hide()
        isVisible = false
        delegate?.inspectorDidChangeVisibility(false)

        if config.debugMode {
            print("👁️ Inspector hidden")
        }
        #endif
    }

    public func toggle() {
        if isVisible {
            hide()
        } else {
            show()
        }
    }

    // MARK: - Console Management

    public func addConsoleLog(_ webViewId: String, message: WebViewInspectorConsoleMessage) {
        consoleLogs.append(message)

        // Limit console logs
        if consoleLogs.count > config.maxConsoleLogCount {
            consoleLogs.removeFirst(consoleLogs.count - config.maxConsoleLogCount)
        }

        // Notify delegate
        delegate?.inspectorDidUpdateConsoleLogs(consoleLogs)
        config.onConsoleLog?(message)

        #if canImport(UIKit)
        // Update UI
        DispatchQueue.main.async {
            self.overlayWindow?.updateConsoleLogs()
        }
        #endif

        if config.debugMode {
            print("📝 Console log added: [\(message.level.displayText)] \(message.message)")
        }
    }

#if canImport(UIKit)
    private func notifyWebViewListChanged() {
        DispatchQueue.main.async {
            self.overlayWindow?.updateWebViewSelector()
        }
    }
#else
    private func notifyWebViewListChanged() {}
#endif

    public func clearConsoleLogs() {
        consoleLogs.removeAll()
        delegate?.inspectorDidUpdateConsoleLogs(consoleLogs)

        #if canImport(UIKit)
        DispatchQueue.main.async {
            self.overlayWindow?.updateConsoleLogs()
        }
        #endif

        if config.debugMode {
            print("🗑️ Console logs cleared")
        }
    }

    public func getConsoleLogs() -> [WebViewInspectorConsoleMessage] {
        return consoleLogs
    }

    // MARK: - Script Execution

    public func executeScript(_ script: String) async throws -> String? {
        guard let activeId = activeWebViewId,
              let instance = registeredWebViews[activeId],
              let webView = instance.webView as? WKWebView else {
            throw WebViewInspectorError.noActiveWebView
        }

        var processedScript = script

        // Normalize Unicode quotes if enabled
        if config.enableUnicodeQuoteNormalization {
            processedScript = normalizeUnicodeQuotes(processedScript)
        }

        // Encode script if needed
        if config.enableBase64ScriptEncoding {
            processedScript = encodeScriptAsBase64(processedScript)
        }

        // Wrap script for safe execution
        let wrappedScript = wrapScriptForExecution(processedScript)

        do {
            let result = try await webView.evaluateJavaScript(wrappedScript)
            let resultString = stringifyResult(result ?? "")

            // Add to script history if enabled
            if config.enableScriptHistory {
                WebViewInspectorScriptHistoryManager().addScript(script)
            }

            // Auto-log result if enabled
            if config.enableAutoResultLogging && !resultString.isEmpty {
                let logMessage = WebViewInspectorConsoleMessage(
                    webViewId: activeId,
                    level: .log,
                    message: "Script result: \(resultString)",
                    timestamp: Date()
                )
                addConsoleLog(activeId, message: logMessage)
            }

            // Notify callbacks
            config.onScriptExecuted?(script, activeId)
            delegate?.inspectorDidExecuteScript(script, result: resultString, error: nil)

            if config.debugMode {
                print("⚡ Script executed successfully: \(script.prefix(50))...")
            }

            return resultString

        } catch {
            config.onError?(error, activeId)
            delegate?.inspectorDidExecuteScript(script, result: nil, error: error)

            if config.debugMode {
                print("❌ Script execution failed: \(error.localizedDescription)")
            }

            throw error
        }
    }

    public func executeScript(_ script: String, completion: @escaping (String?, Error?) -> Void) {
        Task {
            do {
                let result = try await executeScript(script)
                completion(result, nil)
            } catch {
                completion(nil, error)
            }
        }
    }

    // MARK: - Private Methods

    private func injectConsoleMonitoringScript(_ webView: AnyObject) {
        guard let wkWebView = webView as? WKWebView else { return }

        let script = """
        (function() {
            const originalLog = console.log;
            const originalWarn = console.warn;
            const originalError = console.error;
            const originalInfo = console.info;

            console.log = function(...args) {
                originalLog.apply(console, args);
                webkit.messageHandlers.consoleLog.postMessage({
                    level: 'log',
                    message: args.join(' '),
                    timestamp: Date.now()
                });
            };

            console.warn = function(...args) {
                originalWarn.apply(console, args);
                webkit.messageHandlers.consoleLog.postMessage({
                    level: 'warning',
                    message: args.join(' '),
                    timestamp: Date.now()
                });
            };

            console.error = function(...args) {
                originalError.apply(console, args);
                webkit.messageHandlers.consoleLog.postMessage({
                    level: 'error',
                    message: args.join(' '),
                    timestamp: Date.now()
                });
            };

            console.info = function(...args) {
                originalInfo.apply(console, args);
                webkit.messageHandlers.consoleLog.postMessage({
                    level: 'info',
                    message: args.join(' '),
                    timestamp: Date.now()
                });
            };
        })();
        """

        let userScript = WKUserScript(source: script, injectionTime: .atDocumentStart, forMainFrameOnly: false)
        wkWebView.configuration.userContentController.addUserScript(userScript)

        // Add message handler for console logs
        wkWebView.configuration.userContentController.add(ConsoleMessageHandler(inspector: self), name: "consoleLog")
    }

    private func normalizeUnicodeQuotes(_ script: String) -> String {
        return script
            .replacingOccurrences(of: "\u{201C}", with: "\"") // Left double quotation mark
            .replacingOccurrences(of: "\u{201D}", with: "\"") // Right double quotation mark
            .replacingOccurrences(of: "\u{2018}", with: "'")  // Left single quotation mark
            .replacingOccurrences(of: "\u{2019}", with: "'")  // Right single quotation mark
    }

    private func encodeScriptAsBase64(_ script: String) -> String {
        guard let data = script.data(using: .utf8) else { return script }
        let base64 = data.base64EncodedString()
        return "eval(atob('\(base64)'))"
    }

    private func wrapScriptForExecution(_ script: String) -> String {
        return """
        (function() {
            try {
                const result = \(script);
                return result;
            } catch (error) {
                throw new Error('Script execution failed: ' + error.message);
            }
        })();
        """
    }

    private func stringifyResult(_ result: Any) -> String {
        if let string = result as? String {
            return string
        } else if let number = result as? NSNumber {
            return number.stringValue
        } else if result is NSNull {
            return "null"
        } else {
            return String(describing: result)
        }
    }
}

// MARK: - Console Message Handler

private class ConsoleMessageHandler: NSObject, WKScriptMessageHandler {
    weak var inspector: WebViewInspectorImpl?

    init(inspector: WebViewInspectorImpl) {
        self.inspector = inspector
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let messageBody = message.body as? [String: Any],
              let levelString = messageBody["level"] as? String,
              let messageText = messageBody["message"] as? String,
              let level = WebViewInspectorConsoleLevel(rawValue: levelString) else {
            return
        }

        let consoleMessage = WebViewInspectorConsoleMessage(
            webViewId: "unknown", // Will be updated by the inspector
            level: level,
            message: messageText,
            timestamp: Date()
        )

        inspector?.addConsoleLog("unknown", message: consoleMessage)
    }
}

// MARK: - Error Types

public enum WebViewInspectorError: Error, LocalizedError {
    case noActiveWebView
    case scriptExecutionFailed(String)
    case invalidConfiguration

    public var errorDescription: String? {
        switch self {
        case .noActiveWebView:
            return "No active WebView available for script execution"
        case .scriptExecutionFailed(let message):
            return "Script execution failed: \(message)"
        case .invalidConfiguration:
            return "Invalid inspector configuration"
        }
    }
}
