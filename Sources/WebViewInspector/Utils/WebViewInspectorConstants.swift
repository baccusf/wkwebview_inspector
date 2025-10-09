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

    /// Minimal primary toggle button width (32px)
    public static let minimalToggleButtonWidth: CGFloat = 32

    /// Minimal widget width computed from toggle button and padding
    public static var minimalWidgetWidth: CGFloat {
        return (defaultPadding * 2) + minimalToggleButtonWidth
    }

    /// Minimal widget height (50px) - matches standard header height
    public static let minimalWidgetHeight: CGFloat = 50

    /// Header height (50px)
    public static let headerHeight: CGFloat = 50

    /// Default padding (8px)
    public static let defaultPadding: CGFloat = 8

    /// Script input preferred height (approx. 5 lines at small font)
    public static let scriptInputDefaultHeight: CGFloat = 100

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

    /// Background color (Flutter inspector style)
    public static let background = UIColor(red: 26/255, green: 27/255, blue: 29/255, alpha: 0.95)

    /// Header background color
    public static let headerBackground = UIColor(red: 34/255, green: 36/255, blue: 39/255, alpha: 1)

    /// Panel background color used by console/input containers
    public static let panelBackground = UIColor(red: 40/255, green: 43/255, blue: 48/255, alpha: 1)

    /// Accent border color matching Flutter blue
    public static let accentBorder = UIColor(red: 61/255, green: 132/255, blue: 242/255, alpha: 0.35)

    /// Console log color (green)
    public static let consoleLog = UIColor(red: 132/255, green: 199/255, blue: 99/255, alpha: 1)

    /// Console warning color (orange)
    public static let consoleWarning = UIColor(red: 246/255, green: 195/255, blue: 67/255, alpha: 1)

    /// Console error color (red)
    public static let consoleError = UIColor(red: 239/255, green: 83/255, blue: 80/255, alpha: 1)

    /// Text color (white)
    public static let text = UIColor(white: 0.95, alpha: 1)

    /// Secondary text color
    public static let secondaryText = UIColor(white: 0.75, alpha: 1)

    /// Button background color (Flutter blue)
    public static let buttonBackground = UIColor(red: 66/255, green: 133/255, blue: 244/255, alpha: 1)

    /// Button text color
    public static let buttonText = UIColor.white

    /// Input background color
    public static let inputBackground = UIColor(red: 32/255, green: 34/255, blue: 38/255, alpha: 1)

    /// Input text color
    public static let inputText = UIColor(white: 0.92, alpha: 1)

    /// Separator color
    public static let separator = UIColor(red: 66/255, green: 70/255, blue: 80/255, alpha: 1)

    /// Active indicator color (green)
    public static let activeIndicator = UIColor(red: 132/255, green: 199/255, blue: 99/255, alpha: 1)

    /// Inactive indicator color (gray)
    public static let inactiveIndicator = UIColor(red: 84/255, green: 87/255, blue: 94/255, alpha: 1)
}
#endif
