//
//  WebViewInspectorNetworkLog.swift
//  WebViewInspector
//
//  Captured WebView fetch/XMLHttpRequest network log entry with POSIX cURL export.
//

import Foundation

/// Captured WebView `fetch` or `XMLHttpRequest` network entry.
public struct WebViewInspectorNetworkLog: Equatable, Identifiable, Sendable {
    public let id: String
    public let webViewId: String
    public let method: String
    public let url: String
    /// Transport origin: `"fetch"` or `"xhr"`.
    public let type: String
    /// HTTP status code, or `nil` if the request failed before receiving a status.
    public let statusCode: Int?
    public let statusText: String?
    public let durationMs: Int
    public let requestHeaders: [String: String]
    public let requestBody: String?
    public let responseHeaders: [String: String]
    public let responseBody: String?
    public let error: String?
    public let timestamp: Date

    public init(
        id: String = UUID().uuidString,
        webViewId: String,
        method: String,
        url: String,
        type: String = "fetch",
        statusCode: Int? = nil,
        statusText: String? = nil,
        durationMs: Int = 0,
        requestHeaders: [String: String] = [:],
        requestBody: String? = nil,
        responseHeaders: [String: String] = [:],
        responseBody: String? = nil,
        error: String? = nil,
        timestamp: Date = Date()
    ) {
        self.id = id
        self.webViewId = webViewId
        self.method = method.uppercased()
        self.url = url
        self.type = type
        self.statusCode = statusCode
        self.statusText = statusText
        self.durationMs = durationMs
        self.requestHeaders = requestHeaders
        self.requestBody = requestBody
        self.responseHeaders = responseHeaders
        self.responseBody = responseBody
        self.error = error
        self.timestamp = timestamp
    }

    /// Returns `true` if the request threw a network error or returned status >= 400.
    public var isError: Bool {
        if error != nil { return true }
        if let code = statusCode, code >= 400 { return true }
        return false
    }

    /// Returns `true` if the request succeeded with a 2xx HTTP status.
    public var isSuccess: Bool {
        guard error == nil, let code = statusCode else { return false }
        return (200..<300).contains(code)
    }

    /// Returns `true` when `durationMs` meets or exceeds `threshold` (in seconds).
    public func isSlow(threshold: TimeInterval) -> Bool {
        return Double(durationMs) >= threshold * 1000.0
    }

    /// Compact host + path display string for list rows.
    public var displayUrl: String {
        guard let components = URLComponents(string: url),
              let host = components.host,
              !host.isEmpty else {
            return url
        }
        let path = components.path.isEmpty ? "/" : components.path
        if let query = components.query, !query.isEmpty {
            return "\(host)\(path)?\(query)"
        }
        return "\(host)\(path)"
    }

    /// Generates a reproducible POSIX shell `curl` command for this request.
    public func toCurlCommand() -> String {
        var parts = ["curl"]
        let normalizedMethod = method.uppercased()
        if normalizedMethod != "GET" {
            parts.append("-X \(normalizedMethod)")
        }
        parts.append("'\(Self.escapeSingleQuotes(url))'")

        for key in requestHeaders.keys.sorted() {
            if let value = requestHeaders[key] {
                let header = "\(key): \(value)"
                parts.append("-H '\(Self.escapeSingleQuotes(header))'")
            }
        }

        if let body = requestBody, !body.isEmpty {
            parts.append("--data-raw '\(Self.escapeSingleQuotes(body))'")
        }

        return parts.joined(separator: " ")
    }

    private static func escapeSingleQuotes(_ value: String) -> String {
        return value.replacingOccurrences(of: "'", with: "'\\''")
    }

    /// Constructs a network log from a `WKScriptMessage` payload dictionary.
    public static func fromJsPayload(
        webViewId: String,
        payload: [String: Any]
    ) -> WebViewInspectorNetworkLog {
        let timestampMs = parseInt(payload["timestamp"])
        let date: Date
        if let ms = timestampMs {
            date = Date(timeIntervalSince1970: Double(ms) / 1000.0)
        } else {
            date = Date()
        }

        return WebViewInspectorNetworkLog(
            id: nonEmptyString(payload["id"]) ?? UUID().uuidString,
            webViewId: webViewId,
            method: (nonEmptyString(payload["method"]) ?? "GET").uppercased(),
            url: stringValue(payload["url"]) ?? "",
            type: nonEmptyString(payload["type"]) ?? "fetch",
            statusCode: parseInt(payload["status"]),
            statusText: nonEmptyString(payload["statusText"]),
            durationMs: parseInt(payload["durationMs"]) ?? 0,
            requestHeaders: parseHeaders(payload["requestHeaders"]),
            requestBody: nonEmptyString(payload["requestBody"]),
            responseHeaders: parseHeaders(payload["responseHeaders"]),
            responseBody: nonEmptyString(payload["responseBody"]),
            error: nonEmptyString(payload["error"]),
            timestamp: date
        )
    }

    private static func parseInt(_ value: Any?) -> Int? {
        if let intVal = value as? Int { return intVal }
        if let doubleVal = value as? Double { return Int(doubleVal.rounded()) }
        if let numberVal = value as? NSNumber { return numberVal.intValue }
        if let stringVal = value as? String { return Int(stringVal) }
        return nil
    }

    private static func stringValue(_ value: Any?) -> String? {
        guard let value = value, !(value is NSNull) else { return nil }
        if let string = value as? String { return string }
        return String(describing: value)
    }

    private static func nonEmptyString(_ value: Any?) -> String? {
        guard let text = stringValue(value), !text.isEmpty else { return nil }
        return text
    }

    private static func parseHeaders(_ raw: Any?) -> [String: String] {
        guard let dict = raw as? [AnyHashable: Any] else { return [:] }
        var result: [String: String] = [:]
        for (key, value) in dict {
            guard !(value is NSNull) else { continue }
            result[String(describing: key)] = String(describing: value)
        }
        return result
    }
}
