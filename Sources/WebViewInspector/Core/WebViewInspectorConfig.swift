//
//  WebViewInspectorConfig.swift
//  WebViewInspector
//
//  Configuration and data models for WebView Inspector
//

import Foundation

// MARK: - Console Message Level

/// Console message level enumeration
public enum WebViewInspectorConsoleLevel: String, CaseIterable {
    case log = "log"
    case warning = "warning"
    case error = "error"
    case info = "info"

    /// Display text for the level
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
        }
    }
}

// MARK: - Console Message

/// Console message model
public struct WebViewInspectorConsoleMessage {
    public let webViewId: String
    public let level: WebViewInspectorConsoleLevel
    public let message: String
    public let timestamp: Date

    public init(webViewId: String, level: WebViewInspectorConsoleLevel, message: String, timestamp: Date) {
        self.webViewId = webViewId
        self.level = level
        self.message = message
        self.timestamp = timestamp
    }

    /// Formatted timestamp string (HH:mm:ss)
    public var formattedTimestamp: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        return formatter.string(from: timestamp)
    }

    /// Console display string
    public var displayString: String {
        return "[\(formattedTimestamp)] [\(webViewId)] [\(level.displayText)] \(message)"
    }
}

// MARK: - WebView Instance

/// WebView instance model for tracking registered WebViews
public struct WebViewInspectorInstance {
    public let id: String
    public let webView: AnyObject // WKWebView
    public var url: String?
    public var isActive: Bool

    public init(id: String, webView: AnyObject, url: String? = nil, isActive: Bool = false) {
        self.id = id
        self.webView = webView
        self.url = url
        self.isActive = isActive
    }
}

// MARK: - Size Mode

/// Size mode enumeration for inspector window
public enum WebViewInspectorSizeMode: CaseIterable {
    case minimal
    case medium
    case maximized

    /// Get size for the mode
    public func getSize(maximizedSize: CGSize, screenWidth: CGFloat) -> CGSize {
        switch self {
        case .minimal:
            // Compact header showing only the primary toggle button
            return CGSize(
                width: WebViewInspectorConstants.minimalWidgetWidth,
                height: WebViewInspectorConstants.headerHeight
            )
        case .medium:
            return CGSize(width: WebViewInspectorConstants.defaultWidgetWidth,
                         height: WebViewInspectorConstants.defaultWidgetHeight)
        case .maximized:
            return maximizedSize
        }
    }
}

// MARK: - Configuration

/// Configuration for WebView Inspector
public struct WebViewInspectorConfig {
    public let maxConsoleLogCount: Int
    public let enableScriptHistory: Bool
    public let enableAutoResultLogging: Bool
    public let enableBase64ScriptEncoding: Bool
    public let enableUnicodeQuoteNormalization: Bool
    public let debugMode: Bool
    public let onScriptExecuted: ((String, String) -> Void)?
    public let onConsoleLog: ((WebViewInspectorConsoleMessage) -> Void)?
    public let onError: ((Error, String) -> Void)?

    public init(
        maxConsoleLogCount: Int = 1000,
        enableScriptHistory: Bool = true,
        enableAutoResultLogging: Bool = true,
        enableBase64ScriptEncoding: Bool = false,
        enableUnicodeQuoteNormalization: Bool = true,
        debugMode: Bool = false,
        onScriptExecuted: ((String, String) -> Void)? = nil,
        onConsoleLog: ((WebViewInspectorConsoleMessage) -> Void)? = nil,
        onError: ((Error, String) -> Void)? = nil
    ) {
        self.maxConsoleLogCount = maxConsoleLogCount
        self.enableScriptHistory = enableScriptHistory
        self.enableAutoResultLogging = enableAutoResultLogging
        self.enableBase64ScriptEncoding = enableBase64ScriptEncoding
        self.enableUnicodeQuoteNormalization = enableUnicodeQuoteNormalization
        self.debugMode = debugMode
        self.onScriptExecuted = onScriptExecuted
        self.onConsoleLog = onConsoleLog
        self.onError = onError
    }

    /// Development configuration preset
    public static let development = WebViewInspectorConfig(
        maxConsoleLogCount: 500,
        enableScriptHistory: true,
        enableAutoResultLogging: true,
        enableBase64ScriptEncoding: false,
        enableUnicodeQuoteNormalization: true,
        debugMode: true
    )

    /// Production configuration preset
    public static let production = WebViewInspectorConfig(
        maxConsoleLogCount: 100,
        enableScriptHistory: false,
        enableAutoResultLogging: false,
        enableBase64ScriptEncoding: true,
        enableUnicodeQuoteNormalization: true,
        debugMode: false
    )
}
