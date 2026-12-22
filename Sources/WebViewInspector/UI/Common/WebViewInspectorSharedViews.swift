//
//  WebViewInspectorSharedViews.swift
//  WebViewInspector
//
//  Reusable DevTools UIKit primitives (section cards, action chips, empty states,
//  compact inputs, wrap flow layout, and copied badges) shared across inspector tabs.
//

#if canImport(UIKit)
import UIKit

// MARK: - Section Card

/// Styled rounded card container for grouping structured inspector details.
final class WebViewInspectorSectionCard: UIView {

    let contentStack = UIStackView()

    init(theme: WebViewInspectorTheme, padding: UIEdgeInsets = UIEdgeInsets(top: 8, left: 8, bottom: 8, right: 8)) {
        super.init(frame: .zero)
        layer.cornerRadius = 7
        layer.borderWidth = 0.8

        contentStack.axis = .vertical
        contentStack.spacing = 6
        contentStack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(contentStack)

        NSLayoutConstraint.activate([
            contentStack.topAnchor.constraint(equalTo: topAnchor, constant: padding.top),
            contentStack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: padding.left),
            contentStack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -padding.right),
            contentStack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -padding.bottom)
        ])

        applyTheme(theme)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func applyTheme(_ theme: WebViewInspectorTheme) {
        backgroundColor = theme.surfaceElevated
        layer.borderColor = theme.border.cgColor
    }
}

// MARK: - Action Chip

/// Compact pill button with SF Symbol icon and label supporting normal, highlight, and danger variants.
final class WebViewInspectorActionChip: UIButton {

    enum Style {
        case normal
        case highlight
        case danger
    }

    private let chipStyle: Style
    private var tapHandler: (() -> Void)?

    init(
        icon: String?,
        title: String,
        style: Style = .normal,
        theme: WebViewInspectorTheme,
        onTap: @escaping () -> Void
    ) {
        self.chipStyle = style
        self.tapHandler = onTap
        super.init(frame: .zero)

        layer.cornerRadius = 5
        layer.borderWidth = 0.7

        var config = UIButton.Configuration.plain()
        config.contentInsets = NSDirectionalEdgeInsets(top: 4, leading: 7, bottom: 4, trailing: 7)
        config.imagePadding = 4
        if let icon = icon {
            let symCfg = UIImage.SymbolConfiguration(pointSize: 9.5, weight: .semibold)
            config.image = UIImage(systemName: icon, withConfiguration: symCfg)
        }
        config.attributedTitle = AttributedString(
            title,
            attributes: AttributeContainer([.font: UIFont.systemFont(ofSize: 10, weight: .semibold)])
        )
        configuration = config

        addAction(UIAction { [weak self] _ in
            self?.tapHandler?()
        }, for: .touchUpInside)

        applyTheme(theme)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func applyTheme(_ theme: WebViewInspectorTheme) {
        let fg: UIColor
        let bg: UIColor
        let border: UIColor

        switch chipStyle {
        case .normal:
            fg = theme.textPrimary
            bg = theme.surfaceSubtle
            border = theme.border
        case .highlight:
            fg = theme.accent
            bg = theme.accentSoft
            border = theme.accent.withAlphaComponent(0.45)
        case .danger:
            fg = theme.errorColor
            bg = theme.errorColor.withAlphaComponent(0.14)
            border = theme.errorColor.withAlphaComponent(0.45)
        }

        backgroundColor = bg
        layer.borderColor = border.cgColor
        tintColor = fg
        configuration?.baseForegroundColor = fg
    }
}

// MARK: - Empty State View

/// Centered icon + message placeholder shown when a tab has no active data.
final class WebViewInspectorEmptyStateView: UIView {

    private let iconView = UIImageView()
    private let messageLabel = UILabel()

    init(icon: String, message: String, accentIcon: Bool = false, theme: WebViewInspectorTheme) {
        super.init(frame: .zero)

        let symCfg = UIImage.SymbolConfiguration(pointSize: 24, weight: .medium)
        iconView.image = UIImage(systemName: icon, withConfiguration: symCfg)
        iconView.contentMode = .scaleAspectFit

        messageLabel.text = message
        messageLabel.font = .systemFont(ofSize: 11.5, weight: .medium)
        messageLabel.textAlignment = .center
        messageLabel.numberOfLines = 0

        let stack = UIStackView(arrangedSubviews: [iconView, messageLabel])
        stack.axis = .vertical
        stack.spacing = 8
        stack.alignment = .center
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)

        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: centerYAnchor),
            stack.leadingAnchor.constraint(greaterThanOrEqualTo: leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor, constant: -20)
        ])

        applyTheme(theme, accentIcon: accentIcon)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func update(icon: String, message: String, accentIcon: Bool = false, theme: WebViewInspectorTheme) {
        let symCfg = UIImage.SymbolConfiguration(pointSize: 24, weight: .medium)
        iconView.image = UIImage(systemName: icon, withConfiguration: symCfg)
        messageLabel.text = message
        applyTheme(theme, accentIcon: accentIcon)
    }

    func applyTheme(_ theme: WebViewInspectorTheme, accentIcon: Bool = false) {
        iconView.tintColor = accentIcon ? theme.accent : theme.textMuted
        messageLabel.textColor = theme.textSecondary
    }
}

// MARK: - Compact Input Field

/// Compact monospaced text field styled for inline filters and live DOM composers.
final class WebViewInspectorCompactTextField: UITextField {

    private let horizontalPadding: CGFloat = 8

    init(placeholder: String, theme: WebViewInspectorTheme, height: CGFloat = 28) {
        super.init(frame: .zero)
        font = .monospacedSystemFont(ofSize: 10.5, weight: .regular)
        autocapitalizationType = .none
        autocorrectionType = .no
        smartQuotesType = .no
        smartDashesType = .no
        clearButtonMode = .whileEditing
        layer.cornerRadius = 5
        layer.borderWidth = 0.8
        translatesAutoresizingMaskIntoConstraints = false
        heightAnchor.constraint(equalToConstant: height).isActive = true
        applyTheme(theme, placeholder: placeholder)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func applyTheme(_ theme: WebViewInspectorTheme, placeholder: String? = nil) {
        backgroundColor = theme.consoleBackground
        layer.borderColor = theme.border.cgColor
        textColor = theme.textPrimary
        tintColor = theme.accent
        let textToUse = placeholder ?? self.placeholder ?? ""
        attributedPlaceholder = NSAttributedString(
            string: textToUse,
            attributes: [.foregroundColor: theme.textMuted]
        )
    }

    override func textRect(forBounds bounds: CGRect) -> CGRect {
        return bounds.insetBy(dx: horizontalPadding, dy: 0)
    }

    override func editingRect(forBounds bounds: CGRect) -> CGRect {
        return bounds.insetBy(dx: horizontalPadding, dy: 0)
    }
}

// MARK: - Copied Badge

/// Transient pill badge displayed after copying a selector, XPath, or snippet.
final class WebViewInspectorCopiedBadge: UIView {

    private let label = UILabel()

    init(theme: WebViewInspectorTheme) {
        super.init(frame: .zero)
        layer.cornerRadius = 4
        layer.borderWidth = 0.7

        label.font = .systemFont(ofSize: 9.5, weight: .bold)
        label.translatesAutoresizingMaskIntoConstraints = false
        addSubview(label)

        NSLayoutConstraint.activate([
            label.topAnchor.constraint(equalTo: topAnchor, constant: 2),
            label.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -2),
            label.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 6),
            label.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -6)
        ])

        isHidden = true
        applyTheme(theme)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func show(text: String) {
        label.text = text
        isHidden = false
    }

    func hide() {
        isHidden = true
    }

    func applyTheme(_ theme: WebViewInspectorTheme) {
        backgroundColor = theme.logColor.withAlphaComponent(0.16)
        layer.borderColor = theme.logColor.withAlphaComponent(0.45).cgColor
        label.textColor = theme.logColor
    }
}

// MARK: - Wrap Flow Stack

/// Lightweight horizontal wrapping container for action chips inside vertical scroll stacks.
final class WebViewInspectorWrapView: UIView {

    private let horizontalSpacing: CGFloat
    private let verticalSpacing: CGFloat
    private var arrangedViews: [UIView] = []
    private var lastLayoutWidth: CGFloat = 0

    init(horizontalSpacing: CGFloat = 5, verticalSpacing: CGFloat = 5) {
        self.horizontalSpacing = horizontalSpacing
        self.verticalSpacing = verticalSpacing
        super.init(frame: .zero)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func setItems(_ views: [UIView]) {
        for old in arrangedViews {
            old.removeFromSuperview()
        }
        arrangedViews = views
        for view in views {
            addSubview(view)
        }
        lastLayoutWidth = 0
        setNeedsLayout()
        invalidateIntrinsicContentSize()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let width = bounds.width
        guard width > 0 else { return }
        _ = layoutItems(in: width, applyFrames: true)
        if abs(width - lastLayoutWidth) > 0.5 {
            lastLayoutWidth = width
            invalidateIntrinsicContentSize()
        }
    }

    override var intrinsicContentSize: CGSize {
        let width = bounds.width > 0 ? bounds.width : 280
        let height = layoutItems(in: width, applyFrames: false)
        return CGSize(width: UIView.noIntrinsicMetric, height: height)
    }

    @discardableResult
    private func layoutItems(in maxWidth: CGFloat, applyFrames: Bool) -> CGFloat {
        guard !arrangedViews.isEmpty else { return 0 }
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0

        for view in arrangedViews {
            let fitting = view.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize)
            let itemWidth = min(fitting.width, maxWidth)
            let itemHeight = fitting.height

            if x > 0 && x + itemWidth > maxWidth {
                x = 0
                y += rowHeight + verticalSpacing
                rowHeight = 0
            }

            if applyFrames {
                view.frame = CGRect(x: x, y: y, width: itemWidth, height: itemHeight)
            }

            x += itemWidth + horizontalSpacing
            rowHeight = max(rowHeight, itemHeight)
        }

        return y + rowHeight
    }
}
#endif
