//
//  WebViewInspectorNetworkTabView.swift
//  WebViewInspector
//
//  DevTools Network tab with opt-in Start/Stop monitoring, runtime Auto-start toggle,
//  method/error/slow/search filters, error summary banner, JSON viewer, and Copy cURL.
//

#if canImport(UIKit)
import UIKit

/// DevTools Network tab for inspecting opt-in WebView `fetch` & `XHR` traffic.
final class WebViewInspectorNetworkTabView: UIView, UITableViewDataSource, UITableViewDelegate {

    private let inspector: WebViewInspectorProtocol
    private var theme: WebViewInspectorTheme
    private var localizations: WebViewInspectorLocalizations

    private var allLogs: [WebViewInspectorNetworkLog] = []
    private var filteredLogs: [WebViewInspectorNetworkLog] = []
    private var errorCount: Int = 0
    private var slowCount: Int = 0

    private var activeWebViewId: String?
    private var isMonitoringEnabled: Bool = false
    private var isAutoStartEnabled: Bool = false

    private var selectedMethod: String?
    private var errorsOnly: Bool = false
    private var slowOnly: Bool = false
    private var isSearchOpen: Bool = false
    private var searchQuery: String = ""
    private var expandedIds: Set<String> = []
    private var manuallyParsedKeys: Set<String> = []
    private var copiedWorkItem: DispatchWorkItem?

    // Subviews
    private let containerView = UIView()
    private let toolbarView = UIView()
    private let statusDot = UIView()
    private let statusLabel = UILabel()
    private let countBadge = UILabel()
    private let toggleMonitorButton = UIButton(type: .system)
    private let autoStartButton = UIButton(type: .system)
    private let copiedBadge = UILabel()
    private let searchToggleButton = UIButton(type: .system)
    private let clearButton = UIButton(type: .system)

    private let searchBarContainer = UIView()
    private let searchField = UITextField()
    private let filterScrollView = UIScrollView()
    private let filterStack = UIStackView()
    private let errorBannerButton = UIButton(type: .system)
    private let separatorView = UIView()

    private let tableView = UITableView(frame: .zero, style: .plain)
    private let emptyLabel = UILabel()
    private let optInContainer = UIView()
    private let optInTitleLabel = UILabel()
    private let optInDescLabel = UILabel()
    private let optInStartButton = UIButton(type: .system)
    private let optInAutoStartButton = UIButton(type: .system)

    init(
        inspector: WebViewInspectorProtocol,
        theme: WebViewInspectorTheme,
        localizations: WebViewInspectorLocalizations
    ) {
        self.inspector = inspector
        self.theme = theme
        self.localizations = localizations
        self.isAutoStartEnabled = inspector.isNetworkAutoStartEnabled
        super.init(frame: .zero)
        setupViews()
        applyTheme()
        rebuildFilterChips()
        refreshMonitoringUI()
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

        setupToolbar()
        setupSearchBar()
        setupFilterBar()
        setupErrorBanner()
        setupBody()

        mainStack.addArrangedSubview(toolbarView)
        mainStack.addArrangedSubview(searchBarContainer)
        mainStack.addArrangedSubview(filterScrollView)
        mainStack.addArrangedSubview(errorBannerButton)
        mainStack.addArrangedSubview(separatorView)
        mainStack.addArrangedSubview(tableView)
        mainStack.addArrangedSubview(optInContainer)
    }

    private func setupToolbar() {
        toolbarView.heightAnchor.constraint(equalToConstant: 32).isActive = true

        statusDot.layer.cornerRadius = 3.5
        statusDot.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            statusDot.widthAnchor.constraint(equalToConstant: 7),
            statusDot.heightAnchor.constraint(equalToConstant: 7)
        ])

        statusLabel.font = .systemFont(ofSize: 10.5, weight: .semibold)
        countBadge.font = .monospacedSystemFont(ofSize: 9.5, weight: .semibold)
        countBadge.layer.cornerRadius = 8
        countBadge.clipsToBounds = true

        toggleMonitorButton.layer.cornerRadius = 4
        toggleMonitorButton.layer.borderWidth = 0.8
        toggleMonitorButton.applyInspectorPadding(
            top: 2, leading: 6, bottom: 2, trailing: 6,
            font: .systemFont(ofSize: 9.5, weight: .bold)
        )
        toggleMonitorButton.addTarget(self, action: #selector(toggleMonitoringTapped), for: .touchUpInside)

        autoStartButton.layer.cornerRadius = 4
        autoStartButton.layer.borderWidth = 0.8
        autoStartButton.applyInspectorPadding(
            top: 2, leading: 6, bottom: 2, trailing: 6,
            font: .systemFont(ofSize: 9.5, weight: .semibold)
        )
        autoStartButton.addTarget(self, action: #selector(toggleAutoStartTapped), for: .touchUpInside)

        copiedBadge.font = .systemFont(ofSize: 9.5, weight: .semibold)
        copiedBadge.layer.cornerRadius = 8
        copiedBadge.clipsToBounds = true
        copiedBadge.isHidden = true

        let iconConfig = UIImage.SymbolConfiguration(pointSize: 11, weight: .medium)
        searchToggleButton.setImage(UIImage(systemName: "magnifyingglass", withConfiguration: iconConfig), for: .normal)
        searchToggleButton.addTarget(self, action: #selector(toggleSearchTapped), for: .touchUpInside)

        clearButton.setImage(UIImage(systemName: "trash", withConfiguration: iconConfig), for: .normal)
        clearButton.addTarget(self, action: #selector(clearTapped), for: .touchUpInside)

        let spacer = UIView()
        spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)

        let row = UIStackView(arrangedSubviews: [
            statusDot, statusLabel, countBadge, toggleMonitorButton, autoStartButton,
            spacer, copiedBadge, searchToggleButton, clearButton
        ])
        row.axis = .horizontal
        row.spacing = 5
        row.alignment = .center
        row.translatesAutoresizingMaskIntoConstraints = false
        toolbarView.addSubview(row)

        NSLayoutConstraint.activate([
            row.leadingAnchor.constraint(equalTo: toolbarView.leadingAnchor, constant: 8),
            row.trailingAnchor.constraint(equalTo: toolbarView.trailingAnchor, constant: -8),
            row.centerYAnchor.constraint(equalTo: toolbarView.centerYAnchor)
        ])
    }

    private func setupSearchBar() {
        searchBarContainer.isHidden = true
        searchBarContainer.heightAnchor.constraint(equalToConstant: 32).isActive = true

        searchField.font = .systemFont(ofSize: 11)
        searchField.layer.cornerRadius = 5
        searchField.layer.borderWidth = 0.8
        searchField.clearButtonMode = .whileEditing
        searchField.autocapitalizationType = .none
        searchField.autocorrectionType = .no
        searchField.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 8, height: 1))
        searchField.leftViewMode = .always
        searchField.addTarget(self, action: #selector(searchChanged), for: .editingChanged)
        searchField.translatesAutoresizingMaskIntoConstraints = false
        searchBarContainer.addSubview(searchField)

        NSLayoutConstraint.activate([
            searchField.topAnchor.constraint(equalTo: searchBarContainer.topAnchor, constant: 3),
            searchField.bottomAnchor.constraint(equalTo: searchBarContainer.bottomAnchor, constant: -3),
            searchField.leadingAnchor.constraint(equalTo: searchBarContainer.leadingAnchor, constant: 8),
            searchField.trailingAnchor.constraint(equalTo: searchBarContainer.trailingAnchor, constant: -8)
        ])
    }

    private func setupFilterBar() {
        filterScrollView.showsHorizontalScrollIndicator = false
        filterScrollView.heightAnchor.constraint(equalToConstant: 28).isActive = true

        filterStack.axis = .horizontal
        filterStack.spacing = 4
        filterStack.alignment = .center
        filterStack.translatesAutoresizingMaskIntoConstraints = false
        filterScrollView.addSubview(filterStack)

        NSLayoutConstraint.activate([
            filterStack.topAnchor.constraint(equalTo: filterScrollView.topAnchor, constant: 3),
            filterStack.bottomAnchor.constraint(equalTo: filterScrollView.bottomAnchor, constant: -3),
            filterStack.leadingAnchor.constraint(equalTo: filterScrollView.leadingAnchor, constant: 8),
            filterStack.trailingAnchor.constraint(equalTo: filterScrollView.trailingAnchor, constant: -8),
            filterStack.heightAnchor.constraint(equalTo: filterScrollView.heightAnchor, constant: -6)
        ])
    }

    private func setupErrorBanner() {
        errorBannerButton.isHidden = true
        errorBannerButton.contentHorizontalAlignment = .left
        errorBannerButton.applyInspectorPadding(
            top: 4, leading: 10, bottom: 4, trailing: 10,
            font: .systemFont(ofSize: 10, weight: .semibold)
        )
        errorBannerButton.addTarget(self, action: #selector(errorBannerTapped), for: .touchUpInside)
    }

    private func setupBody() {
        separatorView.heightAnchor.constraint(equalToConstant: 1).isActive = true

        tableView.dataSource = self
        tableView.delegate = self
        tableView.backgroundColor = .clear
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 42
        tableView.keyboardDismissMode = .onDrag
        tableView.register(
            WebViewInspectorNetworkLogCell.self,
            forCellReuseIdentifier: WebViewInspectorNetworkLogCell.reuseIdentifier
        )

        emptyLabel.font = .systemFont(ofSize: 11)
        emptyLabel.textAlignment = .center
        emptyLabel.numberOfLines = 0
        tableView.backgroundView = emptyLabel

        // Opt-in empty state prompt
        optInTitleLabel.font = .systemFont(ofSize: 12.5, weight: .semibold)
        optInTitleLabel.textAlignment = .center

        optInDescLabel.font = .systemFont(ofSize: 10.5)
        optInDescLabel.textAlignment = .center
        optInDescLabel.numberOfLines = 0

        optInStartButton.layer.cornerRadius = 6
        optInStartButton.applyInspectorPadding(
            top: 7, leading: 14, bottom: 7, trailing: 14,
            font: .systemFont(ofSize: 11, weight: .semibold)
        )
        optInStartButton.addTarget(self, action: #selector(startMonitoringTapped), for: .touchUpInside)

        optInAutoStartButton.layer.cornerRadius = 6
        optInAutoStartButton.layer.borderWidth = 0.8
        optInAutoStartButton.applyInspectorPadding(
            top: 5, leading: 10, bottom: 5, trailing: 10,
            font: .systemFont(ofSize: 10, weight: .medium)
        )
        optInAutoStartButton.addTarget(self, action: #selector(toggleAutoStartTapped), for: .touchUpInside)

        let optStack = UIStackView(arrangedSubviews: [
            optInTitleLabel, optInDescLabel, optInStartButton, optInAutoStartButton
        ])
        optStack.axis = .vertical
        optStack.spacing = 8
        optStack.alignment = .center
        optStack.translatesAutoresizingMaskIntoConstraints = false
        optInContainer.addSubview(optStack)

        NSLayoutConstraint.activate([
            optStack.centerXAnchor.constraint(equalTo: optInContainer.centerXAnchor),
            optStack.centerYAnchor.constraint(equalTo: optInContainer.centerYAnchor),
            optStack.leadingAnchor.constraint(greaterThanOrEqualTo: optInContainer.leadingAnchor, constant: 16),
            optStack.trailingAnchor.constraint(lessThanOrEqualTo: optInContainer.trailingAnchor, constant: -16)
        ])
    }

    // MARK: - Public Updates

    func update(
        logs: [WebViewInspectorNetworkLog],
        activeWebViewId: String?,
        isAutoStartEnabled: Bool
    ) {
        self.allLogs = logs
        self.activeWebViewId = activeWebViewId
        self.isAutoStartEnabled = isAutoStartEnabled
        self.isMonitoringEnabled = activeWebViewId.map { inspector.isNetworkMonitoringEnabled(for: $0) } ?? false
        recomputeDerivedState()
        refreshMonitoringUI()
    }

    func updateStyle(theme: WebViewInspectorTheme, localizations: WebViewInspectorLocalizations) {
        self.theme = theme
        self.localizations = localizations
        applyTheme()
        rebuildFilterChips()
        refreshMonitoringUI()
        tableView.reloadData()
    }

    // MARK: - Derived State (Memoized)

    private func recomputeDerivedState() {
        let query = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let threshold = inspector.config.slowRequestThreshold
        var filtered: [WebViewInspectorNetworkLog] = []
        var errs = 0
        var slows = 0

        for log in allLogs {
            let slow = log.isSlow(threshold: threshold)
            if log.isError { errs += 1 }
            if slow { slows += 1 }

            if errorsOnly && !log.isError { continue }
            if slowOnly && !slow { continue }
            if let method = selectedMethod, log.method.uppercased() != method { continue }
            if !query.isEmpty {
                let inUrl = log.url.lowercased().contains(query)
                let inMethod = log.method.lowercased().contains(query)
                let statusStr = log.statusCode.map(String.init) ?? "err"
                let inStatus = statusStr.contains(query)
                if !inUrl && !inMethod && !inStatus { continue }
            }
            filtered.append(log)
        }

        filteredLogs = filtered
        errorCount = errs
        slowCount = slows

        countBadge.text = " \(filteredLogs.count) "
        emptyLabel.isHidden = !filteredLogs.isEmpty
        emptyLabel.text = allLogs.isEmpty ? localizations.noNetworkLogs : localizations.noMatchingRequests

        rebuildFilterChips()
        tableView.reloadData()
    }

    private func refreshMonitoringUI() {
        let showOptIn = !isMonitoringEnabled && allLogs.isEmpty
        optInContainer.isHidden = !showOptIn
        tableView.isHidden = showOptIn
        filterScrollView.isHidden = showOptIn
        errorBannerButton.isHidden = showOptIn || errorCount == 0

        if errorCount > 0 {
            errorBannerButton.setTitle("⚠ \(errorCount) \(localizations.failedRequestsSummary)", for: .normal)
            errorBannerButton.backgroundColor = theme.errorColor.withAlphaComponent(0.14)
            errorBannerButton.applyInspectorForegroundColor(theme.errorColor)
        }

        statusDot.backgroundColor = isMonitoringEnabled ? theme.logColor : theme.textMuted
        statusLabel.text = isMonitoringEnabled ? localizations.monitoringActive : localizations.tabNetwork
        statusLabel.textColor = isMonitoringEnabled ? theme.logColor : theme.textPrimary

        if isMonitoringEnabled {
            toggleMonitorButton.setTitle(localizations.stopMonitoring, for: .normal)
            toggleMonitorButton.backgroundColor = theme.errorColor.withAlphaComponent(0.15)
            toggleMonitorButton.applyInspectorForegroundColor(theme.errorColor)
            toggleMonitorButton.layer.borderColor = theme.errorColor.withAlphaComponent(0.5).cgColor
        } else {
            toggleMonitorButton.setTitle(localizations.startMonitoring, for: .normal)
            toggleMonitorButton.backgroundColor = theme.accentSoft
            toggleMonitorButton.applyInspectorForegroundColor(theme.accent)
            toggleMonitorButton.layer.borderColor = theme.accent.withAlphaComponent(0.5).cgColor
        }
        toggleMonitorButton.isHidden = showOptIn
        toggleMonitorButton.isEnabled = activeWebViewId != nil

        let autoTitle = "\(isAutoStartEnabled ? "●" : "○") \(localizations.autoStartLabel)"
        for btn in [autoStartButton, optInAutoStartButton] {
            btn.setTitle(autoTitle, for: .normal)
            btn.backgroundColor = isAutoStartEnabled ? theme.logColor.withAlphaComponent(0.16) : theme.surfaceSubtle
            btn.applyInspectorForegroundColor(isAutoStartEnabled ? theme.logColor : theme.textSecondary)
            btn.layer.borderColor = (isAutoStartEnabled ? theme.logColor : theme.border).cgColor
        }

        optInStartButton.isEnabled = activeWebViewId != nil
        optInStartButton.alpha = activeWebViewId != nil ? 1.0 : 0.45
    }

    private func applyTheme() {
        containerView.backgroundColor = theme.consoleBackground
        containerView.layer.borderColor = theme.border.cgColor
        toolbarView.backgroundColor = theme.surfaceElevated
        searchBarContainer.backgroundColor = theme.surfaceElevated
        filterScrollView.backgroundColor = theme.surfaceElevated
        separatorView.backgroundColor = theme.border

        countBadge.backgroundColor = theme.surfaceSubtle
        countBadge.textColor = theme.textSecondary

        copiedBadge.text = " \(localizations.copied) "
        copiedBadge.backgroundColor = theme.logColor.withAlphaComponent(0.18)
        copiedBadge.textColor = theme.logColor

        searchToggleButton.tintColor = isSearchOpen ? theme.accent : theme.textSecondary
        clearButton.tintColor = theme.textSecondary
        clearButton.accessibilityLabel = localizations.clearNetworkTooltip

        searchField.backgroundColor = theme.consoleBackground
        searchField.textColor = theme.textPrimary
        searchField.layer.borderColor = theme.border.cgColor
        searchField.attributedPlaceholder = NSAttributedString(
            string: localizations.networkSearchPlaceholder,
            attributes: [.foregroundColor: theme.textMuted]
        )

        tableView.separatorColor = theme.border.withAlphaComponent(0.5)
        emptyLabel.textColor = theme.textMuted

        optInTitleLabel.text = localizations.networkMonitoringDisabledTitle
        optInTitleLabel.textColor = theme.textPrimary
        optInDescLabel.text = localizations.networkMonitoringDisabledDescription
        optInDescLabel.textColor = theme.textSecondary
        optInStartButton.setTitle(localizations.startMonitoring, for: .normal)
        optInStartButton.backgroundColor = theme.accent
        optInStartButton.applyInspectorForegroundColor(.white)
    }

    private func rebuildFilterChips() {
        for view in filterStack.arrangedSubviews {
            filterStack.removeArrangedSubview(view)
            view.removeFromSuperview()
        }

        filterStack.addArrangedSubview(makeChip(
            title: localizations.filterAll,
            isActive: selectedMethod == nil && !errorsOnly && !slowOnly,
            accentColor: theme.accent
        ) { [weak self] in
            self?.selectedMethod = nil
            self?.errorsOnly = false
            self?.slowOnly = false
            self?.recomputeDerivedState()
        })

        for method in ["GET", "POST", "PUT", "DELETE"] {
            filterStack.addArrangedSubview(makeChip(
                title: method,
                isActive: selectedMethod == method,
                accentColor: theme.debugColor
            ) { [weak self] in
                guard let self = self else { return }
                self.selectedMethod = (self.selectedMethod == method) ? nil : method
                self.recomputeDerivedState()
            })
        }

        filterStack.addArrangedSubview(makeChip(
            title: errorCount > 0 ? "ERR (\(errorCount))" : "ERR",
            isActive: errorsOnly,
            accentColor: theme.errorColor
        ) { [weak self] in
            self?.errorsOnly.toggle()
            self?.recomputeDerivedState()
        })

        filterStack.addArrangedSubview(makeChip(
            title: slowCount > 0 ? "\(localizations.slowBadge) (\(slowCount))" : localizations.slowBadge,
            isActive: slowOnly,
            accentColor: theme.warnColor
        ) { [weak self] in
            self?.slowOnly.toggle()
            self?.recomputeDerivedState()
        })
    }

    private func makeChip(
        title: String,
        isActive: Bool,
        accentColor: UIColor,
        action: @escaping () -> Void
    ) -> UIButton {
        let btn = UIButton(type: .system)
        btn.setTitle(title, for: .normal)
        btn.applyInspectorPadding(
            top: 2, leading: 7, bottom: 2, trailing: 7,
            font: .systemFont(ofSize: 9.5, weight: isActive ? .bold : .medium)
        )
        btn.layer.cornerRadius = 10
        btn.layer.borderWidth = 0.8
        btn.backgroundColor = isActive ? accentColor.withAlphaComponent(0.18) : theme.surfaceSubtle
        btn.applyInspectorForegroundColor(isActive ? accentColor : theme.textSecondary)
        btn.layer.borderColor = (isActive ? accentColor : theme.border).cgColor
        btn.addAction(UIAction { _ in action() }, for: .touchUpInside)
        return btn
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

    // MARK: - Actions

    @objc private func startMonitoringTapped() {
        guard let webViewId = activeWebViewId else { return }
        Task { [weak self] in
            guard let self = self else { return }
            _ = await self.inspector.enableNetworkMonitoring(for: webViewId)
            await MainActor.run {
                self.isMonitoringEnabled = self.inspector.isNetworkMonitoringEnabled(for: webViewId)
                self.refreshMonitoringUI()
            }
        }
    }

    @objc private func toggleMonitoringTapped() {
        guard let webViewId = activeWebViewId else { return }
        let currentlyEnabled = isMonitoringEnabled
        Task { [weak self] in
            guard let self = self else { return }
            if currentlyEnabled {
                _ = await self.inspector.disableNetworkMonitoring(for: webViewId)
            } else {
                _ = await self.inspector.enableNetworkMonitoring(for: webViewId)
            }
            await MainActor.run {
                self.isMonitoringEnabled = self.inspector.isNetworkMonitoringEnabled(for: webViewId)
                self.refreshMonitoringUI()
            }
        }
    }

    @objc private func toggleAutoStartTapped() {
        let next = !isAutoStartEnabled
        inspector.setNetworkAutoStart(next)
        isAutoStartEnabled = inspector.isNetworkAutoStartEnabled
        refreshMonitoringUI()
    }

    @objc private func toggleSearchTapped() {
        isSearchOpen.toggle()
        searchBarContainer.isHidden = !isSearchOpen
        searchToggleButton.tintColor = isSearchOpen ? theme.accent : theme.textSecondary
        if isSearchOpen {
            searchField.becomeFirstResponder()
        } else {
            searchField.resignFirstResponder()
            searchField.text = ""
            searchQuery = ""
            recomputeDerivedState()
        }
    }

    @objc private func searchChanged() {
        searchQuery = searchField.text ?? ""
        recomputeDerivedState()
    }

    @objc private func errorBannerTapped() {
        errorsOnly = true
        recomputeDerivedState()
    }

    @objc private func clearTapped() {
        expandedIds.removeAll()
        manuallyParsedKeys.removeAll()
        inspector.clearNetworkLogs()
    }

    // MARK: - UITableViewDataSource & Delegate

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return filteredLogs.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(
            withIdentifier: WebViewInspectorNetworkLogCell.reuseIdentifier,
            for: indexPath
        ) as? WebViewInspectorNetworkLogCell else {
            return UITableViewCell()
        }

        let log = filteredLogs[indexPath.row]
        cell.configure(
            log: log,
            isExpanded: expandedIds.contains(log.id),
            slowThreshold: inspector.config.slowRequestThreshold,
            manuallyParsedKeys: manuallyParsedKeys,
            theme: theme,
            localizations: localizations
        )

        cell.onCopyCurl = { [weak self] in
            UIPasteboard.general.string = log.toCurlCommand()
            self?.showCopiedFeedback()
        }
        cell.onParseLargeBody = { [weak self] key in
            guard let self = self else { return }
            self.manuallyParsedKeys.insert(key)
            self.tableView.reloadRows(at: [indexPath], with: .none)
        }
        cell.onJsonCopied = { [weak self] _ in
            self?.showCopiedFeedback()
        }
        cell.onLayoutChanged = { [weak self] in
            self?.tableView.performBatchUpdates(nil)
        }

        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let log = filteredLogs[indexPath.row]
        if expandedIds.contains(log.id) {
            expandedIds.remove(log.id)
        } else {
            expandedIds.insert(log.id)
        }
        tableView.reloadRows(at: [indexPath], with: .automatic)
    }
}
#endif
