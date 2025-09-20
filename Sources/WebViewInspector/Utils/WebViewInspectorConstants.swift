//
//  WebViewInspectorConstants.swift
//  WebViewInspector
//
//  Constants matching Flutter implementation exactly
//

import Foundation

#if canImport(UIKit)
import UIKit
#endif


/// Constants for WebView Inspector matching Flutter implementation
public struct WebViewInspectorConstants {

    // MARK: - Widget Dimensions

    /// Default widget width (350px from Flutter)
    public static let defaultWidgetWidth: CGFloat = 350

    /// Default widget height (400px from Flutter)
    public static let defaultWidgetHeight: CGFloat = 400

    /// Minimal widget width (44px) - compact icon-only header
    public static let minimalWidgetWidth: CGFloat = 44

    /// Minimal widget height (50px) - matches standard header height
    public static let minimalWidgetHeight: CGFloat = 50

    /// Header height (50px)
    public static let headerHeight: CGFloat = 50

    /// Default padding (8px)
    public static let defaultPadding: CGFloat = 8

    /// Script input min height (32px)
    public static let scriptInputMinHeight: CGFloat = 32

    /// Script input max height (200px)
    public static let scriptInputMaxHeight: CGFloat = 200

    // MARK: - Animation Duration

    /// Show/hide animation duration
    public static let animationDuration: TimeInterval = 0.3

    // MARK: - History Management

    /// Maximum history count
    public static let maxHistoryCount: Int = 100

    /// Default console log limit
    public static let defaultConsoleLogLimit: Int = 1000

    // MARK: - Font Sizes

    /// Default font size (12pt)
    public static let defaultFontSize: CGFloat = 12

    /// Small font size (10pt)
    public static let smallFontSize: CGFloat = 10

    /// Very small font size (9pt)
    public static let verySmallFontSize: CGFloat = 9
}

#if canImport(UIKit)
/// UI Colors matching Flutter implementation
public struct WebViewInspectorColors {

    /// Background color (black with 90% opacity)
    public static let background = UIColor.black.withAlphaComponent(0.9)

    /// Header background color
    public static let headerBackground = UIColor.systemGray

    /// Console log color (green)
    public static let consoleLog = UIColor.systemGreen

    /// Console warning color (orange)
    public static let consoleWarning = UIColor.systemOrange

    /// Console error color (red)
    public static let consoleError = UIColor.systemRed

    /// Text color (white)
    public static let text = UIColor.white

    /// Button background color
    public static let buttonBackground = UIColor.systemBlue

    /// Input background color
    public static let inputBackground = UIColor.systemGray6

    /// Input text color
    public static let inputText = UIColor.label

    /// Separator color
    public static let separator = UIColor.separator

    /// Active indicator color (green)
    public static let activeIndicator = UIColor.systemGreen

    /// Inactive indicator color (gray)
    public static let inactiveIndicator = UIColor.systemGray
}
#endif
