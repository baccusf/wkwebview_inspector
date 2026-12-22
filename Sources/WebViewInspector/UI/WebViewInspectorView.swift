//
//  WebViewInspectorView.swift
//  WebViewInspector
//
//  Backward-compatible shell view composing WebViewInspectorHeaderView and
//  WebViewInspectorPanelView. For standalone embedding without floating chrome,
//  use WebViewInspectorPanelView directly.
//

#if canImport(UIKit)
import UIKit

/// Backward-compatible inspector view composing the DevTools header and embeddable panel.
public final class WebViewInspectorView: UIView {

    public let panelView: WebViewInspectorPanelView
    private let headerView: WebViewInspectorHeaderView

    public var onRequestSizeChange: ((WebViewInspectorSizeMode) -> Void)?
    public var onRequestClose: (() -> Void)?

    public init(
        inspector: WebViewInspectorProtocol = WebViewInspector.instance,
        theme: WebViewInspectorTheme? = nil,
        localizations: WebViewInspectorLocalizations? = nil
    ) {
        let resolvedTheme = theme ?? inspector.config.theme
        let resolvedLoc = localizations ?? inspector.config.localizations
        self.headerView = WebViewInspectorHeaderView(theme: resolvedTheme, localizations: resolvedLoc)
        self.panelView = WebViewInspectorPanelView(
            inspector: inspector,
            theme: resolvedTheme,
            localizations: resolvedLoc
        )
        super.init(frame: .zero)
        setupView(theme: resolvedTheme)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupView(theme: WebViewInspectorTheme) {
        backgroundColor = theme.surface
        headerView.translatesAutoresizingMaskIntoConstraints = false
        panelView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(headerView)
        addSubview(panelView)

        NSLayoutConstraint.activate([
            headerView.topAnchor.constraint(equalTo: topAnchor),
            headerView.leadingAnchor.constraint(equalTo: leadingAnchor),
            headerView.trailingAnchor.constraint(equalTo: trailingAnchor),

            panelView.topAnchor.constraint(equalTo: headerView.bottomAnchor),
            panelView.leadingAnchor.constraint(equalTo: leadingAnchor),
            panelView.trailingAnchor.constraint(equalTo: trailingAnchor),
            panelView.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])

        headerView.onMinimalTapped = { [weak self] in self?.onRequestSizeChange?(.minimal) }
        headerView.onMediumTapped = { [weak self] in self?.onRequestSizeChange?(.medium) }
        headerView.onMaximizeTapped = { [weak self] in self?.onRequestSizeChange?(.maximized) }
        headerView.onCloseTapped = { [weak self] in self?.onRequestClose?() }
    }

    public func updateForSizeMode(_ sizeMode: WebViewInspectorSizeMode) {
        headerView.updateSizeMode(sizeMode)
        panelView.isHidden = (sizeMode == .minimal)
    }

    public func updateConsoleLogs() {}
    public func updateWebViewSelector() {}
}
#endif
