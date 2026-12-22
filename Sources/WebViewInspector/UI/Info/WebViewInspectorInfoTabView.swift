//
//  WebViewInspectorInfoTabView.swift
//  WebViewInspector
//
//  DevTools Navigation & Page Info tab with Back/Forward/Reload controls,
//  editable URL bar with automatic https:// normalization, and live page/environment cards.
//

#if canImport(UIKit)
import UIKit
import WebKit

/// DevTools Navigation & Page Info inspector tab.
final class WebViewInspectorInfoTabView: UIView, UITextFieldDelegate {

    private var theme: WebViewInspectorTheme
    private var localizations: WebViewInspectorLocalizations
    private weak var activeWebView: WKWebView?
    private var activeWebViewId: String?
    private var pageInfo: WebViewInspectorPageInfo?
    private var copiedWorkItem: DispatchWorkItem?

    var onNavigate: ((String) -> Void)?

    private let scrollView = UIScrollView()
    private let contentStack = UIStackView()

    // Navigation bar
    private let navContainer = UIView()
    private let backButton = UIButton(type: .system)
    private let forwardButton = UIButton(type: .system)
    private let reloadButton = UIButton(type: .system)
    private let urlField = UITextField()
    private let goButton = UIButton(type: .system)

    // Page info header & cards
    private let infoHeaderLabel = UILabel()
    private let copiedBadge = UILabel()
    private let refreshInfoButton = UIButton(type: .system)
    private let cardsContainer = UIView()
    private let cardsStack = UIStackView()

    init(theme: WebViewInspectorTheme, localizations: WebViewInspectorLocalizations) {
        self.theme = theme
        self.localizations = localizations
        super.init(frame: .zero)
        setupViews()
        applyTheme()
        rebuildCards()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupViews() {
        scrollView.alwaysBounceVertical = true
        scrollView.keyboardDismissMode = .onDrag
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(scrollView)

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: topAnchor, constant: 4),
            scrollView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 8),
            scrollView.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -8),
            scrollView.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -8)
        ])

        contentStack.axis = .vertical
        contentStack.spacing = 8
        contentStack.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(contentStack)

        NSLayoutConstraint.activate([
            contentStack.topAnchor.constraint(equalTo: scrollView.topAnchor),
            contentStack.leadingAnchor.constraint(equalTo: scrollView.leadingAnchor),
            contentStack.trailingAnchor.constraint(equalTo: scrollView.trailingAnchor),
            contentStack.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor),
            contentStack.widthAnchor.constraint(equalTo: scrollView.widthAnchor)
        ])

        setupNavBar()
        setupCardsSection()
    }

    private func setupNavBar() {
        navContainer.layer.cornerRadius = 8
        navContainer.layer.borderWidth = 1

        let iconConfig = UIImage.SymbolConfiguration(pointSize: 11, weight: .semibold)
        backButton.setImage(UIImage(systemName: "chevron.left", withConfiguration: iconConfig), for: .normal)
        backButton.addTarget(self, action: #selector(backTapped), for: .touchUpInside)

        forwardButton.setImage(UIImage(systemName: "chevron.right", withConfiguration: iconConfig), for: .normal)
        forwardButton.addTarget(self, action: #selector(forwardTapped), for: .touchUpInside)

        reloadButton.setImage(UIImage(systemName: "arrow.clockwise", withConfiguration: iconConfig), for: .normal)
        reloadButton.addTarget(self, action: #selector(reloadTapped), for: .touchUpInside)

        for btn in [backButton, forwardButton, reloadButton] {
            btn.widthAnchor.constraint(equalToConstant: 24).isActive = true
            btn.heightAnchor.constraint(equalToConstant: 26).isActive = true
        }

        urlField.font = .monospacedSystemFont(ofSize: 10.5, weight: .regular)
        urlField.layer.cornerRadius = 5
        urlField.layer.borderWidth = 0.8
        urlField.keyboardType = .URL
        urlField.returnKeyType = .go
        urlField.autocapitalizationType = .none
        urlField.autocorrectionType = .no
        urlField.clearButtonMode = .whileEditing
        urlField.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 6, height: 1))
        urlField.leftViewMode = .always
        urlField.delegate = self
        urlField.heightAnchor.constraint(equalToConstant: 26).isActive = true

        goButton.layer.cornerRadius = 5
        goButton.applyInspectorPadding(
            top: 4, leading: 8, bottom: 4, trailing: 8,
            font: .systemFont(ofSize: 10, weight: .semibold)
        )
        goButton.addTarget(self, action: #selector(goTapped), for: .touchUpInside)
        goButton.setContentHuggingPriority(.required, for: .horizontal)

        let row = UIStackView(arrangedSubviews: [backButton, forwardButton, reloadButton, urlField, goButton])
        row.axis = .horizontal
        row.spacing = 4
        row.alignment = .center
        row.translatesAutoresizingMaskIntoConstraints = false
        navContainer.addSubview(row)

        NSLayoutConstraint.activate([
            row.topAnchor.constraint(equalTo: navContainer.topAnchor, constant: 6),
            row.leadingAnchor.constraint(equalTo: navContainer.leadingAnchor, constant: 6),
            row.trailingAnchor.constraint(equalTo: navContainer.trailingAnchor, constant: -6),
            row.bottomAnchor.constraint(equalTo: navContainer.bottomAnchor, constant: -6)
        ])

        contentStack.addArrangedSubview(navContainer)
    }

    private func setupCardsSection() {
        infoHeaderLabel.font = .systemFont(ofSize: 11, weight: .semibold)
        copiedBadge.font = .systemFont(ofSize: 9.5, weight: .semibold)
        copiedBadge.layer.cornerRadius = 8
        copiedBadge.clipsToBounds = true
        copiedBadge.isHidden = true

        let iconConfig = UIImage.SymbolConfiguration(pointSize: 11, weight: .medium)
        refreshInfoButton.setImage(UIImage(systemName: "arrow.clockwise", withConfiguration: iconConfig), for: .normal)
        refreshInfoButton.addTarget(self, action: #selector(refreshInfoTapped), for: .touchUpInside)

        let spacer = UIView()
        spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)

        let headerRow = UIStackView(arrangedSubviews: [infoHeaderLabel, spacer, copiedBadge, refreshInfoButton])
        headerRow.axis = .horizontal
        headerRow.spacing = 6
        headerRow.alignment = .center
        contentStack.addArrangedSubview(headerRow)

        cardsContainer.layer.cornerRadius = 8
        cardsContainer.layer.borderWidth = 1

        cardsStack.axis = .vertical
        cardsStack.spacing = 0
        cardsStack.translatesAutoresizingMaskIntoConstraints = false
        cardsContainer.addSubview(cardsStack)

        NSLayoutConstraint.activate([
            cardsStack.topAnchor.constraint(equalTo: cardsContainer.topAnchor),
            cardsStack.leadingAnchor.constraint(equalTo: cardsContainer.leadingAnchor),
            cardsStack.trailingAnchor.constraint(equalTo: cardsContainer.trailingAnchor),
            cardsStack.bottomAnchor.constraint(equalTo: cardsContainer.bottomAnchor)
        ])

        contentStack.addArrangedSubview(cardsContainer)
    }

    // MARK: - Public Updates

    func setActiveWebView(_ instance: WebViewInspectorInstance?) {
        let newId = instance?.id
        let newWebView = instance?.wkWebView
        let changed = (newId != activeWebViewId) || (newWebView !== activeWebView)
        activeWebViewId = newId
        activeWebView = newWebView

        if !urlField.isFirstResponder {
            urlField.text = instance?.url ?? newWebView?.url?.absoluteString ?? ""
        }
        updateNavButtons()
        if changed {
            reloadPageInfo()
        }
    }

    func updateStyle(theme: WebViewInspectorTheme, localizations: WebViewInspectorLocalizations) {
        self.theme = theme
        self.localizations = localizations
        applyTheme()
        rebuildCards()
    }

    func reloadPageInfo() {
        updateNavButtons()
        guard let webView = activeWebView else {
            pageInfo = nil
            rebuildCards()
            return
        }

        Task { [weak self] in
            let info = await WebViewInspectorPageInfoService.fetchPageInfo(from: webView)
            await MainActor.run {
                guard let self = self else { return }
                self.pageInfo = info
                if !self.urlField.isFirstResponder, !info.url.isEmpty {
                    self.urlField.text = info.url
                }
                self.updateNavButtons()
                self.rebuildCards()
            }
        }
    }

    private func updateNavButtons() {
        backButton.isEnabled = activeWebView?.canGoBack ?? false
        forwardButton.isEnabled = activeWebView?.canGoForward ?? false
        reloadButton.isEnabled = activeWebView != nil
        goButton.isEnabled = activeWebView != nil
    }

    private func applyTheme() {
        navContainer.backgroundColor = theme.surfaceElevated
        navContainer.layer.borderColor = theme.border.cgColor

        backButton.tintColor = theme.textPrimary
        backButton.accessibilityLabel = localizations.backTooltip
        forwardButton.tintColor = theme.textPrimary
        forwardButton.accessibilityLabel = localizations.forwardTooltip
        reloadButton.tintColor = theme.textPrimary
        reloadButton.accessibilityLabel = localizations.reloadTooltip

        urlField.backgroundColor = theme.consoleBackground
        urlField.textColor = theme.textPrimary
        urlField.layer.borderColor = theme.border.cgColor
        urlField.attributedPlaceholder = NSAttributedString(
            string: localizations.urlPlaceholder,
            attributes: [.foregroundColor: theme.textMuted]
        )

        goButton.setTitle(localizations.goTooltip, for: .normal)
        goButton.backgroundColor = theme.accent
        goButton.applyInspectorForegroundColor(.white)

        infoHeaderLabel.text = localizations.pageInfoTitle
        infoHeaderLabel.textColor = theme.textPrimary

        copiedBadge.text = " \(localizations.copied) "
        copiedBadge.backgroundColor = theme.logColor.withAlphaComponent(0.18)
        copiedBadge.textColor = theme.logColor

        refreshInfoButton.tintColor = theme.textSecondary
        refreshInfoButton.accessibilityLabel = localizations.refreshTooltip

        cardsContainer.backgroundColor = theme.consoleBackground
        cardsContainer.layer.borderColor = theme.border.cgColor
    }

    private func rebuildCards() {
        for view in cardsStack.arrangedSubviews {
            cardsStack.removeArrangedSubview(view)
            view.removeFromSuperview()
        }

        let info = pageInfo ?? WebViewInspectorPageInfo()
        let rows: [(String, String)] = [
            (localizations.pageTitleLabel, info.title.isEmpty ? "—" : info.title),
            (localizations.pageUrlLabel, info.url.isEmpty ? "—" : info.url),
            (localizations.readyStateLabel, info.readyState.isEmpty ? "—" : info.readyState),
            (localizations.viewportLabel, info.formattedViewport),
            (localizations.domNodesLabel, info.domNodeCount > 0 ? "\(info.domNodeCount)" : "—"),
            (localizations.loadTimeLabel, info.formattedLoadTime),
            (localizations.userAgentLabel, info.userAgent.isEmpty ? "—" : info.userAgent)
        ]

        for (index, item) in rows.enumerated() {
            cardsStack.addArrangedSubview(makeInfoRow(label: item.0, value: item.1))
            if index < rows.count - 1 {
                let divider = UIView()
                divider.backgroundColor = theme.border.withAlphaComponent(0.5)
                divider.heightAnchor.constraint(equalToConstant: 0.5).isActive = true
                cardsStack.addArrangedSubview(divider)
            }
        }
    }

    private func makeInfoRow(label: String, value: String) -> UIView {
        let button = UIButton(type: .custom)
        let titleLbl = UILabel()
        titleLbl.text = label
        titleLbl.font = .systemFont(ofSize: 9.5, weight: .semibold)
        titleLbl.textColor = theme.textMuted

        let valueLbl = UILabel()
        valueLbl.text = value
        valueLbl.font = .monospacedSystemFont(ofSize: 10.5, weight: .regular)
        valueLbl.textColor = theme.textPrimary
        valueLbl.numberOfLines = 0
        valueLbl.lineBreakMode = .byCharWrapping

        let stack = UIStackView(arrangedSubviews: [titleLbl, valueLbl])
        stack.axis = .vertical
        stack.spacing = 2
        stack.isUserInteractionEnabled = false
        stack.translatesAutoresizingMaskIntoConstraints = false
        button.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: button.topAnchor, constant: 6),
            stack.leadingAnchor.constraint(equalTo: button.leadingAnchor, constant: 8),
            stack.trailingAnchor.constraint(equalTo: button.trailingAnchor, constant: -8),
            stack.bottomAnchor.constraint(equalTo: button.bottomAnchor, constant: -6)
        ])

        button.addAction(UIAction { [weak self] _ in
            guard value != "—", !value.isEmpty else { return }
            UIPasteboard.general.string = value
            self?.showCopiedFeedback()
        }, for: .touchUpInside)

        return button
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

    @objc private func backTapped() {
        activeWebView?.goBack()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { [weak self] in
            self?.reloadPageInfo()
        }
    }

    @objc private func forwardTapped() {
        activeWebView?.goForward()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { [weak self] in
            self?.reloadPageInfo()
        }
    }

    @objc private func reloadTapped() {
        activeWebView?.reload()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            self?.reloadPageInfo()
        }
    }

    @objc private func goTapped() {
        urlField.resignFirstResponder()
        guard let webView = activeWebView else { return }
        let normalized = WebViewInspectorPageInfoService.normalizeUrl(urlField.text ?? "")
        guard let url = URL(string: normalized), !normalized.isEmpty else { return }
        urlField.text = normalized
        webView.load(URLRequest(url: url))
        onNavigate?(normalized)
    }

    @objc private func refreshInfoTapped() {
        reloadPageInfo()
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        goTapped()
        return true
    }
}
#endif
