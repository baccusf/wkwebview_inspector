//
//  WebViewInspectorJsonParser.swift
//  WebViewInspector
//
//  Cached JSON payload parser with O(1) structural pre-check and large-payload threshold.
//

import Foundation

/// Thread-safe cached JSON parser used by Console, Network, and Storage views
/// so scrolling never repeats synchronous `JSONSerialization` decoding.
public final class WebViewInspectorJsonParser: @unchecked Sendable {

    /// Default maximum payload length (10 KB) automatically parsed during list scrolling.
    /// Payloads larger than this threshold require an explicit tap ("Parse JSON").
    public static let defaultAutoParseMaxLength: Int = 10 * 1024

    /// Shared cache instance.
    public static let shared = WebViewInspectorJsonParser()

    /// Counter incremented every time `JSONSerialization.jsonObject` is actually invoked.
    /// Exposed for unit tests verifying cache hits.
    public private(set) var debugDecodeCount: Int = 0

    private final class CacheEntry: NSObject {
        let source: String
        let parsed: Any?
        let skippedBecauseTooLarge: Bool

        init(source: String, parsed: Any?, skippedBecauseTooLarge: Bool) {
            self.source = source
            self.parsed = parsed
            self.skippedBecauseTooLarge = skippedBecauseTooLarge
        }
    }

    private let cache = NSCache<NSString, CacheEntry>()
    private let lock = NSLock()

    public init(countLimit: Int = 500) {
        cache.countLimit = countLimit
    }

    public func resetDebugDecodeCount() {
        lock.lock()
        debugDecodeCount = 0
        lock.unlock()
    }

    public func clearCache() {
        cache.removeAllObjects()
    }

    /// Strips a leading `">> "` script evaluation prefix if present.
    public static func stripResultPrefix(_ message: String) -> String {
        var trimmed = message.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.hasPrefix(">> ") {
            trimmed = String(trimmed.dropFirst(3)).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return trimmed
    }

    /// Fast O(1) structural check for whether `message` appears to be a JSON object or array.
    public static func looksLikeJsonPayload(_ message: String) -> Bool {
        let trimmed = stripResultPrefix(message)
        guard trimmed.count >= 2,
              let first = trimmed.first,
              let last = trimmed.last else {
            return false
        }
        return (first == "{" && last == "}") || (first == "[" && last == "]")
    }

    /// Returns `true` when `message` looks like JSON and exceeds `maxLength`.
    public static func isLargeJsonPayload(
        _ message: String,
        maxLength: Int = defaultAutoParseMaxLength
    ) -> Bool {
        return message.utf8.count > maxLength && looksLikeJsonPayload(message)
    }

    /// Attempts to decode `message` as a JSON object (`[String: Any]`) or array (`[Any]`).
    public func tryParseJsonPayload(_ message: String) -> Any? {
        let trimmed = Self.stripResultPrefix(message)
        guard trimmed.count >= 2,
              let first = trimmed.first,
              first == "{" || first == "[" else {
            return nil
        }
        guard let data = trimmed.data(using: .utf8) else {
            return nil
        }

        lock.lock()
        debugDecodeCount += 1
        lock.unlock()

        guard let decoded = try? JSONSerialization.jsonObject(with: data, options: []) else {
            return nil
        }
        if decoded is [String: Any] || decoded is [Any] {
            return decoded
        }
        return nil
    }

    /// Parses `message` as JSON and caches both positive and negative results under `cacheKey`.
    ///
    /// When `maxLength` is non-nil and `message.utf8.count > maxLength`, skips decoding and
    /// returns `nil` until invoked again with `maxLength: nil`.
    public func tryParseJsonPayload(
        forKey cacheKey: String,
        message: String,
        maxLength: Int? = nil
    ) -> Any? {
        let nsKey = cacheKey as NSString
        if let cached = cache.object(forKey: nsKey), cached.source == message {
            if !cached.skippedBecauseTooLarge {
                return cached.parsed
            }
            if let limit = maxLength, message.utf8.count > limit {
                return nil
            }
        }

        if let limit = maxLength, message.utf8.count > limit {
            let entry = CacheEntry(source: message, parsed: nil, skippedBecauseTooLarge: true)
            cache.setObject(entry, forKey: nsKey)
            return nil
        }

        let parsed = tryParseJsonPayload(message)
        let entry = CacheEntry(source: message, parsed: parsed, skippedBecauseTooLarge: false)
        cache.setObject(entry, forKey: nsKey)
        return parsed
    }

    /// Pretty-prints a parsed JSON object or array.
    public static func prettyPrinted(_ object: Any) -> String? {
        guard JSONSerialization.isValidJSONObject(object),
              let data = try? JSONSerialization.data(
                withJSONObject: object,
                options: [.prettyPrinted, .sortedKeys]
              ) else {
            return nil
        }
        return String(data: data, encoding: .utf8)
    }
}
