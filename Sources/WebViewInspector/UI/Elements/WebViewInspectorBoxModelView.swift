//
//  WebViewInspectorBoxModelView.swift
//  WebViewInspector
//
//  Chrome DevTools-style nested Margin / Border / Padding / Content box model diagram.
//

#if canImport(UIKit)
import UIKit

/// Visual nested Box Model diagram showing margin, border, padding, and content dimensions.
final class WebViewInspectorBoxModelView: UIView {

    private var theme: WebViewInspectorTheme
    private var titleText: String
    private var boxModel: WebViewInspectorBoxModel = .zero

    private let card: WebViewInspectorSectionCard
    private let titleLabel = UILabel()
    private let marginBox = UIView()
    private let borderBox = UIView()
    private let paddingBox = UIView()
    private let contentBox = UIView()

    private let marginTag = UILabel()
    private let borderTag = UILabel()
    private let paddingTag = UILabel()
    private let contentLabel = UILabel()

    private let mTop = UILabel(), mRight = UILabel(), mBottom = UILabel(), mLeft = UILabel()
    private let bTop = UILabel(), bRight = UILabel(), bBottom = UILabel(), bLeft = UILabel()
    private let pTop = UILabel(), pRight = UILabel(), pBottom = UILabel(), pLeft = UILabel()

    init(title: String, theme: WebViewInspectorTheme) {
        self.titleText = title
        self.theme = theme
        self.card = WebViewInspectorSectionCard(theme: theme)
        super.init(frame: .zero)
        setupViews()
        applyTheme(theme)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupViews() {
        card.translatesAutoresizingMaskIntoConstraints = false
        addSubview(card)
        NSLayoutConstraint.activate([
            card.topAnchor.constraint(equalTo: topAnchor),
            card.leadingAnchor.constraint(equalTo: leadingAnchor),
            card.trailingAnchor.constraint(equalTo: trailingAnchor),
            card.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])

        titleLabel.text = titleText
        titleLabel.font = .systemFont(ofSize: 10, weight: .bold)
        card.contentStack.addArrangedSubview(titleLabel)

        configureLayerBox(
            marginBox,
            tag: marginTag,
            tagText: "margin",
            top: mTop, right: mRight, bottom: mBottom, left: mLeft,
            inner: borderBox
        )
        configureLayerBox(
            borderBox,
            tag: borderTag,
            tagText: "border",
            top: bTop, right: bRight, bottom: bBottom, left: bLeft,
            inner: paddingBox
        )
        configureLayerBox(
            paddingBox,
            tag: paddingTag,
            tagText: "padding",
            top: pTop, right: pRight, bottom: pBottom, left: pLeft,
            inner: contentBox
        )

        contentBox.layer.cornerRadius = 4
        contentBox.layer.borderWidth = 1
        contentLabel.font = .monospacedSystemFont(ofSize: 10, weight: .bold)
        contentLabel.textAlignment = .center
        contentLabel.translatesAutoresizingMaskIntoConstraints = false
        contentBox.addSubview(contentLabel)

        NSLayoutConstraint.activate([
            contentLabel.topAnchor.constraint(equalTo: contentBox.topAnchor, constant: 6),
            contentLabel.bottomAnchor.constraint(equalTo: contentBox.bottomAnchor, constant: -6),
            contentLabel.leadingAnchor.constraint(equalTo: contentBox.leadingAnchor, constant: 8),
            contentLabel.trailingAnchor.constraint(equalTo: contentBox.trailingAnchor, constant: -8)
        ])

        card.contentStack.addArrangedSubview(marginBox)
    }

    private func configureLayerBox(
        _ container: UIView,
        tag: UILabel,
        tagText: String,
        top: UILabel,
        right: UILabel,
        bottom: UILabel,
        left: UILabel,
        inner: UIView
    ) {
        container.layer.cornerRadius = 5
        container.layer.borderWidth = 0.8

        tag.text = tagText
        tag.font = .monospacedSystemFont(ofSize: 8, weight: .semibold)
        tag.translatesAutoresizingMaskIntoConstraints = false

        for lbl in [top, right, bottom, left] {
            lbl.font = .monospacedSystemFont(ofSize: 8.5, weight: .medium)
            lbl.textAlignment = .center
            lbl.translatesAutoresizingMaskIntoConstraints = false
            container.addSubview(lbl)
        }

        inner.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(tag)
        container.addSubview(inner)

        NSLayoutConstraint.activate([
            tag.topAnchor.constraint(equalTo: container.topAnchor, constant: 2),
            tag.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 5),

            top.topAnchor.constraint(equalTo: container.topAnchor, constant: 2),
            top.centerXAnchor.constraint(equalTo: container.centerXAnchor),

            bottom.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -2),
            bottom.centerXAnchor.constraint(equalTo: container.centerXAnchor),

            left.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 4),
            left.centerYAnchor.constraint(equalTo: container.centerYAnchor),
            left.widthAnchor.constraint(equalToConstant: 24),

            right.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -4),
            right.centerYAnchor.constraint(equalTo: container.centerYAnchor),
            right.widthAnchor.constraint(equalToConstant: 24),

            inner.topAnchor.constraint(equalTo: top.bottomAnchor, constant: 3),
            inner.bottomAnchor.constraint(equalTo: bottom.topAnchor, constant: -3),
            inner.leadingAnchor.constraint(equalTo: left.trailingAnchor, constant: 4),
            inner.trailingAnchor.constraint(equalTo: right.leadingAnchor, constant: -4)
        ])
    }

    func update(box: WebViewInspectorBoxModel, title: String, theme: WebViewInspectorTheme) {
        self.boxModel = box
        self.titleText = title
        self.theme = theme
        titleLabel.text = title

        mTop.text = format(box.marginTop)
        mRight.text = format(box.marginRight)
        mBottom.text = format(box.marginBottom)
        mLeft.text = format(box.marginLeft)

        bTop.text = format(box.borderTop)
        bRight.text = format(box.borderRight)
        bBottom.text = format(box.borderBottom)
        bLeft.text = format(box.borderLeft)

        pTop.text = format(box.paddingTop)
        pRight.text = format(box.paddingRight)
        pBottom.text = format(box.paddingBottom)
        pLeft.text = format(box.paddingLeft)

        let innerW = max(0, box.width - box.borderLeft - box.borderRight - box.paddingLeft - box.paddingRight)
        let innerH = max(0, box.height - box.borderTop - box.borderBottom - box.paddingTop - box.paddingBottom)
        contentLabel.text = "\(Int(innerW.rounded())) × \(Int(innerH.rounded()))"

        applyTheme(theme)
    }

    func applyTheme(_ theme: WebViewInspectorTheme) {
        card.applyTheme(theme)
        titleLabel.textColor = theme.textSecondary

        marginBox.backgroundColor = UIColor(red: 246/255, green: 178/255, blue: 107/255, alpha: 0.22)
        marginBox.layer.borderColor = UIColor(red: 246/255, green: 178/255, blue: 107/255, alpha: 0.6).cgColor

        borderBox.backgroundColor = UIColor(red: 253/255, green: 221/255, blue: 155/255, alpha: 0.22)
        borderBox.layer.borderColor = UIColor(red: 253/255, green: 221/255, blue: 155/255, alpha: 0.55).cgColor

        paddingBox.backgroundColor = UIColor(red: 147/255, green: 196/255, blue: 125/255, alpha: 0.22)
        paddingBox.layer.borderColor = UIColor(red: 147/255, green: 196/255, blue: 125/255, alpha: 0.55).cgColor

        contentBox.backgroundColor = theme.accent.withAlphaComponent(0.22)
        contentBox.layer.borderColor = theme.accent.withAlphaComponent(0.7).cgColor
        contentLabel.textColor = theme.textPrimary

        for lbl in [marginTag, borderTag, paddingTag] {
            lbl.textColor = theme.textMuted
        }
        for lbl in [mTop, mRight, mBottom, mLeft, bTop, bRight, bBottom, bLeft, pTop, pRight, pBottom, pLeft] {
            lbl.textColor = theme.textPrimary
        }
    }

    private func format(_ value: Double) -> String {
        let rounded = value.rounded()
        if abs(value - rounded) < 0.05 {
            return rounded == 0 ? "-" : "\(Int(rounded))"
        }
        return String(format: "%.1f", value)
    }
}
#endif
