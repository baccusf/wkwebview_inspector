//
//  WebViewInspectorImpl+Console.swift
//  WebViewInspector
//
//  Console log buffering, WKUserContentController console hook injection,
//  and safe JavaScript evaluation for WebViewInspectorImpl.
//

import Foundation
import WebKit

extension WebViewInspectorImpl {

    // MARK: - Console Management

    public func addConsoleLog(_ webViewId: String, message: WebViewInspectorConsoleMessage) {
        addConsoleLogs(webViewId, messages: [message])
    }

    public func addConsoleLogs(_ webViewId: String, messages: [WebViewInspectorConsoleMessage]) {
        guard !messages.isEmpty else { return }

        var snapshot: [WebViewInspectorConsoleMessage] = []
        var callback: ((WebViewInspectorConsoleMessage) -> Void)?

        withStateLock {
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

            if consoleLogs.count > _config.maxConsoleLogCount {
                consoleLogs.removeLast(consoleLogs.count - _config.maxConsoleLogCount)
            }

            snapshot = consoleLogs
            callback = _config.onConsoleLog
        }

        consoleLogsSubject.send(snapshot)
        delegate?.inspectorDidUpdateConsoleLogs(snapshot)

        if let callback = callback {
            for message in messages {
                callback(message)
            }
        }
    }

    public func clearConsoleLogs() {
        let snapshot: [WebViewInspectorConsoleMessage] = withStateLock {
            consoleLogs.removeAll()
            return consoleLogs
        }
        consoleLogsSubject.send(snapshot)
        delegate?.inspectorDidUpdateConsoleLogs(snapshot)
    }

    public func getConsoleLogs() -> [WebViewInspectorConsoleMessage] {
        return withStateLock { consoleLogs }
    }

    // MARK: - Script Execution

    public func executeScript(_ script: String) async throws -> String? {
        let context: (activeId: String, webView: WKWebView, cfg: WebViewInspectorConfig)? = withStateLock {
            guard let activeId = _activeWebViewId,
                  let instance = registeredWebViews[activeId],
                  let webView = instance.wkWebView else {
                return nil
            }
            return (activeId, webView, _config)
        }

        guard let (activeId, webView, cfg) = context else {
            throw WebViewInspectorError.noActiveWebView
        }

        let trimmed = script.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        if cfg.enableScriptHistory {
            scriptHistoryManager.addScript(trimmed)
        }

        let inputLog = WebViewInspectorConsoleMessage(
            webViewId: activeId,
            level: .log,
            message: "> \(script)",
            timestamp: Date()
        )
        addConsoleLog(activeId, message: inputLog)

        var processedScript = script
        if cfg.enableUnicodeQuoteNormalization {
            processedScript = WebViewInspectorScriptUtils.normalizeUnicodeQuotes(processedScript)
        }

        let safeScript = WebViewInspectorScriptUtils.wrapScriptForSafeSerialization(processedScript)
        let finalScript = cfg.enableBase64ScriptEncoding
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
                cfg.onError?(error, activeId)
                delegate?.inspectorDidExecuteScript(script, result: nil, error: error)
                return nil

            case .formatted(let formattedResult):
                if cfg.enableAutoResultLogging {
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

                cfg.onScriptExecuted?(script, activeId)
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
            cfg.onError?(error, activeId)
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

    // MARK: - Private Evaluation Helper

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

    // MARK: - Console Hook Injection & Cleanup

    @MainActor
    internal func installConsoleHook(on controller: WKUserContentController, webViewId: String) {
        let script = buildConsoleMonitoringScript()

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
    internal func injectConsoleMonitoringScript(_ wkWebView: WKWebView, webViewId: String) {
        installConsoleHook(on: wkWebView.configuration.userContentController, webViewId: webViewId)
        wkWebView.evaluateJavaScript(buildConsoleMonitoringScript(), completionHandler: nil)
    }

    @MainActor
    internal func cleanupConsoleHook(from wkWebView: WKWebView) {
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
