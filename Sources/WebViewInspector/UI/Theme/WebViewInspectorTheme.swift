//
//  WebViewInspectorTheme.swift
//  WebViewInspector
//
//  Modern DevTools color palette with dark, light, and dynamic system presets.
//

import Foundation

#if canImport(UIKit)
import UIKit
public typealias WebViewInspectorColor = UIColor
#elseif canImport(AppKit)
import AppKit
public typealias WebViewInspectorColor = NSColor
#endif

/// Visual theme configuration for WebView Inspector overlay and embeddable panel.
public struct WebViewInspectorTheme: @unchecked Sendable {
    public let surface: WebViewInspectorColor
    public let surfaceElevated: WebViewInspectorColor
    public let surfaceSubtle: WebViewInspectorColor
    public let consoleBackground: WebViewInspectorColor
    public let border: WebViewInspectorColor
    public let textPrimary: WebViewInspectorColor
    public let textSecondary: WebViewInspectorColor
    public let textMuted: WebViewInspectorColor
    public let accent: WebViewInspectorColor
    public let accentSoft: WebViewInspectorColor
    public let logColor: WebViewInspectorColor
    public let warnColor: WebViewInspectorColor
    public let errorColor: WebViewInspectorColor
    public let debugColor: WebViewInspectorColor
    public let infoColor: WebViewInspectorColor
    public let resultText: WebViewInspectorColor
    public let jsonKey: WebViewInspectorColor
    public let jsonString: WebViewInspectorColor
    public let jsonNumber: WebViewInspectorColor
    public let jsonBool: WebViewInspectorColor
    public let jsonNull: WebViewInspectorColor
    public let bookmarkColor: WebViewInspectorColor
    public let borderRadius: CGFloat
    public let opacity: CGFloat

    public init(
        surface: WebViewInspectorColor,
        surfaceElevated: WebViewInspectorColor,
        surfaceSubtle: WebViewInspectorColor,
        consoleBackground: WebViewInspectorColor,
        border: WebViewInspectorColor,
        textPrimary: WebViewInspectorColor,
        textSecondary: WebViewInspectorColor,
        textMuted: WebViewInspectorColor,
        accent: WebViewInspectorColor,
        accentSoft: WebViewInspectorColor,
        logColor: WebViewInspectorColor,
        warnColor: WebViewInspectorColor,
        errorColor: WebViewInspectorColor,
        debugColor: WebViewInspectorColor,
        infoColor: WebViewInspectorColor,
        resultText: WebViewInspectorColor,
        jsonKey: WebViewInspectorColor,
        jsonString: WebViewInspectorColor,
        jsonNumber: WebViewInspectorColor,
        jsonBool: WebViewInspectorColor,
        jsonNull: WebViewInspectorColor,
        bookmarkColor: WebViewInspectorColor,
        borderRadius: CGFloat = 12.0,
        opacity: CGFloat = 0.96
    ) {
        self.surface = surface
        self.surfaceElevated = surfaceElevated
        self.surfaceSubtle = surfaceSubtle
        self.consoleBackground = consoleBackground
        self.border = border
        self.textPrimary = textPrimary
        self.textSecondary = textSecondary
        self.textMuted = textMuted
        self.accent = accent
        self.accentSoft = accentSoft
        self.logColor = logColor
        self.warnColor = warnColor
        self.errorColor = errorColor
        self.debugColor = debugColor
        self.infoColor = infoColor
        self.resultText = resultText
        self.jsonKey = jsonKey
        self.jsonString = jsonString
        self.jsonNumber = jsonNumber
        self.jsonBool = jsonBool
        self.jsonNull = jsonNull
        self.bookmarkColor = bookmarkColor
        self.borderRadius = borderRadius
        self.opacity = opacity
    }

    // MARK: - Presets

    /// Modern slate dark DevTools theme (default).
    public static let dark = WebViewInspectorTheme(
        surface: hex(0x111318),
        surfaceElevated: hex(0x181C24),
        surfaceSubtle: hex(0x212633),
        consoleBackground: hex(0x0C0E12),
        border: hex(0x2B3140),
        textPrimary: hex(0xF1F5F9),
        textSecondary: hex(0x94A3B8),
        textMuted: hex(0x64748B),
        accent: hex(0x3B82F6),
        accentSoft: hex(0x3B82F6, alpha: 0.16),
        logColor: hex(0x22C55E),
        warnColor: hex(0xF59E0B),
        errorColor: hex(0xEF4444),
        debugColor: hex(0x38BDF8),
        infoColor: hex(0x94A3B8),
        resultText: hex(0x93C5FD),
        jsonKey: hex(0x7DD3FC),
        jsonString: hex(0x86EFAC),
        jsonNumber: hex(0xFCD34D),
        jsonBool: hex(0xC4B5FD),
        jsonNull: hex(0x94A3B8),
        bookmarkColor: hex(0xFBBF24),
        borderRadius: 12.0,
        opacity: 0.96
    )

    /// Clean high-contrast light DevTools theme.
    public static let light = WebViewInspectorTheme(
        surface: hex(0xFFFFFF),
        surfaceElevated: hex(0xF8FAFC),
        surfaceSubtle: hex(0xEFF3F8),
        consoleBackground: hex(0xF8FAFC),
        border: hex(0xE2E8F0),
        textPrimary: hex(0x0F172A),
        textSecondary: hex(0x475569),
        textMuted: hex(0x94A3B8),
        accent: hex(0x2563EB),
        accentSoft: hex(0x2563EB, alpha: 0.12),
        logColor: hex(0x16A34A),
        warnColor: hex(0xD97706),
        errorColor: hex(0xDC2626),
        debugColor: hex(0x0284C7),
        infoColor: hex(0x64748B),
        resultText: hex(0x1D4ED8),
        jsonKey: hex(0x0369A1),
        jsonString: hex(0x15803D),
        jsonNumber: hex(0xB45309),
        jsonBool: hex(0x6D28D9),
        jsonNull: hex(0x64748B),
        bookmarkColor: hex(0xD97706),
        borderRadius: 12.0,
        opacity: 0.98
    )

    /// Dynamic theme that automatically adapts to the system Light / Dark appearance.
    public static let system = WebViewInspectorTheme(
        surface: dynamic(dark: dark.surface, light: light.surface),
        surfaceElevated: dynamic(dark: dark.surfaceElevated, light: light.surfaceElevated),
        surfaceSubtle: dynamic(dark: dark.surfaceSubtle, light: light.surfaceSubtle),
        consoleBackground: dynamic(dark: dark.consoleBackground, light: light.consoleBackground),
        border: dynamic(dark: dark.border, light: light.border),
        textPrimary: dynamic(dark: dark.textPrimary, light: light.textPrimary),
        textSecondary: dynamic(dark: dark.textSecondary, light: light.textSecondary),
        textMuted: dynamic(dark: dark.textMuted, light: light.textMuted),
        accent: dynamic(dark: dark.accent, light: light.accent),
        accentSoft: dynamic(dark: dark.accentSoft, light: light.accentSoft),
        logColor: dynamic(dark: dark.logColor, light: light.logColor),
        warnColor: dynamic(dark: dark.warnColor, light: light.warnColor),
        errorColor: dynamic(dark: dark.errorColor, light: light.errorColor),
        debugColor: dynamic(dark: dark.debugColor, light: light.debugColor),
        infoColor: dynamic(dark: dark.infoColor, light: light.infoColor),
        resultText: dynamic(dark: dark.resultText, light: light.resultText),
        jsonKey: dynamic(dark: dark.jsonKey, light: light.jsonKey),
        jsonString: dynamic(dark: dark.jsonString, light: light.jsonString),
        jsonNumber: dynamic(dark: dark.jsonNumber, light: light.jsonNumber),
        jsonBool: dynamic(dark: dark.jsonBool, light: light.jsonBool),
        jsonNull: dynamic(dark: dark.jsonNull, light: light.jsonNull),
        bookmarkColor: dynamic(dark: dark.bookmarkColor, light: light.bookmarkColor),
        borderRadius: 12.0,
        opacity: 0.97
    )

    /// Returns the semantic color for a console level.
    public func color(for level: WebViewInspectorConsoleLevel) -> WebViewInspectorColor {
        switch level {
        case .error: return errorColor
        case .warning: return warnColor
        case .debug: return debugColor
        case .log: return logColor
        case .info: return infoColor
        }
    }

    /// Creates a copy of this theme with selectively overridden fields.
    public func copyWith(
        surface: WebViewInspectorColor? = nil,
        surfaceElevated: WebViewInspectorColor? = nil,
        surfaceSubtle: WebViewInspectorColor? = nil,
        consoleBackground: WebViewInspectorColor? = nil,
        border: WebViewInspectorColor? = nil,
        textPrimary: WebViewInspectorColor? = nil,
        textSecondary: WebViewInspectorColor? = nil,
        textMuted: WebViewInspectorColor? = nil,
        accent: WebViewInspectorColor? = nil,
        accentSoft: WebViewInspectorColor? = nil,
        logColor: WebViewInspectorColor? = nil,
        warnColor: WebViewInspectorColor? = nil,
        errorColor: WebViewInspectorColor? = nil,
        debugColor: WebViewInspectorColor? = nil,
        infoColor: WebViewInspectorColor? = nil,
        resultText: WebViewInspectorColor? = nil,
        jsonKey: WebViewInspectorColor? = nil,
        jsonString: WebViewInspectorColor? = nil,
        jsonNumber: WebViewInspectorColor? = nil,
        jsonBool: WebViewInspectorColor? = nil,
        jsonNull: WebViewInspectorColor? = nil,
        bookmarkColor: WebViewInspectorColor? = nil,
        borderRadius: CGFloat? = nil,
        opacity: CGFloat? = nil
    ) -> WebViewInspectorTheme {
        return WebViewInspectorTheme(
            surface: surface ?? self.surface,
            surfaceElevated: surfaceElevated ?? self.surfaceElevated,
            surfaceSubtle: surfaceSubtle ?? self.surfaceSubtle,
            consoleBackground: consoleBackground ?? self.consoleBackground,
            border: border ?? self.border,
            textPrimary: textPrimary ?? self.textPrimary,
            textSecondary: textSecondary ?? self.textSecondary,
            textMuted: textMuted ?? self.textMuted,
            accent: accent ?? self.accent,
            accentSoft: accentSoft ?? self.accentSoft,
            logColor: logColor ?? self.logColor,
            warnColor: warnColor ?? self.warnColor,
            errorColor: errorColor ?? self.errorColor,
            debugColor: debugColor ?? self.debugColor,
            infoColor: infoColor ?? self.infoColor,
            resultText: resultText ?? self.resultText,
            jsonKey: jsonKey ?? self.jsonKey,
            jsonString: jsonString ?? self.jsonString,
            jsonNumber: jsonNumber ?? self.jsonNumber,
            jsonBool: jsonBool ?? self.jsonBool,
            jsonNull: jsonNull ?? self.jsonNull,
            bookmarkColor: bookmarkColor ?? self.bookmarkColor,
            borderRadius: borderRadius ?? self.borderRadius,
            opacity: opacity ?? self.opacity
        )
    }

    // MARK: - Color Helpers

    private static func hex(_ rgb: UInt32, alpha: CGFloat = 1.0) -> WebViewInspectorColor {
        let r = CGFloat((rgb >> 16) & 0xFF) / 255.0
        let g = CGFloat((rgb >> 8) & 0xFF) / 255.0
        let b = CGFloat(rgb & 0xFF) / 255.0
        return WebViewInspectorColor(red: r, green: g, blue: b, alpha: alpha)
    }

    private static func dynamic(
        dark: WebViewInspectorColor,
        light: WebViewInspectorColor
    ) -> WebViewInspectorColor {
        #if canImport(UIKit)
        return UIColor { traits in
            traits.userInterfaceStyle == .dark ? dark : light
        }
        #elseif canImport(AppKit)
        return NSColor(name: nil) { appearance in
            let match = appearance.bestMatch(from: [.darkAqua, .aqua])
            return match == .darkAqua ? dark : light
        }
        #endif
    }
}
