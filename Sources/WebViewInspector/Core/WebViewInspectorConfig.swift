//
//  WebViewInspectorConfig.swift
//  WebViewInspector
//
//  Configuration and data models for WebView Inspector
//

import Foundation
import WebKit

// MARK: - Console Message Level

/// Console message level enumeration.
public enum WebViewInspectorConsoleLevel: String, CaseIterable, Sendable {
    case log = "log"
    case warning = "warning"
    case error = "error"
    case info = "info"
    case debug = "debug"

    /// Display text for the level.
    public var displayText: String {
        switch self {
        case .log:
            return "LOG"
        case .warning:
            return "WARN"
        case .error:
            return "ERROR"
        case .info:
            return "INFO"
        case .debug:
            return "DEBUG"
        }
    }
}

// MARK: - Console Message

/// Console message model.
public struct WebViewInspectorConsoleMessage: Identifiable, Equatable, Sendable {
    public let id: UUID
    public let webViewId: String
    public let level: WebViewInspectorConsoleLevel
    public let message: String
    public let source: String?
    public let line: Int?
    public let timestamp: Date

    private static let timestampFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        return formatter
    }()

    private static let formatterLock = NSLock()

    public init(
        id: UUID = UUID(),
        webViewId: String,
        level: WebViewInspectorConsoleLevel,
        message: String,
        source: String? = nil,
        line: Int? = nil,
        timestamp: Date = Date()
    ) {
        self.id = id
        self.webViewId = webViewId
        self.level = level
        self.message = message
        self.source = source
        self.line = line
        self.timestamp = timestamp
    }

    /// Formatted timestamp string (`HH:mm:ss`) using a cached static `DateFormatter`.
    public var formattedTimestamp: String {
        Self.formatterLock.lock()
        defer { Self.formatterLock.unlock() }
        return Self.timestampFormatter.string(from: timestamp)
    }

    /// Console display string.
    public var displayString: String {
        return "[\(formattedTimestamp)] [\(webViewId)] [\(level.displayText)] \(message)"
    }
}

// MARK: - WebView Instance

/// WebView instance model for tracking registered WebViews without creating retain cycles.
public struct WebViewInspectorInstance: @unchecked Sendable {
    public let id: String
    public weak var webView: AnyObject?
    public var url: String?
    public var isActive: Bool

    /// Convenience typed accessor when `webView` is a `WKWebView`.
    public var wkWebView: WKWebView? {
        return webView as? WKWebView
    }

    public init(id: String, webView: AnyObject, url: String? = nil, isActive: Bool = false) {
        self.id = id
        self.webView = webView
        self.url = url
        self.isActive = isActive
    }
}

// MARK: - Size Mode

/// Size mode enumeration for inspector window.
public enum WebViewInspectorSizeMode: CaseIterable, Sendable {
    case minimal
    case medium
    case maximized

    /// Get size for the mode.
    public func getSize(maximizedSize: CGSize, screenWidth: CGFloat) -> CGSize {
        switch self {
        case .minimal:
            return CGSize(
                width: WebViewInspectorConstants.minimalWidgetWidth,
                height: WebViewInspectorConstants.headerHeight
            )
        case .medium:
            let clampedWidth = min(WebViewInspectorConstants.defaultWidgetWidth, max(260, screenWidth - 16))
            return CGSize(
                width: screenWidth >= WebViewInspectorConstants.defaultWidgetWidth
                    ? WebViewInspectorConstants.defaultWidgetWidth
                    : clampedWidth,
                height: WebViewInspectorConstants.defaultWidgetHeight
            )
        case .maximized:
            return maximizedSize
        }
    }
}

// MARK: - DevTools Tab

/// Available DevTools tabs inside `WebViewInspectorPanelView`.
public enum WebViewInspectorTab: Int, CaseIterable, Sendable {
    case console = 0
    case elements = 1
    case network = 2
    case storage = 3
    case info = 4
}

// MARK: - Configuration

/// Configuration for WebView Inspector.
public struct WebViewInspectorConfig: @unchecked Sendable {
    public let maxConsoleLogCount: Int
    public let enableScriptHistory: Bool
    public let maxScriptHistoryCount: Int
    public let enableAutoResultLogging: Bool
    public let enableBase64ScriptEncoding: Bool
    public let enableUnicodeQuoteNormalization: Bool
    public let debugMode: Bool
    /// Enable WebView network monitoring (`fetch` / `XMLHttpRequest`) automatically
    /// from WebView start (even before the inspector overlay is shown). Defaults to `false` (opt-in).
    public let enableNetworkMonitoring: Bool
    public let maxNetworkLogCount: Int
    public let slowRequestThreshold: TimeInterval
    public let localizations: WebViewInspectorLocalizations
    public let theme: WebViewInspectorTheme
    public let onScriptExecuted: ((String, String) -> Void)?
    public let onConsoleLog: ((WebViewInspectorConsoleMessage) -> Void)?
    public let onNetworkLog: ((WebViewInspectorNetworkLog) -> Void)?
    public let onError: ((Error, String) -> Void)?

    public init(
        maxConsoleLogCount: Int = 1000,
        enableScriptHistory: Bool = true,
        maxScriptHistoryCount: Int = 15,
        enableAutoResultLogging: Bool = true,
        enableBase64ScriptEncoding: Bool = false,
        enableUnicodeQuoteNormalization: Bool = true,
        debugMode: Bool = false,
        enableNetworkMonitoring: Bool = false,
        maxNetworkLogCount: Int = 200,
        slowRequestThreshold: TimeInterval = 3.0,
        localizations: WebViewInspectorLocalizations = .english,
        theme: WebViewInspectorTheme = .dark,
        onScriptExecuted: ((String, String) -> Void)? = nil,
        onConsoleLog: ((WebViewInspectorConsoleMessage) -> Void)? = nil,
        onNetworkLog: ((WebViewInspectorNetworkLog) -> Void)? = nil,
        onError: ((Error, String) -> Void)? = nil
    ) {
        self.maxConsoleLogCount = max(1, maxConsoleLogCount)
        self.enableScriptHistory = enableScriptHistory
        self.maxScriptHistoryCount = max(1, maxScriptHistoryCount)
        self.enableAutoResultLogging = enableAutoResultLogging
        self.enableBase64ScriptEncoding = enableBase64ScriptEncoding
        self.enableUnicodeQuoteNormalization = enableUnicodeQuoteNormalization
        self.debugMode = debugMode
        self.enableNetworkMonitoring = enableNetworkMonitoring
        self.maxNetworkLogCount = max(1, maxNetworkLogCount)
        self.slowRequestThreshold = max(0.1, slowRequestThreshold)
        self.localizations = localizations
        self.theme = theme
        self.onScriptExecuted = onScriptExecuted
        self.onConsoleLog = onConsoleLog
        self.onNetworkLog = onNetworkLog
        self.onError = onError
    }

    /// Returns a copy of this configuration with selectively overridden fields.
    public func copyWith(
        maxConsoleLogCount: Int? = nil,
        enableScriptHistory: Bool? = nil,
        maxScriptHistoryCount: Int? = nil,
        enableAutoResultLogging: Bool? = nil,
        enableBase64ScriptEncoding: Bool? = nil,
        enableUnicodeQuoteNormalization: Bool? = nil,
        debugMode: Bool? = nil,
        enableNetworkMonitoring: Bool? = nil,
        maxNetworkLogCount: Int? = nil,
        slowRequestThreshold: TimeInterval? = nil,
        localizations: WebViewInspectorLocalizations? = nil,
        theme: WebViewInspectorTheme? = nil,
        onScriptExecuted: ((String, String) -> Void)? = nil,
        onConsoleLog: ((WebViewInspectorConsoleMessage) -> Void)? = nil,
        onNetworkLog: ((WebViewInspectorNetworkLog) -> Void)? = nil,
        onError: ((Error, String) -> Void)? = nil
    ) -> WebViewInspectorConfig {
        return WebViewInspectorConfig(
            maxConsoleLogCount: maxConsoleLogCount ?? self.maxConsoleLogCount,
            enableScriptHistory: enableScriptHistory ?? self.enableScriptHistory,
            maxScriptHistoryCount: maxScriptHistoryCount ?? self.maxScriptHistoryCount,
            enableAutoResultLogging: enableAutoResultLogging ?? self.enableAutoResultLogging,
            enableBase64ScriptEncoding: enableBase64ScriptEncoding ?? self.enableBase64ScriptEncoding,
            enableUnicodeQuoteNormalization: enableUnicodeQuoteNormalization ?? self.enableUnicodeQuoteNormalization,
            debugMode: debugMode ?? self.debugMode,
            enableNetworkMonitoring: enableNetworkMonitoring ?? self.enableNetworkMonitoring,
            maxNetworkLogCount: maxNetworkLogCount ?? self.maxNetworkLogCount,
            slowRequestThreshold: slowRequestThreshold ?? self.slowRequestThreshold,
            localizations: localizations ?? self.localizations,
            theme: theme ?? self.theme,
            onScriptExecuted: onScriptExecuted ?? self.onScriptExecuted,
            onConsoleLog: onConsoleLog ?? self.onConsoleLog,
            onNetworkLog: onNetworkLog ?? self.onNetworkLog,
            onError: onError ?? self.onError
        )
    }

    /// Development configuration preset.
    public static let development = WebViewInspectorConfig(
        maxConsoleLogCount: 500,
        enableScriptHistory: true,
        maxScriptHistoryCount: 15,
        enableAutoResultLogging: true,
        enableBase64ScriptEncoding: false,
        enableUnicodeQuoteNormalization: true,
        debugMode: true,
        enableNetworkMonitoring: false
    )

    /// Production configuration preset.
    public static let production = WebViewInspectorConfig(
        maxConsoleLogCount: 100,
        enableScriptHistory: false,
        maxScriptHistoryCount: 15,
        enableAutoResultLogging: false,
        enableBase64ScriptEncoding: true,
        enableUnicodeQuoteNormalization: true,
        debugMode: false,
        enableNetworkMonitoring: false
    )
}
