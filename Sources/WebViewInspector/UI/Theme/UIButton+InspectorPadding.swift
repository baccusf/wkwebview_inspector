//
//  UIButton+InspectorPadding.swift
//  WebViewInspector
//
//  iOS 15+ UIButton.Configuration padding helper replacing deprecated contentEdgeInsets.
//

#if canImport(UIKit)
import UIKit

internal extension UIButton {
    /// Applies iOS 15+ `UIButton.Configuration.plain()` content insets without triggering
    /// `contentEdgeInsets` deprecation warnings. Preserves explicit `AttributedString` fonts
    /// while applying `font` to plain titles.
    func applyInspectorPadding(
        top: CGFloat,
        leading: CGFloat,
        bottom: CGFloat,
        trailing: CGFloat,
        font: UIFont? = nil
    ) {
        var config = self.configuration ?? UIButton.Configuration.plain()
        config.contentInsets = NSDirectionalEdgeInsets(
            top: top,
            leading: leading,
            bottom: bottom,
            trailing: trailing
        )
        config.background.backgroundColor = .clear
        if let font = font {
            config.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
                var outgoing = incoming
                if outgoing.font == nil {
                    outgoing.font = font
                }
                return outgoing
            }
        }
        self.configuration = config
    }

    /// Updates button foreground color cleanly for both configured and plain UIButtons.
    func applyInspectorForegroundColor(_ color: UIColor) {
        tintColor = color
        setTitleColor(color, for: .normal)
        if var config = configuration {
            config.baseForegroundColor = color
            configuration = config
        }
    }
}
#endif
