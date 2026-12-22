//
//  WebViewInspectorWebViewSelectorView.swift
//  WebViewInspector
//
//  Compact single-row WebView selector using native iOS 15+ UIMenu.
//

#if canImport(UIKit)
import UIKit

/// Compact single-row WebView selector with live status dot and native `UIMenu`.
final class WebViewInspectorWebViewSelectorView: UIView {

    var onSelectWebView: ((String) -> Void)?

    private var theme: WebViewInspectorTheme
    private var localizations: WebViewInspectorLocalizations
    private var webViews: [WebViewInspectorInstance] = []

    private let statusDot = UIView()
    private let selectorButton = UIButton(type: .system)
    private let chevronView = UIImageView()

    init(theme: WebViewInspectorTheme, localizations: WebViewInspectorLocalizations) {
        self.theme = theme
        self.localizations = localizations
        super.init(frame: .zero)
        setupViews()
        applyTheme()
        rebuildMenu()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupViews() {
        layer.cornerRadius = 6
        layer.borderWidth = 0.8

        statusDot.layer.cornerRadius = 3.5
        statusDot.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            statusDot.widthAnchor.constraint(equalToConstant: 7),
            statusDot.heightAnchor.constraint(equalToConstant: 7)
        ])

        selectorButton.contentHorizontalAlignment = .left
        selectorButton.titleLabel?.font = .monospacedSystemFont(ofSize: 10.5, weight: .medium)
        selectorButton.titleLabel?.lineBreakMode = .byTruncatingTail
        selectorButton.showsMenuAsPrimaryAction = true

        chevronView.image = UIImage(
            systemName: "chevron.up.chevron.down",
            withConfiguration: UIImage.SymbolConfiguration(pointSize: 9.5, weight: .semibold)
        )
        chevronView.contentMode = .scaleAspectFit
        chevronView.setContentHuggingPriority(.required, for: .horizontal)

        let row = UIStackView(arrangedSubviews: [statusDot, selectorButton, chevronView])
        row.axis = .horizontal
        row.spacing = 6
        row.alignment = .center
        row.translatesAutoresizingMaskIntoConstraints = false
        addSubview(row)

        NSLayoutConstraint.activate([
            heightAnchor.constraint(equalToConstant: 30),
            row.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 8),
            row.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -8),
            row.topAnchor.constraint(equalTo: topAnchor),
            row.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
    }

    func update(webViews: [WebViewInspectorInstance]) {
        self.webViews = webViews
        rebuildMenu()
    }

    func updateStyle(theme: WebViewInspectorTheme, localizations: WebViewInspectorLocalizations) {
        self.theme = theme
        self.localizations = localizations
        applyTheme()
        rebuildMenu()
    }

    private func applyTheme() {
        backgroundColor = theme.surfaceElevated
        layer.borderColor = theme.border.cgColor
        selectorButton.setTitleColor(theme.textPrimary, for: .normal)
        chevronView.tintColor = theme.textMuted
    }

    private func rebuildMenu() {
        if webViews.isEmpty {
            statusDot.backgroundColor = theme.textMuted
            selectorButton.setTitle(localizations.noWebViewAvailable, for: .normal)
            selectorButton.setTitleColor(theme.textMuted, for: .normal)
            selectorButton.menu = UIMenu(
                title: localizations.activeWebView,
                children: [UIAction(title: localizations.noWebViewAvailable, attributes: .disabled) { _ in }]
            )
            return
        }

        let active = webViews.first(where: { $0.isActive }) ?? webViews.first
        statusDot.backgroundColor = theme.logColor
        selectorButton.setTitleColor(theme.textPrimary, for: .normal)

        if let active = active {
            let urlText = (active.url?.isEmpty == false) ? active.url! : localizations.noUrl
            selectorButton.setTitle("\(active.id) • \(urlText)", for: .normal)
        }

        let actions = webViews.map { item -> UIAction in
            let urlText = (item.url?.isEmpty == false) ? item.url! : localizations.noUrl
            return UIAction(
                title: item.id,
                subtitle: urlText,
                state: item.isActive ? .on : .off
            ) { [weak self] _ in
                self?.onSelectWebView?(item.id)
            }
        }
        selectorButton.menu = UIMenu(title: localizations.activeWebView, children: actions)
    }
}
#endif
