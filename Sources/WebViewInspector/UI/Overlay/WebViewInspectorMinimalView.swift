//
//  WebViewInspectorMinimalView.swift
//  WebViewInspector
//
//  Compact draggable pill-shaped minimal inspector view with active WebView dot
//  and live console + network error count badge.
//

#if canImport(UIKit)
import UIKit

/// Compact draggable pill displayed when the floating inspector is in `.minimal` mode.
final class WebViewInspectorMinimalView: UIView {

    var onRestore: (() -> Void)?

    private var theme: WebViewInspectorTheme
    private var hasActiveWebViews: Bool = false
    private var errorCount: Int = 0

    private let iconContainer = UIView()
    private let iconView = UIImageView()
    private let activeDot = UIView()
    private let errorBadge = UILabel()
    private let contentStack = UIStackView()

    init(theme: WebViewInspectorTheme) {
        self.theme = theme
        super.init(frame: .zero)
        setupViews()
        applyTheme()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupViews() {
        layer.borderWidth = 1.2
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = 0.28
        layer.shadowRadius = 8
        layer.shadowOffset = CGSize(width: 0, height: 3)

        iconView.image = UIImage(
            systemName: "ladybug.fill",
            withConfiguration: UIImage.SymbolConfiguration(pointSize: 16, weight: .semibold)
        )
        iconView.contentMode = .scaleAspectFit
        iconView.translatesAutoresizingMaskIntoConstraints = false
        iconContainer.addSubview(iconView)

        activeDot.layer.cornerRadius = 3
        activeDot.isHidden = true
        activeDot.translatesAutoresizingMaskIntoConstraints = false
        iconContainer.addSubview(activeDot)

        NSLayoutConstraint.activate([
            iconView.topAnchor.constraint(equalTo: iconContainer.topAnchor),
            iconView.bottomAnchor.constraint(equalTo: iconContainer.bottomAnchor),
            iconView.leadingAnchor.constraint(equalTo: iconContainer.leadingAnchor),
            iconView.trailingAnchor.constraint(equalTo: iconContainer.trailingAnchor),

            activeDot.widthAnchor.constraint(equalToConstant: 6),
            activeDot.heightAnchor.constraint(equalToConstant: 6),
            activeDot.topAnchor.constraint(equalTo: iconContainer.topAnchor, constant: -1),
            activeDot.trailingAnchor.constraint(equalTo: iconContainer.trailingAnchor, constant: 2)
        ])

        errorBadge.font = .monospacedSystemFont(ofSize: 9, weight: .bold)
        errorBadge.textColor = .white
        errorBadge.textAlignment = .center
        errorBadge.layer.cornerRadius = 7
        errorBadge.clipsToBounds = true
        errorBadge.isHidden = true

        contentStack.axis = .horizontal
        contentStack.spacing = 5
        contentStack.alignment = .center
        contentStack.addArrangedSubview(iconContainer)
        contentStack.addArrangedSubview(errorBadge)
        contentStack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(contentStack)

        NSLayoutConstraint.activate([
            contentStack.centerXAnchor.constraint(equalTo: centerXAnchor),
            contentStack.centerYAnchor.constraint(equalTo: centerYAnchor)
        ])

        let tap = UITapGestureRecognizer(target: self, action: #selector(handleTap))
        addGestureRecognizer(tap)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        layer.cornerRadius = bounds.height / 2.0
    }

    func update(hasActiveWebViews: Bool, errorCount: Int, theme: WebViewInspectorTheme) {
        self.hasActiveWebViews = hasActiveWebViews
        self.errorCount = errorCount
        self.theme = theme
        applyTheme()
    }

    private func applyTheme() {
        backgroundColor = theme.surface.withAlphaComponent(theme.opacity)
        layer.borderColor = (errorCount > 0 ? theme.errorColor : theme.border).cgColor
        iconView.tintColor = theme.accent
        activeDot.backgroundColor = theme.logColor
        activeDot.isHidden = !hasActiveWebViews

        errorBadge.backgroundColor = theme.errorColor
        if errorCount > 0 {
            errorBadge.text = errorCount > 99 ? " 99+ " : " \(errorCount) "
            errorBadge.isHidden = false
        } else {
            errorBadge.isHidden = true
        }
    }

    @objc private func handleTap() {
        onRestore?()
    }
}
#endif
