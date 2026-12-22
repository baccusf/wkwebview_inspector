//
//  WebViewInspectorConsoleLogCell.swift
//  WebViewInspector
//
//  Reusable UITableViewCell for console log rows with level badge, bookmarking,
//  one-tap copy, cached JSON tree rendering, and lazy large-payload parsing.
//

#if canImport(UIKit)
import UIKit

/// Reusable console log row cell.
final class WebViewInspectorConsoleLogCell: UITableViewCell {

    static let reuseIdentifier = "WebViewInspectorConsoleLogCell"

    // MARK: - Callbacks

    var onCopyTapped: (() -> Void)?
    var onBookmarkTapped: (() -> Void)?
    var onParseLargeJsonTapped: (() -> Void)?
    var onJsonCopied: ((String) -> Void)?
    var onLayoutChanged: (() -> Void)?

    // MARK: - Subviews

    private let rootStack = UIStackView()
    private let metaRow = UIStackView()
    private let levelBadgeLabel = UILabel()
    private let webViewBadgeLabel = UILabel()
    private let timeLabel = UILabel()
    private let bookmarkButton = UIButton(type: .system)
    private let copyButton = UIButton(type: .system)
    private let messageLabel = UILabel()
    private let parseJsonButton = UIButton(type: .system)
    private let jsonTreeView = WebViewInspectorJsonTreeView()

    // MARK: - Init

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
        rootStack.alignment = .fill
        rootStack.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(rootStack)

        NSLayoutConstraint.activate([
            rootStack.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 6),
            rootStack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 8),
            rootStack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -8),
            rootStack.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -6)
        ])

        metaRow.axis = .horizontal
        metaRow.spacing = 5
        metaRow.alignment = .center

        levelBadgeLabel.font = .monospacedSystemFont(ofSize: 8.5, weight: .bold)
        levelBadgeLabel.textAlignment = .center
        levelBadgeLabel.layer.cornerRadius = 3
        levelBadgeLabel.clipsToBounds = true
        levelBadgeLabel.setContentHuggingPriority(.required, for: .horizontal)

        webViewBadgeLabel.font = .monospacedSystemFont(ofSize: 8.5, weight: .medium)
        webViewBadgeLabel.layer.cornerRadius = 3
        webViewBadgeLabel.clipsToBounds = true
        webViewBadgeLabel.setContentHuggingPriority(.required, for: .horizontal)

        timeLabel.font = .monospacedSystemFont(ofSize: 9, weight: .regular)
        timeLabel.setContentHuggingPriority(.required, for: .horizontal)

        let spacer = UIView()
        spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)

        let iconConfig = UIImage.SymbolConfiguration(pointSize: 10.5, weight: .medium)
        bookmarkButton.setPreferredSymbolConfiguration(iconConfig, forImageIn: .normal)
        bookmarkButton.addTarget(self, action: #selector(bookmarkAction), for: .touchUpInside)
        bookmarkButton.setContentHuggingPriority(.required, for: .horizontal)

        copyButton.setImage(UIImage(systemName: "doc.on.doc", withConfiguration: iconConfig), for: .normal)
        copyButton.addTarget(self, action: #selector(copyAction), for: .touchUpInside)
        copyButton.setContentHuggingPriority(.required, for: .horizontal)

        metaRow.addArrangedSubview(levelBadgeLabel)
        metaRow.addArrangedSubview(webViewBadgeLabel)
        metaRow.addArrangedSubview(timeLabel)
        metaRow.addArrangedSubview(spacer)
        metaRow.addArrangedSubview(bookmarkButton)
        metaRow.addArrangedSubview(copyButton)

        rootStack.addArrangedSubview(metaRow)

        messageLabel.font = .monospacedSystemFont(ofSize: 11, weight: .regular)
        messageLabel.numberOfLines = 0
        messageLabel.lineBreakMode = .byWordWrapping
        rootStack.addArrangedSubview(messageLabel)

        parseJsonButton.layer.cornerRadius = 4
        parseJsonButton.layer.borderWidth = 0.8
        parseJsonButton.applyInspectorPadding(
            top: 3, leading: 8, bottom: 3, trailing: 8,
            font: .systemFont(ofSize: 10, weight: .semibold)
        )
        parseJsonButton.contentHorizontalAlignment = .left
        parseJsonButton.addTarget(self, action: #selector(parseLargeJsonAction), for: .touchUpInside)
        parseJsonButton.isHidden = true
        rootStack.addArrangedSubview(parseJsonButton)

        jsonTreeView.isHidden = true
        jsonTreeView.onCopied = { [weak self] text in
            self?.onJsonCopied?(text)
        }
        jsonTreeView.onHeightChanged = { [weak self] in
            self?.onLayoutChanged?()
        }
        rootStack.addArrangedSubview(jsonTreeView)
    }

    // MARK: - Configure

    func configure(
        log: WebViewInspectorConsoleMessage,
        isBookmarked: Bool,
        isLargeJsonManuallyParsed: Bool,
        theme: WebViewInspectorTheme,
        localizations: WebViewInspectorLocalizations
    ) {
        let levelColor = theme.color(for: log.level)
        levelBadgeLabel.text = " \(log.level.displayText) "
        levelBadgeLabel.textColor = levelColor
        levelBadgeLabel.backgroundColor = levelColor.withAlphaComponent(0.16)

        webViewBadgeLabel.text = " \(log.webViewId) "
        webViewBadgeLabel.textColor = theme.textSecondary
        webViewBadgeLabel.backgroundColor = theme.surfaceSubtle

        timeLabel.text = log.formattedTimestamp
        timeLabel.textColor = theme.textMuted

        let starName = isBookmarked ? "star.fill" : "star"
        bookmarkButton.setImage(UIImage(systemName: starName), for: .normal)
        bookmarkButton.tintColor = isBookmarked ? theme.bookmarkColor : theme.textMuted
        bookmarkButton.accessibilityLabel = localizations.bookmarkTooltip

        copyButton.tintColor = theme.textMuted
        copyButton.accessibilityLabel = localizations.copyTooltip

        // Check cached JSON parse (lazy threshold for >10 KB payloads)
        let isLargeJson = WebViewInspectorJsonParser.isLargeJsonPayload(log.message)
        let maxLen: Int? = isLargeJsonManuallyParsed ? nil : WebViewInspectorJsonParser.defaultAutoParseMaxLength
        let parsedJson = WebViewInspectorJsonParser.shared.tryParseJsonPayload(
            forKey: log.id.uuidString,
            message: log.message,
            maxLength: maxLen
        )

        if let parsed = parsedJson {
            messageLabel.isHidden = true
            parseJsonButton.isHidden = true
            jsonTreeView.isHidden = false
            jsonTreeView.configure(
                data: parsed,
                rawText: WebViewInspectorJsonParser.stripResultPrefix(log.message),
                theme: theme,
                localizations: localizations,
                initialExpandedDepth: 0
            )
        } else {
            jsonTreeView.isHidden = true
            messageLabel.isHidden = false

            if isLargeJson && !isLargeJsonManuallyParsed {
                let preview = String(log.message.prefix(240)) + "…"
                messageLabel.text = preview
                parseJsonButton.isHidden = false
                let kb = String(format: "%.1f KB", Double(log.message.utf8.count) / 1024.0)
                parseJsonButton.setTitle("\(localizations.parseLargeJsonLabel) (\(kb))", for: .normal)
                parseJsonButton.applyInspectorForegroundColor(theme.accent)
                parseJsonButton.backgroundColor = theme.accentSoft
                parseJsonButton.layer.borderColor = theme.accent.cgColor
            } else {
                messageLabel.text = log.message
                parseJsonButton.isHidden = true
            }

            if log.message.hasPrefix("> ") {
                messageLabel.textColor = theme.accent
            } else if log.message.hasPrefix(">> ") {
                messageLabel.textColor = log.level == .error ? theme.errorColor : theme.resultText
            } else if log.level == .error {
                messageLabel.textColor = theme.errorColor
            } else if log.level == .warning {
                messageLabel.textColor = theme.warnColor
            } else {
                messageLabel.textColor = theme.textPrimary
            }
        }
    }

    // MARK: - Actions

    @objc private func copyAction() {
        onCopyTapped?()
    }

    @objc private func bookmarkAction() {
        onBookmarkTapped?()
    }

    @objc private func parseLargeJsonAction() {
        onParseLargeJsonTapped?()
    }
}
#endif
