//
//  WebViewInspectorHistoryPopupView.swift
//  WebViewInspector
//
//  Script history popover with non-conflicting zero-height constraints
//  and reusable tagged subviews separating script text from metadata.
//

#if canImport(UIKit)
import UIKit

/// Floating script history list positioned below the console input bar.
final class WebViewInspectorHistoryPopupView: UIView, UITableViewDataSource, UITableViewDelegate {

    private var theme: WebViewInspectorTheme
    private var localizations: WebViewInspectorLocalizations
    private var entries: [(title: String, metadata: String, script: String)] = []

    var onSelectScript: ((String) -> Void)?
    var onClose: (() -> Void)?

    private let headerView = UIView()
    private let headerLabel = UILabel()
    private let closeButton = UIButton(type: .system)
    private let tableView = UITableView(frame: .zero, style: .plain)
    private let emptyLabel = UILabel()

    private var tableTopConstraint: NSLayoutConstraint!
    private var tableBottomConstraint: NSLayoutConstraint!

    init(theme: WebViewInspectorTheme, localizations: WebViewInspectorLocalizations) {
        self.theme = theme
        self.localizations = localizations
        super.init(frame: .zero)
        setupViews()
        applyTheme()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupViews() {
        layer.cornerRadius = 8
        layer.borderWidth = 1
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = 0.3
        layer.shadowRadius = 8
        layer.shadowOffset = CGSize(width: 0, height: 4)
        clipsToBounds = false

        let innerClip = UIView()
        innerClip.layer.cornerRadius = 8
        innerClip.clipsToBounds = true
        innerClip.translatesAutoresizingMaskIntoConstraints = false
        addSubview(innerClip)

        NSLayoutConstraint.activate([
            innerClip.topAnchor.constraint(equalTo: topAnchor),
            innerClip.leadingAnchor.constraint(equalTo: leadingAnchor),
            innerClip.trailingAnchor.constraint(equalTo: trailingAnchor),
            innerClip.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])

        headerView.translatesAutoresizingMaskIntoConstraints = false
        innerClip.addSubview(headerView)

        headerLabel.font = .systemFont(ofSize: 10.5, weight: .semibold)
        headerLabel.translatesAutoresizingMaskIntoConstraints = false
        headerView.addSubview(headerLabel)

        let closeIcon = UIImage(systemName: "xmark", withConfiguration: UIImage.SymbolConfiguration(pointSize: 10, weight: .bold))
        closeButton.setImage(closeIcon, for: .normal)
        closeButton.addTarget(self, action: #selector(closeTapped), for: .touchUpInside)
        closeButton.translatesAutoresizingMaskIntoConstraints = false
        headerView.addSubview(closeButton)

        tableView.dataSource = self
        tableView.delegate = self
        tableView.backgroundColor = .clear
        tableView.rowHeight = 28
        tableView.estimatedRowHeight = 28
        tableView.showsVerticalScrollIndicator = true
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "HistoryCell")
        tableView.translatesAutoresizingMaskIntoConstraints = false
        innerClip.addSubview(tableView)

        emptyLabel.font = .systemFont(ofSize: 10.5)
        emptyLabel.textAlignment = .center
        emptyLabel.isHidden = true
        emptyLabel.translatesAutoresizingMaskIntoConstraints = false
        innerClip.addSubview(emptyLabel)

        let headerHeight = headerView.heightAnchor.constraint(equalToConstant: 26)
        headerHeight.priority = UILayoutPriority(900)

        tableTopConstraint = tableView.topAnchor.constraint(equalTo: headerView.bottomAnchor)
        tableTopConstraint.priority = UILayoutPriority(900)
        tableBottomConstraint = tableView.bottomAnchor.constraint(equalTo: innerClip.bottomAnchor)
        tableBottomConstraint.priority = UILayoutPriority(900)

        NSLayoutConstraint.activate([
            headerView.topAnchor.constraint(equalTo: innerClip.topAnchor),
            headerView.leadingAnchor.constraint(equalTo: innerClip.leadingAnchor),
            headerView.trailingAnchor.constraint(equalTo: innerClip.trailingAnchor),
            headerHeight,

            headerLabel.leadingAnchor.constraint(equalTo: headerView.leadingAnchor, constant: 8),
            headerLabel.centerYAnchor.constraint(equalTo: headerView.centerYAnchor),

            closeButton.trailingAnchor.constraint(equalTo: headerView.trailingAnchor, constant: -6),
            closeButton.centerYAnchor.constraint(equalTo: headerView.centerYAnchor),
            closeButton.widthAnchor.constraint(equalToConstant: 22),
            closeButton.heightAnchor.constraint(equalToConstant: 22),

            tableView.leadingAnchor.constraint(equalTo: innerClip.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: innerClip.trailingAnchor),
            tableTopConstraint,
            tableBottomConstraint,

            emptyLabel.centerXAnchor.constraint(equalTo: innerClip.centerXAnchor),
            emptyLabel.centerYAnchor.constraint(equalTo: innerClip.centerYAnchor, constant: 10)
        ])
    }

    func update(
        entries: [(title: String, metadata: String, script: String)],
        theme: WebViewInspectorTheme,
        localizations: WebViewInspectorLocalizations
    ) {
        self.entries = entries
        self.theme = theme
        self.localizations = localizations
        applyTheme()
        emptyLabel.isHidden = !entries.isEmpty
        tableView.isHidden = entries.isEmpty
        tableView.reloadData()
    }

    func preferredHeight(maxAvailable: CGFloat) -> CGFloat {
        let rows = max(1, min(entries.count, 6))
        let desired = 26.0 + CGFloat(rows) * 28.0 + 4.0
        return min(desired, max(54.0, maxAvailable))
    }

    private func applyTheme() {
        backgroundColor = theme.surfaceElevated
        layer.borderColor = theme.border.cgColor
        headerView.backgroundColor = theme.surfaceSubtle
        headerLabel.text = localizations.history
        headerLabel.textColor = theme.textPrimary
        closeButton.tintColor = theme.textSecondary
        tableView.separatorColor = theme.border.withAlphaComponent(0.5)
        emptyLabel.text = localizations.noHistory
        emptyLabel.textColor = theme.textMuted
    }

    @objc private func closeTapped() {
        onClose?()
    }

    // MARK: - UITableViewDataSource & Delegate

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return entries.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "HistoryCell", for: indexPath)
        let entry = entries[indexPath.row]
        cell.backgroundColor = .clear

        let titleLabel: UILabel
        let metaLabel: UILabel

        if let existingTitle = cell.contentView.viewWithTag(100) as? UILabel,
           let existingMeta = cell.contentView.viewWithTag(101) as? UILabel {
            titleLabel = existingTitle
            metaLabel = existingMeta
        } else {
            titleLabel = UILabel()
            titleLabel.tag = 100
            titleLabel.font = .monospacedSystemFont(ofSize: 10, weight: .regular)
            titleLabel.numberOfLines = 1
            titleLabel.lineBreakMode = .byTruncatingTail
            titleLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

            metaLabel = UILabel()
            metaLabel.tag = 101
            metaLabel.font = .systemFont(ofSize: 9.5, weight: .regular)
            metaLabel.numberOfLines = 1
            metaLabel.textAlignment = .right
            metaLabel.setContentCompressionResistancePriority(.required, for: .horizontal)
            metaLabel.setContentHuggingPriority(.required, for: .horizontal)

            let stack = UIStackView(arrangedSubviews: [titleLabel, metaLabel])
            stack.tag = 102
            stack.axis = .horizontal
            stack.alignment = .center
            stack.spacing = 8
            stack.isLayoutMarginsRelativeArrangement = true
            stack.layoutMargins = UIEdgeInsets(top: 0, left: 8, bottom: 0, right: 8)
            stack.translatesAutoresizingMaskIntoConstraints = false
            cell.contentView.addSubview(stack)

            NSLayoutConstraint.activate([
                stack.topAnchor.constraint(equalTo: cell.contentView.topAnchor),
                stack.bottomAnchor.constraint(equalTo: cell.contentView.bottomAnchor),
                stack.leadingAnchor.constraint(equalTo: cell.contentView.leadingAnchor),
                stack.trailingAnchor.constraint(equalTo: cell.contentView.trailingAnchor)
            ])
        }

        titleLabel.text = entry.title
        titleLabel.textColor = theme.textPrimary
        metaLabel.text = entry.metadata
        metaLabel.textColor = theme.textMuted

        let selected = UIView()
        selected.backgroundColor = theme.accentSoft
        cell.selectedBackgroundView = selected
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let entry = entries[indexPath.row]
        tableView.deselectRow(at: indexPath, animated: true)
        onSelectScript?(entry.script)
    }
}
#endif
