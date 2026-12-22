//
//  WebViewInspectorHeaderView.swift
//  WebViewInspector
//
//  Draggable header bar with title, size-mode controls, and close button.
//

#if canImport(UIKit)
import UIKit

/// Header bar for the floating inspector overlay. Dragging is strictly bound
/// to this header so vertical list scrolling inside tabs never contends with window drag.
final class WebViewInspectorHeaderView: UIView {

    var onInspectElementTapped: (() -> Void)?
    var onMinimalTapped: (() -> Void)?
    var onMediumTapped: (() -> Void)?
    var onMaximizeTapped: (() -> Void)?
    var onCloseTapped: (() -> Void)?

    private var theme: WebViewInspectorTheme
    private var localizations: WebViewInspectorLocalizations
    private var currentSizeMode: WebViewInspectorSizeMode = .medium
    private var isElementPickerActive: Bool = false
    private var isInspectElementEnabled: Bool = false

    private let iconView = UIImageView()
    private let titleLabel = UILabel()
    private let inspectElementButton = UIButton(type: .system)
    private let minimizeButton = UIButton(type: .system)
    private let mediumButton = UIButton(type: .system)
    private let maximizeButton = UIButton(type: .system)
    private let closeButton = UIButton(type: .system)
    private let separatorView = UIView()

    init(theme: WebViewInspectorTheme, localizations: WebViewInspectorLocalizations) {
        self.theme = theme
        self.localizations = localizations
        super.init(frame: .zero)
        setupViews()
        applyTheme()
        updateSizeMode(.medium)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupViews() {
        iconView.image = UIImage(
            systemName: "ladybug.fill",
            withConfiguration: UIImage.SymbolConfiguration(pointSize: 13, weight: .semibold)
        )
        iconView.contentMode = .scaleAspectFit
        iconView.setContentHuggingPriority(.required, for: .horizontal)

        titleLabel.font = .systemFont(ofSize: 12, weight: .semibold)
        titleLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        configureControlButton(inspectElementButton, symbol: "scope", action: #selector(inspectElementAction))
        configureControlButton(minimizeButton, symbol: "minus", action: #selector(minimalAction))
        configureControlButton(mediumButton, symbol: "rectangle", action: #selector(mediumAction))
        configureControlButton(maximizeButton, symbol: "arrow.up.left.and.arrow.down.right", action: #selector(maximizeAction))
        configureControlButton(closeButton, symbol: "xmark", action: #selector(closeAction))

        let spacer = UIView()
        spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)

        let row = UIStackView(arrangedSubviews: [
            iconView, titleLabel, spacer, inspectElementButton, minimizeButton, mediumButton, maximizeButton, closeButton
        ])
        row.axis = .horizontal
        row.spacing = 6
        row.alignment = .center
        row.translatesAutoresizingMaskIntoConstraints = false
        addSubview(row)

        separatorView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(separatorView)

        NSLayoutConstraint.activate([
            heightAnchor.constraint(equalToConstant: 40),

            row.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 10),
            row.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -8),
            row.centerYAnchor.constraint(equalTo: centerYAnchor),

            separatorView.leadingAnchor.constraint(equalTo: leadingAnchor),
            separatorView.trailingAnchor.constraint(equalTo: trailingAnchor),
            separatorView.bottomAnchor.constraint(equalTo: bottomAnchor),
            separatorView.heightAnchor.constraint(equalToConstant: 1)
        ])
    }

    private func configureControlButton(_ button: UIButton, symbol: String, action: Selector) {
        let cfg = UIImage.SymbolConfiguration(pointSize: 10, weight: .bold)
        button.setImage(UIImage(systemName: symbol, withConfiguration: cfg), for: .normal)
        button.layer.cornerRadius = 5
        button.addTarget(self, action: action, for: .touchUpInside)
        button.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            button.widthAnchor.constraint(equalToConstant: 24),
            button.heightAnchor.constraint(equalToConstant: 24)
        ])
    }

    func updateStyle(theme: WebViewInspectorTheme, localizations: WebViewInspectorLocalizations) {
        self.theme = theme
        self.localizations = localizations
        applyTheme()
        updateSizeMode(currentSizeMode)
        updateInspectElementState(enabled: isInspectElementEnabled, isActive: isElementPickerActive)
    }

    func updateInspectElementState(enabled: Bool, isActive: Bool) {
        isInspectElementEnabled = enabled
        isElementPickerActive = isActive
        inspectElementButton.isEnabled = enabled
        inspectElementButton.alpha = enabled ? 1.0 : 0.4
        applyControlHighlight(inspectElementButton, active: isActive)
    }

    func updateSizeMode(_ mode: WebViewInspectorSizeMode) {
        currentSizeMode = mode
        applyControlHighlight(minimizeButton, active: mode == .minimal)
        applyControlHighlight(mediumButton, active: mode == .medium)
        applyControlHighlight(maximizeButton, active: mode == .maximized)
    }

    private func applyControlHighlight(_ button: UIButton, active: Bool) {
        button.backgroundColor = active ? theme.accentSoft : theme.surfaceSubtle
        button.tintColor = active ? theme.accent : theme.textSecondary
    }

    private func applyTheme() {
        backgroundColor = theme.surfaceElevated
        iconView.tintColor = theme.accent
        titleLabel.text = localizations.title
        titleLabel.textColor = theme.textPrimary
        separatorView.backgroundColor = theme.border

        inspectElementButton.accessibilityLabel = localizations.inspectElementTooltip
        minimizeButton.accessibilityLabel = localizations.minimizeTooltip
        mediumButton.accessibilityLabel = localizations.mediumTooltip
        maximizeButton.accessibilityLabel = localizations.maximizeTooltip
        closeButton.accessibilityLabel = localizations.closeTooltip
        closeButton.backgroundColor = theme.errorColor.withAlphaComponent(0.14)
        closeButton.tintColor = theme.errorColor
    }

    @objc private func inspectElementAction() { onInspectElementTapped?() }
    @objc private func minimalAction() { onMinimalTapped?() }
    @objc private func mediumAction() { onMediumTapped?() }
    @objc private func maximizeAction() { onMaximizeTapped?() }
    @objc private func closeAction() { onCloseTapped?() }
}
#endif
