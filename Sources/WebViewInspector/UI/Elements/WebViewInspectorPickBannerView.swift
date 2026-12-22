//
//  WebViewInspectorPickBannerView.swift
//  WebViewInspector
//
//  Compact top floating banner shown while interactive HTML Element Pick Mode
//  is active, leaving the rest of the screen unobstructed for touching the WKWebView.
//

#if canImport(UIKit)
import UIKit

/// Compact non-blocking banner displayed at the top of the screen during Element Pick Mode.
final class WebViewInspectorPickBannerView: UIView {

    var onCancelTapped: (() -> Void)?

    private var theme: WebViewInspectorTheme
    private var localizations: WebViewInspectorLocalizations

    private let iconView = UIImageView()
    private let messageLabel = UILabel()
    private let cancelButton = UIButton(type: .system)

    init(theme: WebViewInspectorTheme, localizations: WebViewInspectorLocalizations) {
        self.theme = theme
        self.localizations = localizations
        super.init(frame: .zero)
        setupViews()
        applyStyle(theme: theme, localizations: localizations)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupViews() {
        layer.cornerRadius = 11
        layer.borderWidth = 1.1
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = 0.28
        layer.shadowRadius = 12
        layer.shadowOffset = CGSize(width: 0, height: 4)

        let symCfg = UIImage.SymbolConfiguration(pointSize: 13, weight: .semibold)
        iconView.image = UIImage(systemName: "scope", withConfiguration: symCfg)
        iconView.contentMode = .scaleAspectFit
        iconView.setContentHuggingPriority(.required, for: .horizontal)

        messageLabel.font = .systemFont(ofSize: 11, weight: .semibold)
        messageLabel.numberOfLines = 1
        messageLabel.lineBreakMode = .byTruncatingTail
        messageLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        var btnCfg = UIButton.Configuration.plain()
        btnCfg.contentInsets = NSDirectionalEdgeInsets(top: 4, leading: 9, bottom: 4, trailing: 9)
        cancelButton.configuration = btnCfg
        cancelButton.layer.cornerRadius = 6
        cancelButton.layer.borderWidth = 0.8
        cancelButton.setContentHuggingPriority(.required, for: .horizontal)
        cancelButton.addAction(UIAction { [weak self] _ in
            self?.onCancelTapped?()
        }, for: .touchUpInside)

        let stack = UIStackView(arrangedSubviews: [iconView, messageLabel, cancelButton])
        stack.axis = .horizontal
        stack.spacing = 8
        stack.alignment = .center
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: topAnchor, constant: 8),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -8),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 12),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -10)
        ])
    }

    func applyStyle(theme: WebViewInspectorTheme, localizations: WebViewInspectorLocalizations) {
        self.theme = theme
        self.localizations = localizations

        backgroundColor = theme.surfaceElevated.withAlphaComponent(0.96)
        layer.borderColor = theme.accent.withAlphaComponent(0.75).cgColor
        iconView.tintColor = theme.accent
        messageLabel.text = localizations.pickElementBannerText
        messageLabel.textColor = theme.textPrimary

        cancelButton.configuration?.attributedTitle = AttributedString(
            localizations.cancel,
            attributes: AttributeContainer([.font: UIFont.systemFont(ofSize: 10.5, weight: .semibold)])
        )
        cancelButton.configuration?.baseForegroundColor = theme.errorColor
        cancelButton.backgroundColor = theme.errorColor.withAlphaComponent(0.14)
        cancelButton.layer.borderColor = theme.errorColor.withAlphaComponent(0.45).cgColor
    }
}
#endif
