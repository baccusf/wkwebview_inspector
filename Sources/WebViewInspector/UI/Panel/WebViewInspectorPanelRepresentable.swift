//
//  WebViewInspectorPanelRepresentable.swift
//  WebViewInspector
//
//  SwiftUI wrapper for embedding WebViewInspectorPanelView directly in SwiftUI sheets or views.
//

#if canImport(UIKit) && canImport(SwiftUI)
import SwiftUI
import UIKit

/// SwiftUI view wrapping `WebViewInspectorPanelView` for seamless embedding in SwiftUI apps.
public struct WebViewInspectorPanel: UIViewRepresentable {
    private let inspector: WebViewInspectorProtocol
    private let theme: WebViewInspectorTheme?
    private let localizations: WebViewInspectorLocalizations?
    private let initialTab: WebViewInspectorTab

    public init(
        inspector: WebViewInspectorProtocol = WebViewInspector.instance,
        theme: WebViewInspectorTheme? = nil,
        localizations: WebViewInspectorLocalizations? = nil,
        initialTab: WebViewInspectorTab = .console
    ) {
        self.inspector = inspector
        self.theme = theme
        self.localizations = localizations
        self.initialTab = initialTab
    }

    public func makeUIView(context: Context) -> WebViewInspectorPanelView {
        return WebViewInspectorPanelView(
            inspector: inspector,
            theme: theme,
            localizations: localizations,
            initialTab: initialTab
        )
    }

    public func updateUIView(_ uiView: WebViewInspectorPanelView, context: Context) {
        uiView.updateStyle(
            theme: theme ?? inspector.config.theme,
            localizations: localizations ?? inspector.config.localizations
        )
    }
}
#endif
