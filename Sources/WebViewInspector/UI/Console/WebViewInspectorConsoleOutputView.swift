//
//  WebViewInspectorConsoleOutputView.swift
//  WebViewInspector
//
//  Console output panel with level filter chips, real-time keyword search,
//  bookmarking, one-tap copy with feedback pill, and memoized list rendering.
//

#if canImport(UIKit)
import UIKit

/// Console output panel using a reusable `UITableView` and memoized filter/counter state.
final class WebViewInspectorConsoleOutputView: UIView, UITableViewDataSource, UITableViewDelegate {

    // MARK: - Properties

    private var theme: WebViewInspectorTheme
    private var localizations: WebViewInspectorLocalizations
    private var allLogs: [WebViewInspectorConsoleMessage] = []

    // Memoized derived state
    private var filteredLogs: [WebViewInspectorConsoleMessage] = []
    private var errorCount: Int = 0
    private var bookmarkCount: Int = 0

    // Filter state
    private var selectedLevel: WebViewInspectorConsoleLevel?
    private var bookmarksOnly: Bool = false
    private var isSearchOpen: Bool = false
    private var searchQuery: String = ""
    private var bookmarkedIds: Set<UUID> = []
    private var manuallyParsedLargeIds: Set<UUID> = []
    private var copiedHideWorkItem: DispatchWorkItem?

    var onClear: (() -> Void)?

    // MARK: - Subviews

    private let containerView = UIView()
    private let toolbarView = UIView()
    private let titleLabel = UILabel()
    private let countBadgeLabel = UILabel()
    private let copiedBadgeLabel = UILabel()
    private let searchToggleButton = UIButton(type: .system)
    private let clearButton = UIButton(type: .system)

    private let searchBarContainer = UIView()
    private let searchField = UITextField()

    private let filterScrollView = UIScrollView()
    private let filterStack = UIStackView()

    private let separatorView = UIView()
    private let tableView = UITableView(frame: .zero, style: .plain)
    private let emptyLabel = UILabel()

    // MARK: - Init

    init(theme: WebViewInspectorTheme, localizations: WebViewInspectorLocalizations) {
        self.theme = theme
        self.localizations = localizations
        super.init(frame: .zero)
        setupViews()
        applyTheme()
        rebuildFilterChips()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Setup

    private func setupViews() {
        containerView.layer.cornerRadius = 8
        containerView.layer.borderWidth = 1
        containerView.clipsToBounds = true
        containerView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(containerView)

        NSLayoutConstraint.activate([
            containerView.topAnchor.constraint(equalTo: topAnchor),
            containerView.leadingAnchor.constraint(equalTo: leadingAnchor),
            containerView.trailingAnchor.constraint(equalTo: trailingAnchor),
            containerView.bottomAnchor.constraint(equalTo: bottomAnchor)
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
        setupTableView()

        mainStack.addArrangedSubview(toolbarView)
        mainStack.addArrangedSubview(searchBarContainer)
        mainStack.addArrangedSubview(filterScrollView)
        mainStack.addArrangedSubview(separatorView)
        mainStack.addArrangedSubview(tableView)
    }

    private func setupToolbar() {
        toolbarView.translatesAutoresizingMaskIntoConstraints = false
        toolbarView.heightAnchor.constraint(equalToConstant: 30).isActive = true

        titleLabel.font = .systemFont(ofSize: 11, weight: .semibold)
        countBadgeLabel.font = .monospacedSystemFont(ofSize: 9.5, weight: .semibold)
        countBadgeLabel.layer.cornerRadius = 8
        countBadgeLabel.clipsToBounds = true
        countBadgeLabel.textAlignment = .center

        copiedBadgeLabel.font = .systemFont(ofSize: 9.5, weight: .semibold)
        copiedBadgeLabel.layer.cornerRadius = 8
        copiedBadgeLabel.clipsToBounds = true
        copiedBadgeLabel.isHidden = true

        let iconConfig = UIImage.SymbolConfiguration(pointSize: 11, weight: .medium)
        searchToggleButton.setImage(UIImage(systemName: "magnifyingglass", withConfiguration: iconConfig), for: .normal)
        searchToggleButton.addTarget(self, action: #selector(toggleSearchTapped), for: .touchUpInside)

        clearButton.setTitleColor(.white, for: .normal)
        clearButton.titleLabel?.font = .systemFont(ofSize: 10, weight: .semibold)
        clearButton.layer.cornerRadius = 4
        clearButton.addTarget(self, action: #selector(clearTapped), for: .touchUpInside)
        clearButton.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            clearButton.widthAnchor.constraint(equalToConstant: 52),
            clearButton.heightAnchor.constraint(equalToConstant: 22)
        ])

        let spacer = UIView()
        spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)

        let row = UIStackView(arrangedSubviews: [
            titleLabel, countBadgeLabel, spacer, copiedBadgeLabel, searchToggleButton, clearButton
        ])
        row.axis = .horizontal
        row.spacing = 6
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
        searchBarContainer.translatesAutoresizingMaskIntoConstraints = false
        searchBarContainer.heightAnchor.constraint(equalToConstant: 32).isActive = true

        searchField.font = .systemFont(ofSize: 11)
        searchField.borderStyle = .none
        searchField.layer.cornerRadius = 5
        searchField.layer.borderWidth = 0.8
        searchField.clearButtonMode = .whileEditing
        searchField.autocapitalizationType = .none
        searchField.autocorrectionType = .no
        searchField.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 8, height: 1))
        searchField.leftViewMode = .always
        searchField.addTarget(self, action: #selector(searchTextChanged), for: .editingChanged)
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
        filterScrollView.translatesAutoresizingMaskIntoConstraints = false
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

    private func setupTableView() {
        separatorView.translatesAutoresizingMaskIntoConstraints = false
        separatorView.heightAnchor.constraint(equalToConstant: 1).isActive = true

        tableView.dataSource = self
        tableView.delegate = self
        tableView.backgroundColor = .clear
        tableView.separatorInset = UIEdgeInsets(top: 0, left: 8, bottom: 0, right: 8)
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 48
        tableView.keyboardDismissMode = .onDrag
        tableView.register(
            WebViewInspectorConsoleLogCell.self,
            forCellReuseIdentifier: WebViewInspectorConsoleLogCell.reuseIdentifier
        )

        emptyLabel.font = .systemFont(ofSize: 11)
        emptyLabel.textAlignment = .center
        emptyLabel.numberOfLines = 0
        tableView.backgroundView = emptyLabel
    }

    // MARK: - Public Updates

    func update(logs: [WebViewInspectorConsoleMessage]) {
        self.allLogs = logs
        recomputeDerivedState()
    }

    func updateStyle(theme: WebViewInspectorTheme, localizations: WebViewInspectorLocalizations) {
        self.theme = theme
        self.localizations = localizations
        applyTheme()
        rebuildFilterChips()
        tableView.reloadData()
    }

    func scrollToTop() {
        guard !filteredLogs.isEmpty else { return }
        tableView.scrollToRow(at: IndexPath(row: 0, section: 0), at: .top, animated: true)
    }

    // MARK: - Derived State (Memoized)

    private func recomputeDerivedState() {
        let query = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        var filtered: [WebViewInspectorConsoleMessage] = []
        var errs = 0
        var bookmarks = 0

        for log in allLogs {
            if log.level == .error { errs += 1 }
            let isSaved = bookmarkedIds.contains(log.id)
            if isSaved { bookmarks += 1 }

            if bookmarksOnly && !isSaved { continue }
            if let level = selectedLevel, log.level != level { continue }
            if !query.isEmpty {
                let inMsg = log.message.lowercased().contains(query)
                let inId = log.webViewId.lowercased().contains(query)
                if !inMsg && !inId { continue }
            }
            filtered.append(log)
        }

        filteredLogs = filtered
        errorCount = errs
        bookmarkCount = bookmarks

        countBadgeLabel.text = " \(filteredLogs.count) "
        emptyLabel.isHidden = !filteredLogs.isEmpty
        emptyLabel.text = allLogs.isEmpty ? localizations.noLogs : localizations.noMatchingLogs

        rebuildFilterChips()
        tableView.reloadData()
    }

    private func applyTheme() {
        containerView.backgroundColor = theme.consoleBackground
        containerView.layer.borderColor = theme.border.cgColor
        toolbarView.backgroundColor = theme.surfaceElevated
        searchBarContainer.backgroundColor = theme.surfaceElevated
        filterScrollView.backgroundColor = theme.surfaceElevated
        separatorView.backgroundColor = theme.border

        titleLabel.text = localizations.consoleOutput
        titleLabel.textColor = theme.textPrimary

        countBadgeLabel.backgroundColor = theme.surfaceSubtle
        countBadgeLabel.textColor = theme.textSecondary

        copiedBadgeLabel.text = " \(localizations.copied) "
        copiedBadgeLabel.backgroundColor = theme.logColor.withAlphaComponent(0.18)
        copiedBadgeLabel.textColor = theme.logColor

        searchToggleButton.tintColor = isSearchOpen ? theme.accent : theme.textSecondary
        searchToggleButton.accessibilityLabel = localizations.searchTooltip

        clearButton.setTitle(localizations.clearConsoleTooltip.components(separatedBy: " ").first ?? "Clear", for: .normal)
        clearButton.backgroundColor = theme.surfaceSubtle
        clearButton.setTitleColor(theme.textPrimary, for: .normal)

        searchField.backgroundColor = theme.consoleBackground
        searchField.textColor = theme.textPrimary
        searchField.layer.borderColor = theme.border.cgColor
        searchField.attributedPlaceholder = NSAttributedString(
            string: localizations.searchPlaceholder,
            attributes: [.foregroundColor: theme.textMuted]
        )

        tableView.separatorColor = theme.border.withAlphaComponent(0.6)
        emptyLabel.textColor = theme.textMuted
    }

    private func rebuildFilterChips() {
        for view in filterStack.arrangedSubviews {
            filterStack.removeArrangedSubview(view)
            view.removeFromSuperview()
        }

        filterStack.addArrangedSubview(makeChip(
            title: localizations.filterAll,
            isActive: selectedLevel == nil && !bookmarksOnly,
            accentColor: theme.accent
        ) { [weak self] in
            self?.selectedLevel = nil
            self?.bookmarksOnly = false
            self?.recomputeDerivedState()
        })

        let levels: [(WebViewInspectorConsoleLevel, String)] = [
            (.log, "LOG"),
            (.warning, "WARN"),
            (.error, errorCount > 0 ? "ERR (\(errorCount))" : "ERR"),
            (.debug, "DBG"),
            (.info, "INFO")
        ]

        for (level, title) in levels {
            filterStack.addArrangedSubview(makeChip(
                title: title,
                isActive: !bookmarksOnly && selectedLevel == level,
                accentColor: theme.color(for: level)
            ) { [weak self] in
                guard let self = self else { return }
                self.bookmarksOnly = false
                self.selectedLevel = (self.selectedLevel == level) ? nil : level
                self.recomputeDerivedState()
            })
        }

        let bookmarkTitle = bookmarkCount > 0
            ? "★ \(localizations.filterBookmarks) (\(bookmarkCount))"
            : "★ \(localizations.filterBookmarks)"
        filterStack.addArrangedSubview(makeChip(
            title: bookmarkTitle,
            isActive: bookmarksOnly,
            accentColor: theme.bookmarkColor
        ) { [weak self] in
            guard let self = self else { return }
            self.bookmarksOnly.toggle()
            if self.bookmarksOnly {
                self.selectedLevel = nil
            }
            self.recomputeDerivedState()
        })
    }

    private func makeChip(
        title: String,
        isActive: Bool,
        accentColor: UIColor,
        action: @escaping () -> Void
    ) -> UIButton {
        let button = UIButton(type: .system)
        button.setTitle(title, for: .normal)
        button.applyInspectorPadding(
            top: 2, leading: 7, bottom: 2, trailing: 7,
            font: .systemFont(ofSize: 9.5, weight: isActive ? .bold : .medium)
        )
        button.layer.cornerRadius = 10
        button.layer.borderWidth = 0.8
        button.backgroundColor = isActive ? accentColor.withAlphaComponent(0.18) : theme.surfaceSubtle
        button.applyInspectorForegroundColor(isActive ? accentColor : theme.textSecondary)
        button.layer.borderColor = (isActive ? accentColor : theme.border).cgColor
        button.addAction(UIAction { _ in action() }, for: .touchUpInside)
        return button
    }

    private func showCopiedFeedback() {
        copiedHideWorkItem?.cancel()
        copiedBadgeLabel.isHidden = false
        let work = DispatchWorkItem { [weak self] in
            self?.copiedBadgeLabel.isHidden = true
        }
        copiedHideWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.4, execute: work)
    }

    // MARK: - Actions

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

    @objc private func searchTextChanged() {
        searchQuery = searchField.text ?? ""
        recomputeDerivedState()
    }

    @objc private func clearTapped() {
        bookmarkedIds.removeAll()
        manuallyParsedLargeIds.removeAll()
        onClear?()
    }

    // MARK: - UITableViewDataSource

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return filteredLogs.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(
            withIdentifier: WebViewInspectorConsoleLogCell.reuseIdentifier,
            for: indexPath
        ) as? WebViewInspectorConsoleLogCell else {
            return UITableViewCell()
        }

        let log = filteredLogs[indexPath.row]
        cell.configure(
            log: log,
            isBookmarked: bookmarkedIds.contains(log.id),
            isLargeJsonManuallyParsed: manuallyParsedLargeIds.contains(log.id),
            theme: theme,
            localizations: localizations
        )

        cell.onCopyTapped = { [weak self] in
            UIPasteboard.general.string = log.message
            self?.showCopiedFeedback()
        }

        cell.onBookmarkTapped = { [weak self] in
            guard let self = self else { return }
            if self.bookmarkedIds.contains(log.id) {
                self.bookmarkedIds.remove(log.id)
            } else {
                self.bookmarkedIds.insert(log.id)
            }
            self.recomputeDerivedState()
        }

        cell.onParseLargeJsonTapped = { [weak self] in
            guard let self = self else { return }
            self.manuallyParsedLargeIds.insert(log.id)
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
}
#endif
