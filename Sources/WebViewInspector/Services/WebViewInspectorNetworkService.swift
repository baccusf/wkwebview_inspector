//
//  WebViewInspectorNetworkService.swift
//  WebViewInspector
//
//  Opt-in JavaScript network interceptor for capturing WKWebView fetch & XHR traffic,
//  supporting AT_DOCUMENT_START injection, pre-load WKWebViewConfiguration preparation,
//  and clean uninstall/restore without touching host app WKUserScripts.
//

import Foundation
import WebKit

/// Opt-in JavaScript network interceptor for capturing WKWebView `fetch` and `XMLHttpRequest`.
public enum WebViewInspectorNetworkService {

    /// `WKScriptMessageHandler` name used by the network interceptor.
    public static let jsHandlerName = "__wkWebViewInspectorNetwork"

    /// Unique marker embedded in the `WKUserScript` so `uninstallHook` removes only
    /// inspector scripts while preserving all host-app `WKUserScript`s.
    public static let userScriptMarker = "/* __WK_WEBVIEW_INSPECTOR_NET_HOOK__ */"

    /// Default maximum character length kept for captured request/response bodies.
    public static let defaultMaxBodyLength = 8192

    // MARK: - Weak Handler Proxy

    private final class WeakNetworkMessageHandler: NSObject, WKScriptMessageHandler {
        let webViewId: String
        let onLog: (WebViewInspectorNetworkLog) -> Void

        init(webViewId: String, onLog: @escaping (WebViewInspectorNetworkLog) -> Void) {
            self.webViewId = webViewId
            self.onLog = onLog
            super.init()
        }

        func userContentController(
            _ userContentController: WKUserContentController,
            didReceive message: WKScriptMessage
        ) {
            guard let body = message.body as? [String: Any] else { return }
            let log = WebViewInspectorNetworkLog.fromJsPayload(webViewId: webViewId, payload: body)
            onLog(log)
        }
    }

    // MARK: - Pre-Creation Configuration Preparation

    /// Prepares a `WKWebViewConfiguration` *before* constructing `WKWebView` so that
    /// even the very first `fetch`/`XHR` request during initial page load is captured.
    @MainActor
    public static func prepareConfiguration(
        _ configuration: WKWebViewConfiguration,
        webViewId: String,
        onLog: @escaping (WebViewInspectorNetworkLog) -> Void,
        maxBodyLength: Int = defaultMaxBodyLength
    ) {
        let controller = configuration.userContentController
        let script = buildHookScript(maxBodyLength: maxBodyLength)

        controller.removeScriptMessageHandler(forName: jsHandlerName)
        controller.add(WeakNetworkMessageHandler(webViewId: webViewId, onLog: onLog), name: jsHandlerName)

        replaceInspectorUserScript(on: controller, with: script)
    }

    // MARK: - Runtime Install / Uninstall

    /// Installs the JS message handler, registers an `AT_DOCUMENT_START` `WKUserScript`
    /// for future navigations/reloads, and evaluates the hook on the currently loaded page.
    @MainActor
    @discardableResult
    public static func installHook(
        webViewId: String,
        webView: WKWebView,
        onLog: @escaping (WebViewInspectorNetworkLog) -> Void,
        maxBodyLength: Int = defaultMaxBodyLength
    ) async -> Bool {
        let controller = webView.configuration.userContentController
        let script = buildHookScript(maxBodyLength: maxBodyLength)

        controller.removeScriptMessageHandler(forName: jsHandlerName)
        controller.add(WeakNetworkMessageHandler(webViewId: webViewId, onLog: onLog), name: jsHandlerName)
        replaceInspectorUserScript(on: controller, with: script)

        do {
            _ = try await webView.evaluateJavaScript(script)
            return true
        } catch {
            // Even if no page is loaded yet, the AT_DOCUMENT_START script is armed.
            return true
        }
    }

    /// Disables network capture, restores original `window.fetch` / `XMLHttpRequest.prototype`
    /// methods, removes the inspector's `AT_DOCUMENT_START` `WKUserScript` (preserving host scripts),
    /// and unregisters the message handler.
    @MainActor
    @discardableResult
    public static func uninstallHook(webView: WKWebView) async -> Bool {
        let controller = webView.configuration.userContentController
        removeInspectorUserScripts(from: controller)

        var succeeded = true
        do {
            _ = try await webView.evaluateJavaScript(buildUninstallScript())
        } catch {
            succeeded = false
        }

        controller.removeScriptMessageHandler(forName: jsHandlerName)
        return succeeded
    }

    /// Removes only inspector network `WKUserScript`s while keeping host app user scripts intact.
    @MainActor
    public static func removeInspectorUserScripts(from controller: WKUserContentController) {
        let existing = controller.userScripts
        let preserved = existing.filter { !$0.source.contains(userScriptMarker) }
        guard preserved.count != existing.count else { return }
        controller.removeAllUserScripts()
        for script in preserved {
            controller.addUserScript(script)
        }
    }

    @MainActor
    private static func replaceInspectorUserScript(
        on controller: WKUserContentController,
        with source: String
    ) {
        removeInspectorUserScripts(from: controller)
        let userScript = WKUserScript(
            source: source,
            injectionTime: .atDocumentStart,
            forMainFrameOnly: false
        )
        controller.addUserScript(userScript)
    }

    // MARK: - JavaScript Generators

    /// Builds a JS snippet that disables capture and restores original `fetch`/`XHR` methods.
    public static func buildUninstallScript() -> String {
        return """
        (function() {
            window.__wkWebViewInspectorNetEnabled = false;
            var orig = window.__wkWebViewInspectorNetOriginals;
            if (orig) {
                try {
                    if (orig.fetch && typeof window.fetch === 'function') {
                        window.fetch = orig.fetch;
                    }
                    if (typeof window.XMLHttpRequest === 'function') {
                        if (orig.xhrOpen) XMLHttpRequest.prototype.open = orig.xhrOpen;
                        if (orig.xhrSetHeader) XMLHttpRequest.prototype.setRequestHeader = orig.xhrSetHeader;
                        if (orig.xhrSend) XMLHttpRequest.prototype.send = orig.xhrSend;
                    }
                } catch (_) {}
                delete window.__wkWebViewInspectorNetOriginals;
            }
            window.__wkWebViewInspectorNetHooked = false;
            return 'unhooked';
        })()
        """
    }

    /// Builds an idempotent JS snippet that wraps `window.fetch` and `XMLHttpRequest`
    /// without altering page behavior.
    public static func buildHookScript(maxBodyLength: Int = defaultMaxBodyLength) -> String {
        let safeMaxBody = max(256, maxBodyLength)
        return """
        \(userScriptMarker)
        (function() {
            window.__wkWebViewInspectorNetEnabled = true;
            if (window.__wkWebViewInspectorNetHooked) {
                return 'already_hooked';
            }
            window.__wkWebViewInspectorNetHooked = true;
            var MAX_BODY = \(safeMaxBody);
            var HANDLER = '\(jsHandlerName)';
            var seq = 0;
            var originals = {};
            window.__wkWebViewInspectorNetOriginals = originals;

            function nextId() {
                seq += 1;
                return Date.now() + '_' + seq;
            }

            function truncate(val) {
                if (val === null || val === undefined) return null;
                var s;
                if (typeof val === 'string') {
                    s = val;
                } else {
                    try {
                        s = JSON.stringify(val);
                    } catch (_) {
                        s = String(val);
                    }
                }
                if (s.length > MAX_BODY) {
                    return s.substring(0, MAX_BODY) + '... [truncated]';
                }
                return s;
            }

            function headersToMap(headers) {
                var map = {};
                if (!headers) return map;
                try {
                    if (typeof headers.forEach === 'function') {
                        headers.forEach(function(value, key) {
                            map[String(key)] = String(value);
                        });
                    } else if (Array.isArray(headers)) {
                        for (var i = 0; i < headers.length; i++) {
                            if (headers[i] && headers[i].length >= 2) {
                                map[String(headers[i][0])] = String(headers[i][1]);
                            }
                        }
                    } else if (typeof headers === 'object') {
                        Object.keys(headers).forEach(function(key) {
                            map[String(key)] = String(headers[key]);
                        });
                    }
                } catch (_) {}
                return map;
            }

            function parseRawHeaders(raw) {
                var map = {};
                if (!raw || typeof raw !== 'string') return map;
                var lines = raw.trim().split(/[\\r\\n]+/);
                for (var i = 0; i < lines.length; i++) {
                    var idx = lines[i].indexOf(':');
                    if (idx > 0) {
                        var key = lines[i].substring(0, idx).trim();
                        var val = lines[i].substring(idx + 1).trim();
                        map[key] = val;
                    }
                }
                return map;
            }

            function emit(payload) {
                if (!window.__wkWebViewInspectorNetEnabled) return;
                try {
                    if (window.webkit &&
                        window.webkit.messageHandlers &&
                        window.webkit.messageHandlers[HANDLER]) {
                        window.webkit.messageHandlers[HANDLER].postMessage(payload);
                    }
                } catch (_) {}
            }

            if (typeof window.fetch === 'function') {
                var originalFetch = window.fetch;
                originals.fetch = originalFetch;
                window.fetch = function(input, init) {
                    if (!window.__wkWebViewInspectorNetEnabled) {
                        return originalFetch.apply(this, arguments);
                    }
                    var start = Date.now();
                    var method = 'GET';
                    var url = '';
                    var reqHeaders = {};
                    var reqBody = null;
                    try {
                        if (typeof input === 'string') {
                            url = input;
                        } else if (input && typeof input === 'object') {
                            url = input.url || String(input);
                            if (input.method) method = String(input.method);
                            if (input.headers) reqHeaders = headersToMap(input.headers);
                        }
                        if (init) {
                            if (init.method) method = String(init.method);
                            if (init.headers) reqHeaders = headersToMap(init.headers);
                            if (init.body !== undefined) reqBody = truncate(init.body);
                        }
                    } catch (_) {}

                    return originalFetch.apply(this, arguments).then(function(response) {
                        var duration = Date.now() - start;
                        var resHeaders = headersToMap(response.headers);
                        var status = response.status;
                        var statusText = response.statusText || '';
                        try {
                            var cloned = response.clone();
                            cloned.text().then(function(text) {
                                emit({
                                    id: nextId(),
                                    type: 'fetch',
                                    method: method.toUpperCase(),
                                    url: url,
                                    status: status,
                                    statusText: statusText,
                                    durationMs: duration,
                                    requestHeaders: reqHeaders,
                                    requestBody: reqBody,
                                    responseHeaders: resHeaders,
                                    responseBody: truncate(text),
                                    timestamp: start
                                });
                            }).catch(function() {
                                emit({
                                    id: nextId(),
                                    type: 'fetch',
                                    method: method.toUpperCase(),
                                    url: url,
                                    status: status,
                                    statusText: statusText,
                                    durationMs: duration,
                                    requestHeaders: reqHeaders,
                                    requestBody: reqBody,
                                    responseHeaders: resHeaders,
                                    timestamp: start
                                });
                            });
                        } catch (_) {
                            emit({
                                id: nextId(),
                                type: 'fetch',
                                method: method.toUpperCase(),
                                url: url,
                                status: status,
                                statusText: statusText,
                                durationMs: duration,
                                requestHeaders: reqHeaders,
                                requestBody: reqBody,
                                responseHeaders: resHeaders,
                                timestamp: start
                            });
                        }
                        return response;
                    }).catch(function(err) {
                        emit({
                            id: nextId(),
                            type: 'fetch',
                            method: method.toUpperCase(),
                            url: url,
                            durationMs: Date.now() - start,
                            requestHeaders: reqHeaders,
                            requestBody: reqBody,
                            error: String(err),
                            timestamp: start
                        });
                        throw err;
                    });
                };
            }

            if (typeof window.XMLHttpRequest === 'function') {
                var origOpen = XMLHttpRequest.prototype.open;
                var origSetHeader = XMLHttpRequest.prototype.setRequestHeader;
                var origSend = XMLHttpRequest.prototype.send;
                originals.xhrOpen = origOpen;
                originals.xhrSetHeader = origSetHeader;
                originals.xhrSend = origSend;

                XMLHttpRequest.prototype.open = function(method, url) {
                    if (window.__wkWebViewInspectorNetEnabled) {
                        this.__inspNet = {
                            method: String(method || 'GET').toUpperCase(),
                            url: String(url || ''),
                            requestHeaders: {},
                            requestBody: null,
                            start: 0,
                            reported: false
                        };
                    }
                    return origOpen.apply(this, arguments);
                };

                XMLHttpRequest.prototype.setRequestHeader = function(header, value) {
                    if (this.__inspNet) {
                        this.__inspNet.requestHeaders[String(header)] = String(value);
                    }
                    return origSetHeader.apply(this, arguments);
                };

                XMLHttpRequest.prototype.send = function(body) {
                    var meta = this.__inspNet;
                    if (meta && window.__wkWebViewInspectorNetEnabled) {
                        meta.start = Date.now();
                        if (body !== undefined && body !== null) {
                            meta.requestBody = truncate(body);
                        }
                        var xhr = this;
                        function report(errMsg) {
                            if (meta.reported) return;
                            meta.reported = true;
                            var resBody = null;
                            try {
                                if (!xhr.responseType || xhr.responseType === 'text') {
                                    resBody = truncate(xhr.responseText);
                                }
                            } catch (_) {}
                            var rawHeaders = '';
                            try {
                                rawHeaders = xhr.getAllResponseHeaders() || '';
                            } catch (_) {}
                            emit({
                                id: nextId(),
                                type: 'xhr',
                                method: meta.method,
                                url: meta.url,
                                status: errMsg ? null : xhr.status,
                                statusText: errMsg ? null : (xhr.statusText || ''),
                                durationMs: Date.now() - meta.start,
                                requestHeaders: meta.requestHeaders,
                                requestBody: meta.requestBody,
                                responseHeaders: parseRawHeaders(rawHeaders),
                                responseBody: resBody,
                                error: errMsg || null,
                                timestamp: meta.start
                            });
                        }
                        xhr.addEventListener('load', function() { report(null); });
                        xhr.addEventListener('error', function() { report('Network Error'); });
                        xhr.addEventListener('timeout', function() { report('Request Timeout'); });
                        xhr.addEventListener('abort', function() { report('Request Aborted'); });
                    }
                    return origSend.apply(this, arguments);
                };
            }

            return 'hooked';
        })()
        """
    }
}
