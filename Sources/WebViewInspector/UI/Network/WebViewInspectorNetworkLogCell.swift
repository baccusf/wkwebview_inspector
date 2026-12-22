//
//  WebViewInspectorNetworkLogCell.swift
//  WebViewInspector
//
//  Reusable UITableViewCell for network request rows with status/method/SLOW badges,
//  expandable headers/body JSON inspection, lazy >10KB parsing, and Copy cURL.
//

#if canImport(UIKit)
import UIKit

/// Reusable cell displaying a captured `fetch` / `XHR` request entry.
final class WebViewInspectorNetworkLogCell: UITableViewCell {

    static let reuseIdentifier = "WebViewInspectorNetworkLogCell"

    var onCopyCurl: (() -> Void)?
    var onParseLargeBody: ((String) -> Void)?
    var onJsonCopied: ((String) -> Void)?
    var onLayoutChanged: (() -> Void)?

    private let rootStack = UIStackView()
    private let summaryRow = UIStackView()
    private let methodBadge = UILabel()
    private let statusBadge = UILabel()
    private let urlLabel = UILabel()
    private let durationLabel = UILabel()
    private let slowBadge = UILabel()
    private let chevronView = UIImageView()

    private let detailStack = UIStackView()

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
        rootStack.spacing = 6
        rootStack.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(rootStack)

        NSLayoutConstraint.activate([
            rootStack.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 6),
            rootStack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 8),
            rootStack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -8),
            rootStack.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -6)
        ])

        summaryRow.axis = .horizontal
        summaryRow.spacing = 5
        summaryRow.alignment = .center

        configureBadge(methodBadge)
        configureBadge(statusBadge)
        configureBadge(slowBadge)

        urlLabel.font = .monospacedSystemFont(ofSize: 10.5, weight: .regular)
        urlLabel.numberOfLines = 1
        urlLabel.lineBreakMode = .byTruncatingMiddle
        urlLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        durationLabel.font = .monospacedSystemFont(ofSize: 9, weight: .regular)
        durationLabel.setContentHuggingPriority(.required, for: .horizontal)
        durationLabel.setContentCompressionResistancePriority(.required, for: .horizontal)

        chevronView.contentMode = .scaleAspectFit
        chevronView.setContentHuggingPriority(.required, for: .horizontal)

        summaryRow.addArrangedSubview(methodBadge)
        summaryRow.addArrangedSubview(statusBadge)
        summaryRow.addArrangedSubview(urlLabel)
        summaryRow.addArrangedSubview(slowBadge)
        summaryRow.addArrangedSubview(durationLabel)
        summaryRow.addArrangedSubview(chevronView)
        rootStack.addArrangedSubview(summaryRow)

        detailStack.axis = .vertical
        detailStack.spacing = 6
        detailStack.isHidden = true
        rootStack.addArrangedSubview(detailStack)
    }

    private func configureBadge(_ label: UILabel) {
        label.font = .monospacedSystemFont(ofSize: 8.5, weight: .bold)
        label.layer.cornerRadius = 3
        label.clipsToBounds = true
        label.setContentHuggingPriority(.required, for: .horizontal)
        label.setContentCompressionResistancePriority(.required, for: .horizontal)
    }

    func configure(
        log: WebViewInspectorNetworkLog,
        isExpanded: Bool,
        slowThreshold: TimeInterval,
        manuallyParsedKeys: Set<String>,
        theme: WebViewInspectorTheme,
        localizations: WebViewInspectorLocalizations
    ) {
        let mColor = methodColor(log.method, theme: theme)
        methodBadge.text = " \(log.method) "
        methodBadge.textColor = mColor
        methodBadge.backgroundColor = mColor.withAlphaComponent(0.16)

        let sColor = statusColor(log, theme: theme)
        let statusText = log.statusCode.map { "\($0)" } ?? "ERR"
        statusBadge.text = " \(statusText) "
        statusBadge.textColor = sColor
        statusBadge.backgroundColor = sColor.withAlphaComponent(0.16)

        urlLabel.text = log.displayUrl
        urlLabel.textColor = log.isError ? theme.errorColor : theme.textPrimary

        let isSlow = log.isSlow(threshold: slowThreshold)
        slowBadge.isHidden = !isSlow
        slowBadge.text = " \(localizations.slowBadge) "
        slowBadge.textColor = theme.warnColor
        slowBadge.backgroundColor = theme.warnColor.withAlphaComponent(0.18)

        durationLabel.text = "\(log.durationMs)ms"
        durationLabel.textColor = isSlow ? theme.warnColor : theme.textMuted

        let chevronName = isExpanded ? "chevron.up" : "chevron.down"
        chevronView.image = UIImage(
            systemName: chevronName,
            withConfiguration: UIImage.SymbolConfiguration(pointSize: 9, weight: .semibold)
        )
        chevronView.tintColor = theme.textMuted

        detailStack.isHidden = !isExpanded
        for view in detailStack.arrangedSubviews {
            detailStack.removeArrangedSubview(view)
            view.removeFromSuperview()
        }

        if isExpanded {
            buildDetails(
                log: log,
                manuallyParsedKeys: manuallyParsedKeys,
                theme: theme,
                localizations: localizations
            )
        }
    }

    private func buildDetails(
        log: WebViewInspectorNetworkLog,
        manuallyParsedKeys: Set<String>,
        theme: WebViewInspectorTheme,
        localizations: WebViewInspectorLocalizations
    ) {
        // Full URL + Copy cURL button row
        let urlFull = UILabel()
        urlFull.text = "[\(log.type.uppercased())] \(log.url)"
        urlFull.font = .monospacedSystemFont(ofSize: 9.5, weight: .regular)
        urlFull.textColor = theme.textSecondary
        urlFull.numberOfLines = 0
        urlFull.lineBreakMode = .byCharWrapping
        detailStack.addArrangedSubview(urlFull)

        if let err = log.error, !err.isEmpty {
            let errLbl = UILabel()
            errLbl.text = "Error: \(err)"
            errLbl.font = .monospacedSystemFont(ofSize: 10, weight: .semibold)
            errLbl.textColor = theme.errorColor
            errLbl.numberOfLines = 0
            detailStack.addArrangedSubview(errLbl)
        }

        let curlButton = UIButton(type: .system)
        curlButton.setTitle("  \(localizations.copyCurlTooltip)", for: .normal)
        curlButton.setImage(
            UIImage(systemName: "terminal", withConfiguration: UIImage.SymbolConfiguration(pointSize: 10, weight: .semibold)),
            for: .normal
        )
        curlButton.applyInspectorPadding(
            top: 4, leading: 8, bottom: 4, trailing: 8,
            font: .systemFont(ofSize: 10, weight: .semibold)
        )
        curlButton.applyInspectorForegroundColor(theme.accent)
        curlButton.backgroundColor = theme.accentSoft
        curlButton.layer.cornerRadius = 5
        curlButton.layer.borderWidth = 0.8
        curlButton.layer.borderColor = theme.accent.withAlphaComponent(0.5).cgColor
        curlButton.addAction(UIAction { [weak self] _ in
            self?.onCopyCurl?()
        }, for: .touchUpInside)

        let actionRow = UIStackView(arrangedSubviews: [curlButton, UIView()])
        actionRow.axis = .horizontal
        detailStack.addArrangedSubview(actionRow)

        if !log.requestHeaders.isEmpty {
            appendHeadersSection(title: localizations.requestHeadersLabel, headers: log.requestHeaders, theme: theme)
        }

        if let reqBody = log.requestBody, !reqBody.isEmpty {
            appendBodySection(
                title: localizations.requestBodyLabel,
                body: reqBody,
                cacheKey: "net:\(log.id):req",
                manuallyParsedKeys: manuallyParsedKeys,
                theme: theme,
                localizations: localizations
            )
        }

        if !log.responseHeaders.isEmpty {
            appendHeadersSection(title: localizations.responseHeadersLabel, headers: log.responseHeaders, theme: theme)
        }

        if let resBody = log.responseBody, !resBody.isEmpty {
            appendBodySection(
                title: localizations.responseBodyLabel,
                body: resBody,
                cacheKey: "net:\(log.id):res",
                manuallyParsedKeys: manuallyParsedKeys,
                theme: theme,
                localizations: localizations
            )
        }
    }

    private func appendHeadersSection(title: String, headers: [String: String], theme: WebViewInspectorTheme) {
        let titleLbl = UILabel()
        titleLbl.text = title
        titleLbl.font = .systemFont(ofSize: 9.5, weight: .bold)
        titleLbl.textColor = theme.textMuted
        detailStack.addArrangedSubview(titleLbl)

        let text = headers.keys.sorted().map { "\($0): \(headers[$0] ?? "")" }.joined(separator: "\n")
        let bodyLbl = UILabel()
        bodyLbl.text = text
        bodyLbl.font = .monospacedSystemFont(ofSize: 9.5, weight: .regular)
        bodyLbl.textColor = theme.textSecondary
        bodyLbl.numberOfLines = 0
        detailStack.addArrangedSubview(bodyLbl)
    }

    private func appendBodySection(
        title: String,
        body: String,
        cacheKey: String,
        manuallyParsedKeys: Set<String>,
        theme: WebViewInspectorTheme,
        localizations: WebViewInspectorLocalizations
    ) {
        let titleLbl = UILabel()
        titleLbl.text = title
        titleLbl.font = .systemFont(ofSize: 9.5, weight: .bold)
        titleLbl.textColor = theme.textMuted
        detailStack.addArrangedSubview(titleLbl)

        let isManuallyParsed = manuallyParsedKeys.contains(cacheKey)
        let isLarge = WebViewInspectorJsonParser.isLargeJsonPayload(body)
        let limit: Int? = isManuallyParsed ? nil : WebViewInspectorJsonParser.defaultAutoParseMaxLength

        if let parsed = WebViewInspectorJsonParser.shared.tryParseJsonPayload(
            forKey: cacheKey,
            message: body,
            maxLength: limit
        ) {
            let tree = WebViewInspectorJsonTreeView()
            tree.configure(
                data: parsed,
                rawText: body,
                theme: theme,
                localizations: localizations,
                initialExpandedDepth: 1
            )
            tree.onCopied = { [weak self] text in
                self?.onJsonCopied?(text)
            }
            tree.onHeightChanged = { [weak self] in
                self?.onLayoutChanged?()
            }
            detailStack.addArrangedSubview(tree)
        } else {
            let lbl = UILabel()
            lbl.text = isLarge ? String(body.prefix(300)) + "…" : body
            lbl.font = .monospacedSystemFont(ofSize: 10, weight: .regular)
            lbl.textColor = theme.textPrimary
            lbl.numberOfLines = 0
            detailStack.addArrangedSubview(lbl)

            if isLarge && !isManuallyParsed {
                let parseBtn = UIButton(type: .system)
                let kb = String(format: "%.1f KB", Double(body.utf8.count) / 1024.0)
                parseBtn.setTitle("\(localizations.parseLargeJsonLabel) (\(kb))", for: .normal)
                parseBtn.applyInspectorPadding(
                    top: 3, leading: 8, bottom: 3, trailing: 8,
                    font: .systemFont(ofSize: 10, weight: .semibold)
                )
                parseBtn.applyInspectorForegroundColor(theme.accent)
                parseBtn.backgroundColor = theme.accentSoft
                parseBtn.layer.cornerRadius = 4
                parseBtn.layer.borderWidth = 0.8
                parseBtn.layer.borderColor = theme.accent.cgColor
                parseBtn.addAction(UIAction { [weak self] _ in
                    self?.onParseLargeBody?(cacheKey)
                }, for: .touchUpInside)
                detailStack.addArrangedSubview(parseBtn)
            }
        }
    }

    private func methodColor(_ method: String, theme: WebViewInspectorTheme) -> UIColor {
        switch method.uppercased() {
        case "GET": return theme.debugColor
        case "POST": return theme.logColor
        case "PUT", "PATCH": return theme.warnColor
        case "DELETE": return theme.errorColor
        default: return theme.textSecondary
        }
    }

    private func statusColor(_ log: WebViewInspectorNetworkLog, theme: WebViewInspectorTheme) -> UIColor {
        if log.isError { return theme.errorColor }
        guard let code = log.statusCode else { return theme.textMuted }
        if (200..<300).contains(code) { return theme.logColor }
        if (300..<400).contains(code) { return theme.debugColor }
        return theme.warnColor
    }
}
#endif
