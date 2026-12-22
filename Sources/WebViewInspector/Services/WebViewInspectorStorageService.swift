//
//  WebViewInspectorStorageService.swift
//  WebViewInspector
//
//  Inspects and mutates localStorage, sessionStorage, and Cookies (combining
//  native WKHTTPCookieStore for HttpOnly support with document.cookie).
//

import Foundation
import WebKit

/// Storage backend inspected by `WebViewInspectorStorageService`.
public enum WebViewInspectorStorageType: String, CaseIterable, Sendable {
    case localStorage
    case sessionStorage
    case cookies

    public var label: String {
        switch self {
        case .localStorage: return "localStorage"
        case .sessionStorage: return "sessionStorage"
        case .cookies: return "Cookies"
        }
    }
}

/// Key-value storage entry returned by `WebViewInspectorStorageService`.
public struct WebViewInspectorStorageEntry: Equatable, Sendable {
    public let key: String
    public let value: String
    public let domain: String?
    public let path: String?
    public let isHttpOnly: Bool
    public let isSecure: Bool

    public init(
        key: String,
        value: String,
        domain: String? = nil,
        path: String? = nil,
        isHttpOnly: Bool = false,
        isSecure: Bool = false
    ) {
        self.key = key
        self.value = value
        self.domain = domain
        self.path = path
        self.isHttpOnly = isHttpOnly
        self.isSecure = isSecure
    }
}

/// Result wrapper returned when fetching storage entries.
public struct WebViewInspectorStorageResult: Equatable, Sendable {
    public let entries: [WebViewInspectorStorageEntry]
    public let error: String?

    public var hasError: Bool { error != nil }

    public init(entries: [WebViewInspectorStorageEntry] = [], error: String? = nil) {
        self.entries = entries
        self.error = error
    }
}

/// Reads and mutates `localStorage`, `sessionStorage`, and `Cookies` (`WKHTTPCookieStore` + `document.cookie`).
public enum WebViewInspectorStorageService {

    // MARK: - Fetch

    /// Fetches all entries for `type` from `webView`.
    /// For `.cookies`, combines native `WKHTTPCookieStore` (including `HttpOnly` cookies)
    /// with `document.cookie` so developers see every cookie relevant to the active page.
    @MainActor
    public static func fetchEntries(
        from webView: WKWebView,
        type: WebViewInspectorStorageType
    ) async -> WebViewInspectorStorageResult {
        if type == .cookies {
            return await fetchCookies(from: webView)
        }

        let script = buildFetchWebStorageScript(objectName: webStorageObjectName(type))
        do {
            let raw = try await webView.evaluateJavaScript(script)
            return decodeFetchResult(raw)
        } catch {
            return WebViewInspectorStorageResult(error: error.localizedDescription)
        }
    }

    @MainActor
    private static func fetchCookies(from webView: WKWebView) async -> WebViewInspectorStorageResult {
        let cookieStore = webView.configuration.websiteDataStore.httpCookieStore
        let currentHost = webView.url?.host?.lowercased()

        let nativeCookies: [HTTPCookie] = await withCheckedContinuation { continuation in
            cookieStore.getAllCookies { cookies in
                continuation.resume(returning: cookies)
            }
        }

        var mergedByKey: [String: WebViewInspectorStorageEntry] = [:]

        for cookie in nativeCookies {
            if let host = currentHost, !cookieMatchesHost(cookieDomain: cookie.domain, host: host) {
                continue
            }
            let entry = WebViewInspectorStorageEntry(
                key: cookie.name,
                value: cookie.value,
                domain: cookie.domain,
                path: cookie.path,
                isHttpOnly: cookie.isHTTPOnly,
                isSecure: cookie.isSecure
            )
            mergedByKey[cookie.name] = entry
        }

        // Supplement with document.cookie for any page-scoped JS cookies not yet synced to WKHTTPCookieStore
        if let raw = try? await webView.evaluateJavaScript(fetchCookiesScript) {
            let jsResult = decodeFetchResult(raw)
            for item in jsResult.entries where mergedByKey[item.key] == nil {
                mergedByKey[item.key] = item
            }
        }

        let sorted = mergedByKey.values.sorted {
            $0.key.localizedCaseInsensitiveCompare($1.key) == .orderedAscending
        }
        return WebViewInspectorStorageResult(entries: sorted)
    }

    // MARK: - Mutate

    /// Creates or updates `key` with `value` in `type`. Returns `nil` on success or an error string.
    @MainActor
    public static func setEntry(
        in webView: WKWebView,
        type: WebViewInspectorStorageType,
        key: String,
        value: String
    ) async -> String? {
        if type == .cookies {
            let host = webView.url?.host
            if let host = host, !host.isEmpty {
                let properties: [HTTPCookiePropertyKey: Any] = [
                    .name: key,
                    .value: value,
                    .domain: host,
                    .path: "/"
                ]
                if let cookie = HTTPCookie(properties: properties) {
                    let store = webView.configuration.websiteDataStore.httpCookieStore
                    await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                        store.setCookie(cookie) {
                            continuation.resume()
                        }
                    }
                }
            }
            let script = buildSetCookieScript(key: key, value: value)
            return await evaluateMutation(in: webView, script: script)
        }

        let script = buildSetWebStorageScript(
            objectName: webStorageObjectName(type),
            key: key,
            value: value
        )
        return await evaluateMutation(in: webView, script: script)
    }

    /// Removes `key` from `type`. Returns `nil` on success or an error string.
    @MainActor
    public static func removeEntry(
        in webView: WKWebView,
        type: WebViewInspectorStorageType,
        key: String
    ) async -> String? {
        if type == .cookies {
            let store = webView.configuration.websiteDataStore.httpCookieStore
            let currentHost = webView.url?.host?.lowercased()
            let allCookies: [HTTPCookie] = await withCheckedContinuation { continuation in
                store.getAllCookies { cookies in
                    continuation.resume(returning: cookies)
                }
            }
            for cookie in allCookies where cookie.name == key {
                if let host = currentHost, !cookieMatchesHost(cookieDomain: cookie.domain, host: host) {
                    continue
                }
                await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                    store.delete(cookie) {
                        continuation.resume()
                    }
                }
            }
            let script = buildRemoveCookieScript(key: key)
            return await evaluateMutation(in: webView, script: script)
        }

        let script = buildRemoveWebStorageScript(
            objectName: webStorageObjectName(type),
            key: key
        )
        return await evaluateMutation(in: webView, script: script)
    }

    /// Clears all entries in `type`. Returns `nil` on success or an error string.
    @MainActor
    public static func clearAll(
        in webView: WKWebView,
        type: WebViewInspectorStorageType
    ) async -> String? {
        if type == .cookies {
            let store = webView.configuration.websiteDataStore.httpCookieStore
            let currentHost = webView.url?.host?.lowercased()
            let allCookies: [HTTPCookie] = await withCheckedContinuation { continuation in
                store.getAllCookies { cookies in
                    continuation.resume(returning: cookies)
                }
            }
            for cookie in allCookies {
                if let host = currentHost, !cookieMatchesHost(cookieDomain: cookie.domain, host: host) {
                    continue
                }
                await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                    store.delete(cookie) {
                        continuation.resume()
                    }
                }
            }
            return await evaluateMutation(in: webView, script: clearCookiesScript)
        }

        let script = buildClearWebStorageScript(objectName: webStorageObjectName(type))
        return await evaluateMutation(in: webView, script: script)
    }

    // MARK: - Testable Script Builders & Parsers

    public static func cookieMatchesHost(cookieDomain: String, host: String) -> Bool {
        let normalizedDomain = cookieDomain
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .trimmingCharacters(in: CharacterSet(charactersIn: "."))
        let normalizedHost = host.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !normalizedDomain.isEmpty, !normalizedHost.isEmpty else { return false }
        return normalizedHost == normalizedDomain || normalizedHost.hasSuffix(".\(normalizedDomain)")
    }

    public static func decodeFetchResult(_ rawResult: Any?) -> WebViewInspectorStorageResult {
        guard let map = decodePayloadMap(rawResult) else {
            return WebViewInspectorStorageResult(entries: [])
        }
        if (map["ok"] as? Bool) != true {
            let err = (map["error"] as? String) ?? "Unknown storage error"
            return WebViewInspectorStorageResult(error: err)
        }
        guard let rawItems = map["items"] as? [[String: Any]] else {
            return WebViewInspectorStorageResult(entries: [])
        }
        let entries = rawItems.map { item in
            WebViewInspectorStorageEntry(
                key: item["key"] as? String ?? "",
                value: item["value"] as? String ?? ""
            )
        }
        return WebViewInspectorStorageResult(entries: entries)
    }

    public static func buildFetchWebStorageScript(objectName: String) -> String {
        return """
        (function() {
            try {
                var s = window.\(objectName);
                var items = [];
                for (var i = 0; i < s.length; i++) {
                    var k = s.key(i);
                    items.push({ key: k, value: s.getItem(k) });
                }
                items.sort(function(a, b) { return a.key.localeCompare(b.key); });
                return JSON.stringify({ ok: true, items: items });
            } catch (e) {
                return JSON.stringify({ ok: false, error: String(e) });
            }
        })()
        """
    }

    public static func buildSetWebStorageScript(objectName: String, key: String, value: String) -> String {
        let k = WebViewInspectorScriptUtils.jsonStringLiteral(key)
        let v = WebViewInspectorScriptUtils.jsonStringLiteral(value)
        return """
        (function() {
            try {
                window.\(objectName).setItem(\(k), \(v));
                return JSON.stringify({ ok: true });
            } catch (e) {
                return JSON.stringify({ ok: false, error: String(e) });
            }
        })()
        """
    }

    public static func buildRemoveWebStorageScript(objectName: String, key: String) -> String {
        let k = WebViewInspectorScriptUtils.jsonStringLiteral(key)
        return """
        (function() {
            try {
                window.\(objectName).removeItem(\(k));
                return JSON.stringify({ ok: true });
            } catch (e) {
                return JSON.stringify({ ok: false, error: String(e) });
            }
        })()
        """
    }

    public static func buildClearWebStorageScript(objectName: String) -> String {
        return """
        (function() {
            try {
                window.\(objectName).clear();
                return JSON.stringify({ ok: true });
            } catch (e) {
                return JSON.stringify({ ok: false, error: String(e) });
            }
        })()
        """
    }

    public static func buildSetCookieScript(key: String, value: String) -> String {
        let k = WebViewInspectorScriptUtils.jsonStringLiteral(key)
        let v = WebViewInspectorScriptUtils.jsonStringLiteral(value)
        return """
        (function() {
            try {
                var k = \(k);
                var v = \(v);
                document.cookie = encodeURIComponent(k) + '=' + encodeURIComponent(v) + '; path=/';
                return JSON.stringify({ ok: true });
            } catch (e) {
                return JSON.stringify({ ok: false, error: String(e) });
            }
        })()
        """
    }

    public static func buildRemoveCookieScript(key: String) -> String {
        let k = WebViewInspectorScriptUtils.jsonStringLiteral(key)
        return """
        (function() {
            try {
                var k = encodeURIComponent(\(k));
                document.cookie = k + '=; expires=Thu, 01 Jan 1970 00:00:00 GMT; path=/';
                document.cookie = k + '=; expires=Thu, 01 Jan 1970 00:00:00 GMT';
                return JSON.stringify({ ok: true });
            } catch (e) {
                return JSON.stringify({ ok: false, error: String(e) });
            }
        })()
        """
    }

    public static let fetchCookiesScript = """
    (function() {
        try {
            var raw = document.cookie || '';
            var items = [];
            if (raw.trim().length > 0) {
                var parts = raw.split(';');
                for (var i = 0; i < parts.length; i++) {
                    var part = parts[i].trim();
                    if (!part) continue;
                    var eq = part.indexOf('=');
                    var key = eq >= 0 ? part.substring(0, eq).trim() : part;
                    var value = eq >= 0 ? part.substring(eq + 1).trim() : '';
                    try { key = decodeURIComponent(key); } catch (_) {}
                    try { value = decodeURIComponent(value); } catch (_) {}
                    items.push({ key: key, value: value });
                }
            }
            items.sort(function(a, b) { return a.key.localeCompare(b.key); });
            return JSON.stringify({ ok: true, items: items });
        } catch (e) {
            return JSON.stringify({ ok: false, error: String(e) });
        }
    })()
    """

    public static let clearCookiesScript = """
    (function() {
        try {
            var raw = document.cookie || '';
            if (raw.trim().length > 0) {
                var parts = raw.split(';');
                for (var i = 0; i < parts.length; i++) {
                    var part = parts[i].trim();
                    if (!part) continue;
                    var eq = part.indexOf('=');
                    var name = eq >= 0 ? part.substring(0, eq).trim() : part;
                    document.cookie = name + '=; expires=Thu, 01 Jan 1970 00:00:00 GMT; path=/';
                    document.cookie = name + '=; expires=Thu, 01 Jan 1970 00:00:00 GMT';
                }
            }
            return JSON.stringify({ ok: true });
        } catch (e) {
            return JSON.stringify({ ok: false, error: String(e) });
        }
    })()
    """

    // MARK: - Private Helpers

    private static func webStorageObjectName(_ type: WebViewInspectorStorageType) -> String {
        return type == .localStorage ? "localStorage" : "sessionStorage"
    }

    @MainActor
    private static func evaluateMutation(in webView: WKWebView, script: String) async -> String? {
        do {
            let raw = try await webView.evaluateJavaScript(script)
            guard let map = decodePayloadMap(raw) else { return nil }
            if (map["ok"] as? Bool) == true { return nil }
            return (map["error"] as? String) ?? "Operation failed"
        } catch {
            return error.localizedDescription
        }
    }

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
}
