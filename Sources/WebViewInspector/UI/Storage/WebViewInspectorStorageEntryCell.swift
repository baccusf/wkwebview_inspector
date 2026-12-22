//
//  WebViewInspectorStorageEntryCell.swift
//  WebViewInspector
//
//  Reusable UITableViewCell for Storage & Cookies entries with HttpOnly badge,
//  inline JSON tree preview, copy, edit, and delete actions.
//

#if canImport(UIKit)
import UIKit

/// Reusable cell for displaying a storage/cookie entry.
final class WebViewInspectorStorageEntryCell: UITableViewCell {

    static let reuseIdentifier = "WebViewInspectorStorageEntryCell"

    var onCopy: (() -> Void)?
    var onEdit: (() -> Void)?
    var onDelete: (() -> Void)?
    var onJsonCopied: ((String) -> Void)?
    var onLayoutChanged: (() -> Void)?

    private let rootStack = UIStackView()
    private let headerRow = UIStackView()
    private let keyLabel = UILabel()
    private let httpOnlyBadge = UILabel()
    private let secureBadge = UILabel()
    private let copyButton = UIButton(type: .system)
    private let editButton = UIButton(type: .system)
    private let deleteButton = UIButton(type: .system)
    private let valueLabel = UILabel()
    private let jsonTreeView = WebViewInspectorJsonTreeView()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        setupViews()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupViews() {
        selectionStyle = .none
        backgroundColor = .clear
        contentView.backgroundColor = .clear

        rootStack.axis = .vertical
        rootStack.spacing = 4
        rootStack.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(rootStack)

        NSLayoutConstraint.activate([
            rootStack.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 6),
            rootStack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 8),
            rootStack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -8),
            rootStack.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -6)
        ])

        headerRow.axis = .horizontal
        headerRow.spacing = 4
        headerRow.alignment = .center

        keyLabel.font = .monospacedSystemFont(ofSize: 10.5, weight: .semibold)
        keyLabel.numberOfLines = 1
        keyLabel.lineBreakMode = .byTruncatingTail
        keyLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        configureBadge(httpOnlyBadge, text: " HttpOnly ")
        configureBadge(secureBadge, text: " Secure ")

        let spacer = UIView()
        spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)

        let iconConfig = UIImage.SymbolConfiguration(pointSize: 10.5, weight: .medium)
        copyButton.setImage(UIImage(systemName: "doc.on.doc", withConfiguration: iconConfig), for: .normal)
        copyButton.addTarget(self, action: #selector(copyTapped), for: .touchUpInside)

        editButton.setImage(UIImage(systemName: "pencil", withConfiguration: iconConfig), for: .normal)
        editButton.addTarget(self, action: #selector(editTapped), for: .touchUpInside)

        deleteButton.setImage(UIImage(systemName: "trash", withConfiguration: iconConfig), for: .normal)
        deleteButton.addTarget(self, action: #selector(deleteTapped), for: .touchUpInside)

        for btn in [copyButton, editButton, deleteButton] {
            btn.setContentHuggingPriority(.required, for: .horizontal)
            btn.setContentCompressionResistancePriority(.required, for: .horizontal)
        }

        headerRow.addArrangedSubview(keyLabel)
        headerRow.addArrangedSubview(httpOnlyBadge)
        headerRow.addArrangedSubview(secureBadge)
        headerRow.addArrangedSubview(spacer)
        headerRow.addArrangedSubview(copyButton)
        headerRow.addArrangedSubview(editButton)
        headerRow.addArrangedSubview(deleteButton)
        rootStack.addArrangedSubview(headerRow)

        valueLabel.font = .monospacedSystemFont(ofSize: 10.5, weight: .regular)
        valueLabel.numberOfLines = 3
        valueLabel.lineBreakMode = .byTruncatingTail
        rootStack.addArrangedSubview(valueLabel)

        jsonTreeView.isHidden = true
        jsonTreeView.onCopied = { [weak self] text in
            self?.onJsonCopied?(text)
        }
        jsonTreeView.onHeightChanged = { [weak self] in
            self?.onLayoutChanged?()
        }
        rootStack.addArrangedSubview(jsonTreeView)
    }

    private func configureBadge(_ label: UILabel, text: String) {
        label.text = text
        label.font = .monospacedSystemFont(ofSize: 8, weight: .bold)
        label.layer.cornerRadius = 3
        label.clipsToBounds = true
        label.isHidden = true
        label.setContentHuggingPriority(.required, for: .horizontal)
        label.setContentCompressionResistancePriority(.required, for: .horizontal)
    }

    func configure(
        entry: WebViewInspectorStorageEntry,
        theme: WebViewInspectorTheme,
        localizations: WebViewInspectorLocalizations
    ) {
        keyLabel.text = entry.key
        keyLabel.textColor = theme.jsonKey

        httpOnlyBadge.isHidden = !entry.isHttpOnly
        httpOnlyBadge.textColor = theme.warnColor
        httpOnlyBadge.backgroundColor = theme.warnColor.withAlphaComponent(0.16)

        secureBadge.isHidden = !entry.isSecure
        secureBadge.textColor = theme.logColor
        secureBadge.backgroundColor = theme.logColor.withAlphaComponent(0.16)

        copyButton.tintColor = theme.textSecondary
        copyButton.accessibilityLabel = localizations.copyTooltip
        editButton.tintColor = theme.textSecondary
        editButton.accessibilityLabel = localizations.editTooltip
        editButton.isHidden = entry.isHttpOnly
        deleteButton.tintColor = theme.errorColor
        deleteButton.accessibilityLabel = localizations.deleteTooltip

        let cacheKey = "storage:\(entry.key):\(entry.value.hashValue)"
        if let parsed = WebViewInspectorJsonParser.shared.tryParseJsonPayload(
            forKey: cacheKey,
            message: entry.value,
            maxLength: WebViewInspectorJsonParser.defaultAutoParseMaxLength
        ) {
            valueLabel.isHidden = true
            jsonTreeView.isHidden = false
            jsonTreeView.configure(
                data: parsed,
                rawText: entry.value,
                theme: theme,
                localizations: localizations,
                initialExpandedDepth: 0
            )
        } else {
            jsonTreeView.isHidden = true
            valueLabel.isHidden = false
            valueLabel.text = entry.value.isEmpty ? "(empty)" : entry.value
            valueLabel.textColor = entry.value.isEmpty ? theme.textMuted : theme.textPrimary
        }
    }

    @objc private func copyTapped() { onCopy?() }
    @objc private func editTapped() { onEdit?() }
    @objc private func deleteTapped() { onDelete?() }
}
#endif
