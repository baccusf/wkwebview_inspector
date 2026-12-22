//
//  WebViewInspectorPageInfoService.swift
//  WebViewInspector
//
//  Fetches live page & browser environment metadata and normalizes navigation URLs.
//

import Foundation
import WebKit

/// Snapshot of page and browser environment metadata for the active WebView.
public struct WebViewInspectorPageInfo: Equatable, Sendable {
    public let title: String
    public let url: String
    public let readyState: String
    public let viewportWidth: Int
    public let viewportHeight: Int
    public let devicePixelRatio: Double
    public let domNodeCount: Int
    public let userAgent: String
    public let loadTimeMs: Int?
    public let error: String?

    public var hasError: Bool { error != nil }

    public init(
        title: String = "",
        url: String = "",
        readyState: String = "",
        viewportWidth: Int = 0,
        viewportHeight: Int = 0,
        devicePixelRatio: Double = 1.0,
        domNodeCount: Int = 0,
        userAgent: String = "",
        loadTimeMs: Int? = nil,
        error: String? = nil
    ) {
        self.title = title
        self.url = url
        self.readyState = readyState
        self.viewportWidth = viewportWidth
        self.viewportHeight = viewportHeight
        self.devicePixelRatio = devicePixelRatio
        self.domNodeCount = domNodeCount
        self.userAgent = userAgent
        self.loadTimeMs = loadTimeMs
        self.error = error
    }

    /// Formats viewport dimensions and DPR as `390 × 844 @ 3.0x`.
    public var formattedViewport: String {
        if viewportWidth <= 0 && viewportHeight <= 0 {
            return "—"
        }
        return "\(viewportWidth) × \(viewportHeight) @ \(String(format: "%.1f", devicePixelRatio))x"
    }

    /// Formats load timing as `245 ms` or `—` if unavailable.
    public var formattedLoadTime: String {
        guard let ms = loadTimeMs, ms >= 0 else {
            return "—"
        }
        return "\(ms) ms"
    }
}

/// Fetches live page & environment metadata and normalizes navigation URLs.
public enum WebViewInspectorPageInfoService {

    /// Normalizes user-entered URLs by prepending `https://` when no scheme is specified.
    public static func normalizeUrl(_ input: String) -> String {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "" }
        let lower = trimmed.lowercased()
        if lower.contains("://") ||
            lower.hasPrefix("about:") ||
            lower.hasPrefix("data:") ||
            lower.hasPrefix("javascript:") {
            return trimmed
        }
        return "https://\(trimmed)"
    }

    /// Evaluates a lightweight read-only JS snippet to inspect page metadata.
    @MainActor
    public static func fetchPageInfo(from webView: WKWebView) async -> WebViewInspectorPageInfo {
        do {
            let raw = try await webView.evaluateJavaScript(fetchPageInfoScript)
            return decodePageInfo(raw)
        } catch {
            return WebViewInspectorPageInfo(error: error.localizedDescription)
        }
    }

    /// Decodes a raw `evaluateJavaScript` response into `WebViewInspectorPageInfo`.
    public static func decodePageInfo(_ rawResult: Any?) -> WebViewInspectorPageInfo {
        guard let map = decodePayloadMap(rawResult) else {
            return WebViewInspectorPageInfo()
        }
        if let err = map["error"] as? String {
            return WebViewInspectorPageInfo(error: err)
        }
        return WebViewInspectorPageInfo(
            title: map["title"] as? String ?? "",
            url: map["url"] as? String ?? "",
            readyState: map["readyState"] as? String ?? "",
            viewportWidth: parseInt(map["viewportWidth"]) ?? 0,
            viewportHeight: parseInt(map["viewportHeight"]) ?? 0,
            devicePixelRatio: parseDouble(map["devicePixelRatio"]) ?? 1.0,
            domNodeCount: parseInt(map["domNodeCount"]) ?? 0,
            userAgent: map["userAgent"] as? String ?? "",
            loadTimeMs: parseInt(map["loadTimeMs"])
        )
    }

    public static let fetchPageInfoScript = """
    (function() {
        try {
            var navEntries = (window.performance && performance.getEntriesByType)
                ? performance.getEntriesByType('navigation') : [];
            var loadMs = null;
            if (navEntries && navEntries.length > 0 && navEntries[0].loadEventEnd > 0) {
                loadMs = Math.round(navEntries[0].loadEventEnd - navEntries[0].startTime);
            } else if (window.performance && performance.timing &&
                performance.timing.loadEventEnd > 0 &&
                performance.timing.navigationStart > 0) {
                loadMs = performance.timing.loadEventEnd - performance.timing.navigationStart;
            }
            return JSON.stringify({
                title: document.title || '',
                url: window.location ? (window.location.href || '') : '',
                readyState: document.readyState || '',
                viewportWidth: window.innerWidth || 0,
                viewportHeight: window.innerHeight || 0,
                devicePixelRatio: window.devicePixelRatio || 1,
                domNodeCount: document.getElementsByTagName('*').length,
                userAgent: navigator.userAgent || '',
                loadTimeMs: loadMs
            });
        } catch (e) {
            return JSON.stringify({ error: String(e) });
        }
    })()
    """

    private static func decodePayloadMap(_ rawResult: Any?) -> [String: Any]? {
        if let dict = rawResult as? [String: Any] {
            return dict
        }
        if let str = rawResult as? String {
            let trimmed = str.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty,
                  let data = trimmed.data(using: .utf8),
                  let parsed = try? JSONSerialization.jsonObject(with: data, options: []) as? [String: Any] else {
                return nil
            }
            return parsed
        }
        return nil
    }

    private static func parseInt(_ value: Any?) -> Int? {
        if let v = value as? Int { return v }
        if let v = value as? Double { return Int(v.rounded()) }
        if let v = value as? NSNumber { return v.intValue }
        if let v = value as? String { return Int(v) }
        return nil
    }

    private static func parseDouble(_ value: Any?) -> Double? {
        if let v = value as? Double { return v }
        if let v = value as? Int { return Double(v) }
        if let v = value as? NSNumber { return v.doubleValue }
        if let v = value as? String { return Double(v) }
        return nil
    }
}
