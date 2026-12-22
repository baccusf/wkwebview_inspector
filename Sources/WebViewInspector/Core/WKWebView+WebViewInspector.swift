//
//  WKWebView+WebViewInspector.swift
//  WebViewInspector
//
//  Zero-wrapper WKWebView extension with weak ID registry, auto-generated IDs,
//  optional URL KVO observation, and per-WebView start-time network monitoring control.
//

import Foundation
import WebKit

// MARK: - Internal Weak Registry

internal enum WebViewInspectorRegistry {
    private static let lock = NSLock()
    private nonisolated(unsafe) static var webViewIds = NSMapTable<WKWebView, NSString>.weakToStrongObjects()
    private nonisolated(unsafe) static var urlObservers = NSMapTable<WKWebView, NSKeyValueObservation>.weakToStrongObjects()
    private nonisolated(unsafe) static var autoCounter: Int = 0

    static func nextAutoWebViewId() -> String {
        lock.lock()
        defer { lock.unlock() }
        autoCounter += 1
        return "webview_\(autoCounter)"
    }

    static func associate(id: String, with webView: WKWebView) {
        lock.lock()
        defer { lock.unlock() }
        webViewIds.setObject(id as NSString, forKey: webView)
    }

    static func registeredId(for webView: WKWebView) -> String? {
        lock.lock()
        defer { lock.unlock() }
        return webViewIds.object(forKey: webView) as String?
    }

    static func setURLObserver(_ observation: NSKeyValueObservation?, for webView: WKWebView) {
        lock.lock()
        defer { lock.unlock() }
        if let existing = urlObservers.object(forKey: webView) {
            existing.invalidate()
        }
        if let observation = observation {
            urlObservers.setObject(observation, forKey: webView)
        } else {
            urlObservers.removeObject(forKey: webView)
        }
    }

    static func disassociate(_ webView: WKWebView) {
        lock.lock()
        defer { lock.unlock() }
        if let existing = urlObservers.object(forKey: webView) {
            existing.invalidate()
            urlObservers.removeObject(forKey: webView)
        }
        webViewIds.removeObject(forKey: webView)
    }

    static func reset() {
        lock.lock()
        defer { lock.unlock() }
        if let enumerator = urlObservers.objectEnumerator() {
            while let obs = enumerator.nextObject() as? NSKeyValueObservation {
                obs.invalidate()
            }
        }
        urlObservers.removeAllObjects()
        webViewIds.removeAllObjects()
        autoCounter = 0
    }
}

// MARK: - WKWebView Zero-Wrapper Extension

public extension WKWebView {

    /// The inspector WebView ID currently associated with this `WKWebView`, if registered.
    var inspectorWebViewId: String? {
        return WebViewInspectorRegistry.registeredId(for: self)
    }

    /// Registers this `WKWebView` with `WebViewInspector` and associates its ID via a weak reference.
    ///
    /// - Parameters:
    ///   - id: Optional unique ID. Auto-generates `webview_1`, `webview_2`, ... when omitted or empty.
    ///   - url: Optional initial URL. Falls back to `self.url?.absoluteString`.
    ///   - observeURL: When `true`, automatically observes `WKWebView.url` via KVO and updates
    ///     the inspector on navigations/SPA route changes without needing `WKNavigationDelegate` hooks.
    ///   - enableNetworkMonitoring: Optional per-WebView override to start capturing `fetch`/`XHR`
    ///     immediately upon registration (even before the inspector overlay is shown).
    ///     Pass `nil` to follow `WebViewInspectorConfig.enableNetworkMonitoring` / runtime Auto-start.
    /// - Returns: The resolved WebView ID.
    @discardableResult
    func registerInspector(
        id: String? = nil,
        url: String? = nil,
        observeURL: Bool = false,
        enableNetworkMonitoring: Bool? = nil
    ) -> String {
        let resolvedId: String
        if let provided = id, !provided.isEmpty {
            resolvedId = provided
        } else if let existing = WebViewInspectorRegistry.registeredId(for: self) {
            resolvedId = existing
        } else {
            resolvedId = WebViewInspectorRegistry.nextAutoWebViewId()
        }

        let resolvedUrl = url ?? self.url?.absoluteString
        WebViewInspector.registerWebView(
            resolvedId,
            webView: self,
            url: resolvedUrl,
            enableNetworkMonitoring: enableNetworkMonitoring
        )

        if observeURL {
            let observation = self.observe(\.url, options: [.new]) { [weak self] webView, _ in
                Task { @MainActor [weak self, weak webView] in
                    guard let self = self,
                          let webView = webView,
                          let registeredId = self.inspectorWebViewId else {
                        return
                    }
                    WebViewInspector.updateWebViewUrl(registeredId, url: webView.url?.absoluteString)
                }
            }
            WebViewInspectorRegistry.setURLObserver(observation, for: self)
        } else {
            WebViewInspectorRegistry.setURLObserver(nil, for: self)
        }

        return resolvedId
    }

    /// Updates the URL of this registered `WKWebView` in `WebViewInspector`.
    func updateInspectorUrl(_ url: URL?) {
        updateInspectorUrl(url?.absoluteString)
    }

    /// Updates the URL string of this registered `WKWebView` in `WebViewInspector`.
    func updateInspectorUrl(_ urlString: String?) {
        guard let id = inspectorWebViewId else { return }
        WebViewInspector.updateWebViewUrl(id, url: urlString)
    }

    /// Logs a custom console message attributed to this registered `WKWebView`.
    func logInspectorConsole(
        level: WebViewInspectorConsoleLevel = .log,
        message: String,
        timestamp: Date = Date()
    ) {
        guard let id = inspectorWebViewId else { return }
        WebViewInspector.addCustomConsoleLog(id, level: level, message: message, timestamp: timestamp)
    }

    /// Enables opt-in `fetch`/`XHR` network monitoring on this registered `WKWebView`.
    @discardableResult
    func enableInspectorNetworkMonitoring() async -> Bool {
        guard let id = inspectorWebViewId else { return false }
        return await WebViewInspector.enableNetworkMonitoring(id)
    }

    /// Disables `fetch`/`XHR` network monitoring on this registered `WKWebView`, preserving logs.
    @discardableResult
    func disableInspectorNetworkMonitoring() async -> Bool {
        guard let id = inspectorWebViewId else { return false }
        return await WebViewInspector.disableNetworkMonitoring(id)
    }

    /// Unregisters this `WKWebView` from `WebViewInspector` and invalidates any URL observer.
    func unregisterInspector() {
        let id = inspectorWebViewId
        WebViewInspectorRegistry.disassociate(self)
        if let id = id {
            WebViewInspector.unregisterWebView(id)
        }
    }
}
