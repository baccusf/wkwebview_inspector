//
//  WebViewInspectorStorageTabView.swift
//  WebViewInspector
//
//  DevTools Storage & Cookies tab supporting localStorage, sessionStorage,
//  and Cookies (WKHTTPCookieStore + document.cookie) with CRUD & JSON preview.
//

#if canImport(UIKit)
import UIKit
import WebKit

/// DevTools Storage & Cookies inspector tab.
final class WebViewInspectorStorageTabView: UIView, UITableViewDataSource, UITableViewDelegate {

    private var theme: WebViewInspectorTheme
    private var localizations: WebViewInspectorLocalizations
    private weak var activeWebView: WKWebView?
    private var activeWebViewId: String?

    private var selectedType: WebViewInspectorStorageType = .localStorage
    private var allEntries: [WebViewInspectorStorageEntry] = []
    private var filteredEntries: [WebViewInspectorStorageEntry] = []
    private var searchQuery: String = ""
    private var errorMessage: String?
    private var editingOriginalKey: String?
    private var copiedWorkItem: DispatchWorkItem?

    // Subviews
    private let containerView = UIView()
    private let topBar = UIStackView()
    private let segmentStack = UIStackView()
    private let copiedBadge = UILabel()
    private let addButton = UIButton(type: .system)
    private let refreshButton = UIButton(type: .system)
    private let clearButton = UIButton(type: .system)

    private let searchField = UITextField()
    private let composerContainer = UIView()
    private let keyField = UITextField()
    private let valueField = UITextField()
    private let saveButton = UIButton(type: .system)
    private let cancelButton = UIButton(type: .system)

    private let separator = UIView()
    private let tableView = UITableView(frame: .zero, style: .plain)
    private let emptyLabel = UILabel()
    private let spinner = UIActivityIndicatorView(style: .medium)

    init(theme: WebViewInspectorTheme, localizations: WebViewInspectorLocalizations) {
        self.theme = theme
        self.localizations = localizations
        super.init(frame: .zero)
        setupViews()
        applyTheme()
        rebuildTypeSegments()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupViews() {
        containerView.layer.cornerRadius = 8
        containerView.layer.borderWidth = 1
        containerView.clipsToBounds = true
        containerView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(containerView)

        NSLayoutConstraint.activate([
            containerView.topAnchor.constraint(equalTo: topAnchor, constant: 4),
            containerView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 8),
            containerView.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -8),
            containerView.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -8)
        ])

        let mainStack = UIStackView()
        mainStack.axis = .vertical
        mainStack.spacing = 0
        mainStack.translatesAutoresizingMaskIntoConstraints = false
        containerView.addSubview(mainStack)

        NSLayoutConstraint.activate([
            mainStack.topAnchor.constraint(equalTo: containerView.topAnchor),
            mainStack.leadingAnchor.constraint(equalTo: containerView.leadingAnchor),
            mainStack.trailingAnchor.constraint(equalTo: containerView.trailingAnchor),
            mainStack.bottomAnchor.constraint(equalTo: containerView.bottomAnchor)
        ])

        setupTopBar()
        setupSearchField()
        setupComposer()
        setupTableView()

        let searchWrap = wrap(searchField, insets: UIEdgeInsets(top: 4, left: 8, bottom: 4, right: 8))
        mainStack.addArrangedSubview(wrap(topBar, insets: UIEdgeInsets(top: 5, left: 8, bottom: 5, right: 8)))
        mainStack.addArrangedSubview(searchWrap)
        mainStack.addArrangedSubview(composerContainer)
        mainStack.addArrangedSubview(separator)
        mainStack.addArrangedSubview(tableView)
    }

    private func wrap(_ child: UIView, insets: UIEdgeInsets) -> UIView {
        let holder = UIView()
        child.translatesAutoresizingMaskIntoConstraints = false
        holder.addSubview(child)
        NSLayoutConstraint.activate([
            child.topAnchor.constraint(equalTo: holder.topAnchor, constant: insets.top),
            child.leadingAnchor.constraint(equalTo: holder.leadingAnchor, constant: insets.left),
            child.trailingAnchor.constraint(equalTo: holder.trailingAnchor, constant: -insets.right),
            child.bottomAnchor.constraint(equalTo: holder.bottomAnchor, constant: -insets.bottom)
        ])
        return holder
    }

    private func setupTopBar() {
        topBar.axis = .horizontal
        topBar.spacing = 4
        topBar.alignment = .center

        segmentStack.axis = .horizontal
        segmentStack.spacing = 3

        copiedBadge.font = .systemFont(ofSize: 9.5, weight: .semibold)
        copiedBadge.layer.cornerRadius = 8
        copiedBadge.clipsToBounds = true
        copiedBadge.isHidden = true

        let iconConfig = UIImage.SymbolConfiguration(pointSize: 11, weight: .semibold)
        addButton.setImage(UIImage(systemName: "plus", withConfiguration: iconConfig), for: .normal)
        addButton.addTarget(self, action: #selector(openAddComposer), for: .touchUpInside)

        refreshButton.setImage(UIImage(systemName: "arrow.clockwise", withConfiguration: iconConfig), for: .normal)
        refreshButton.addTarget(self, action: #selector(refreshTapped), for: .touchUpInside)

        clearButton.setImage(UIImage(systemName: "trash", withConfiguration: iconConfig), for: .normal)
        clearButton.addTarget(self, action: #selector(clearAllTapped), for: .touchUpInside)

        let spacer = UIView()
        spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)

        topBar.addArrangedSubview(segmentStack)
        topBar.addArrangedSubview(spacer)
        topBar.addArrangedSubview(copiedBadge)
        topBar.addArrangedSubview(addButton)
        topBar.addArrangedSubview(refreshButton)
        topBar.addArrangedSubview(clearButton)
    }

    private func setupSearchField() {
        searchField.font = .systemFont(ofSize: 11)
        searchField.layer.cornerRadius = 5
        searchField.layer.borderWidth = 0.8
        searchField.clearButtonMode = .whileEditing
        searchField.autocapitalizationType = .none
        searchField.autocorrectionType = .no
        searchField.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 8, height: 1))
        searchField.leftViewMode = .always
        searchField.heightAnchor.constraint(equalToConstant: 26).isActive = true
        searchField.addTarget(self, action: #selector(searchChanged), for: .editingChanged)
    }

    private func setupComposer() {
        composerContainer.isHidden = true

        for field in [keyField, valueField] {
            field.font = .monospacedSystemFont(ofSize: 10.5, weight: .regular)
            field.layer.cornerRadius = 5
            field.layer.borderWidth = 0.8
            field.autocapitalizationType = .none
            field.autocorrectionType = .no
            field.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 6, height: 1))
            field.leftViewMode = .always
            field.heightAnchor.constraint(equalToConstant: 26).isActive = true
        }

        saveButton.layer.cornerRadius = 4
        saveButton.applyInspectorPadding(
            top: 4, leading: 10, bottom: 4, trailing: 10,
            font: .systemFont(ofSize: 10, weight: .semibold)
        )
        saveButton.addTarget(self, action: #selector(saveComposerTapped), for: .touchUpInside)

        cancelButton.layer.cornerRadius = 4
        cancelButton.applyInspectorPadding(
            top: 4, leading: 8, bottom: 4, trailing: 8,
            font: .systemFont(ofSize: 10, weight: .medium)
        )
        cancelButton.addTarget(self, action: #selector(cancelComposerTapped), for: .touchUpInside)

        let btnRow = UIStackView(arrangedSubviews: [UIView(), cancelButton, saveButton])
        btnRow.axis = .horizontal
        btnRow.spacing = 6

        let stack = UIStackView(arrangedSubviews: [keyField, valueField, btnRow])
        stack.axis = .vertical
        stack.spacing = 5
        stack.translatesAutoresizingMaskIntoConstraints = false
        composerContainer.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: composerContainer.topAnchor, constant: 6),
            stack.leadingAnchor.constraint(equalTo: composerContainer.leadingAnchor, constant: 8),
            stack.trailingAnchor.constraint(equalTo: composerContainer.trailingAnchor, constant: -8),
            stack.bottomAnchor.constraint(equalTo: composerContainer.bottomAnchor, constant: -6)
        ])
    }

    private func setupTableView() {
        separator.heightAnchor.constraint(equalToConstant: 1).isActive = true

        tableView.dataSource = self
        tableView.delegate = self
        tableView.backgroundColor = .clear
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 44
        tableView.keyboardDismissMode = .onDrag
        tableView.register(
            WebViewInspectorStorageEntryCell.self,
            forCellReuseIdentifier: WebViewInspectorStorageEntryCell.reuseIdentifier
        )

        emptyLabel.font = .systemFont(ofSize: 11)
        emptyLabel.textAlignment = .center
        emptyLabel.numberOfLines = 0
        tableView.backgroundView = emptyLabel

        spinner.hidesWhenStopped = true
        spinner.translatesAutoresizingMaskIntoConstraints = false
        tableView.addSubview(spinner)
        NSLayoutConstraint.activate([
            spinner.centerXAnchor.constraint(equalTo: tableView.centerXAnchor),
            spinner.centerYAnchor.constraint(equalTo: tableView.centerYAnchor)
        ])
    }

    // MARK: - Public Updates

    func setActiveWebView(_ instance: WebViewInspectorInstance?) {
        let newId = instance?.id
        let newWebView = instance?.wkWebView
        let changed = (newId != activeWebViewId) || (newWebView !== activeWebView)
        activeWebViewId = newId
        activeWebView = newWebView
        if changed {
            closeComposer()
            reloadEntries()
        }
    }

    func updateStyle(theme: WebViewInspectorTheme, localizations: WebViewInspectorLocalizations) {
        self.theme = theme
        self.localizations = localizations
        applyTheme()
        rebuildTypeSegments()
        tableView.reloadData()
    }

    func reloadEntries() {
        guard let webView = activeWebView else {
            allEntries = []
            filteredEntries = []
            errorMessage = nil
            updateEmptyState()
            tableView.reloadData()
            return
        }

        spinner.startAnimating()
        let type = selectedType
        Task { [weak self] in
            let result = await WebViewInspectorStorageService.fetchEntries(from: webView, type: type)
            await MainActor.run {
                guard let self = self, self.selectedType == type else { return }
                self.spinner.stopAnimating()
                if result.hasError {
                    self.errorMessage = result.error
                    self.allEntries = []
                } else {
                    self.errorMessage = nil
                    self.allEntries = result.entries
                }
                self.applyFilter()
            }
        }
    }

    private func applyFilter() {
        let q = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if q.isEmpty {
            filteredEntries = allEntries
        } else {
            filteredEntries = allEntries.filter {
                $0.key.lowercased().contains(q) || $0.value.lowercased().contains(q)
            }
        }
        updateEmptyState()
        tableView.reloadData()
    }

    private func updateEmptyState() {
        if let err = errorMessage {
            emptyLabel.text = "\(localizations.storageLoadFailed)\n\(err)"
            emptyLabel.textColor = theme.errorColor
            emptyLabel.isHidden = false
        } else if filteredEntries.isEmpty {
            emptyLabel.text = activeWebView == nil ? localizations.noWebViewAvailable : localizations.noStorageEntries
            emptyLabel.textColor = theme.textMuted
            emptyLabel.isHidden = false
        } else {
            emptyLabel.isHidden = true
        }
    }

    private func rebuildTypeSegments() {
        for view in segmentStack.arrangedSubviews {
            segmentStack.removeArrangedSubview(view)
            view.removeFromSuperview()
        }
        for type in WebViewInspectorStorageType.allCases {
            let isSelected = (type == selectedType)
            let btn = UIButton(type: .system)
            btn.setTitle(type.label, for: .normal)
            btn.applyInspectorPadding(
                top: 3, leading: 6, bottom: 3, trailing: 6,
                font: .systemFont(ofSize: 9.0, weight: isSelected ? .bold : .medium)
            )
            if var config = btn.configuration {
                config.titleLineBreakMode = .byClipping
                btn.configuration = config
            }
            btn.setContentCompressionResistancePriority(.required, for: .horizontal)
            btn.setContentHuggingPriority(.required, for: .horizontal)
            btn.layer.cornerRadius = 5
            btn.layer.borderWidth = 0.8
            btn.backgroundColor = isSelected ? theme.accentSoft : theme.surfaceSubtle
            btn.applyInspectorForegroundColor(isSelected ? theme.accent : theme.textSecondary)
            btn.layer.borderColor = (isSelected ? theme.accent : theme.border).cgColor
            btn.addAction(UIAction { [weak self] _ in
                guard let self = self, self.selectedType != type else { return }
                self.selectedType = type
                self.closeComposer()
                self.rebuildTypeSegments()
                self.reloadEntries()
            }, for: .touchUpInside)
            segmentStack.addArrangedSubview(btn)
        }
    }

    private func applyTheme() {
        containerView.backgroundColor = theme.consoleBackground
        containerView.layer.borderColor = theme.border.cgColor
        separator.backgroundColor = theme.border
        composerContainer.backgroundColor = theme.surfaceElevated

        copiedBadge.text = " \(localizations.copied) "
        copiedBadge.backgroundColor = theme.logColor.withAlphaComponent(0.18)
        copiedBadge.textColor = theme.logColor

        addButton.tintColor = theme.accent
        addButton.accessibilityLabel = localizations.addEntryTooltip
        refreshButton.tintColor = theme.textSecondary
        refreshButton.accessibilityLabel = localizations.refreshTooltip
        clearButton.tintColor = theme.errorColor
        clearButton.accessibilityLabel = localizations.clearAllTooltip

        for (field, placeholder) in [
            (searchField, localizations.storageSearchPlaceholder),
            (keyField, localizations.keyPlaceholder),
            (valueField, localizations.valuePlaceholder)
        ] {
            field.backgroundColor = theme.surfaceElevated
            field.textColor = theme.textPrimary
            field.layer.borderColor = theme.border.cgColor
            field.attributedPlaceholder = NSAttributedString(
                string: placeholder,
                attributes: [.foregroundColor: theme.textMuted]
            )
        }

        saveButton.setTitle(localizations.save, for: .normal)
        saveButton.backgroundColor = theme.accent
        saveButton.applyInspectorForegroundColor(.white)

        cancelButton.setTitle(localizations.cancel, for: .normal)
        cancelButton.backgroundColor = theme.surfaceSubtle
        cancelButton.applyInspectorForegroundColor(theme.textSecondary)

        tableView.separatorColor = theme.border.withAlphaComponent(0.5)
        spinner.color = theme.accent
        updateEmptyState()
    }

    private func showCopiedFeedback() {
        copiedWorkItem?.cancel()
        copiedBadge.isHidden = false
        let work = DispatchWorkItem { [weak self] in
            self?.copiedBadge.isHidden = true
        }
        copiedWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.4, execute: work)
    }

    private func openComposer(key: String?, value: String?) {
        editingOriginalKey = key
        keyField.text = key ?? ""
        valueField.text = value ?? ""
        composerContainer.isHidden = false
        if key == nil {
            keyField.becomeFirstResponder()
        } else {
            valueField.becomeFirstResponder()
        }
    }

    private func closeComposer() {
        editingOriginalKey = nil
        keyField.resignFirstResponder()
        valueField.resignFirstResponder()
        composerContainer.isHidden = true
    }

    // MARK: - Actions

    @objc private func openAddComposer() {
        openComposer(key: nil, value: nil)
    }

    @objc private func refreshTapped() {
        reloadEntries()
    }

    @objc private func clearAllTapped() {
        guard let webView = activeWebView else { return }
        let type = selectedType
        Task { [weak self] in
            _ = await WebViewInspectorStorageService.clearAll(in: webView, type: type)
            await MainActor.run {
                self?.reloadEntries()
            }
        }
    }

    @objc private func searchChanged() {
        searchQuery = searchField.text ?? ""
        applyFilter()
    }

    @objc private func cancelComposerTapped() {
        closeComposer()
    }

    @objc private func saveComposerTapped() {
        guard let webView = activeWebView else { return }
        let key = (keyField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else { return }
        let value = valueField.text ?? ""
        let originalKey = editingOriginalKey
        let type = selectedType
        closeComposer()

        Task { [weak self] in
            if let old = originalKey, old != key {
                _ = await WebViewInspectorStorageService.removeEntry(in: webView, type: type, key: old)
            }
            _ = await WebViewInspectorStorageService.setEntry(in: webView, type: type, key: key, value: value)
            await MainActor.run {
                self?.reloadEntries()
            }
        }
    }

    // MARK: - UITableViewDataSource

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return filteredEntries.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(
            withIdentifier: WebViewInspectorStorageEntryCell.reuseIdentifier,
            for: indexPath
        ) as? WebViewInspectorStorageEntryCell else {
            return UITableViewCell()
        }

        let entry = filteredEntries[indexPath.row]
        cell.configure(entry: entry, theme: theme, localizations: localizations)

        cell.onCopy = { [weak self] in
            UIPasteboard.general.string = "\(entry.key)=\(entry.value)"
            self?.showCopiedFeedback()
        }
        cell.onEdit = { [weak self] in
            self?.openComposer(key: entry.key, value: entry.value)
        }
        cell.onDelete = { [weak self] in
            guard let self = self, let webView = self.activeWebView else { return }
            let type = self.selectedType
            Task {
                _ = await WebViewInspectorStorageService.removeEntry(in: webView, type: type, key: entry.key)
                await MainActor.run {
                    self.reloadEntries()
                }
            }
        }
        cell.onJsonCopied = { [weak self] _ in
            self?.showCopiedFeedback()
        }
        cell.onLayoutChanged = { [weak self] in
            self?.tableView.performBatchUpdates(nil)
        }
        return cell
    }
}
#endif
