//
//  WebViewInspectorPanelView.swift
//  WebViewInspector
//
//  Embeddable 5-tab DevTools panel (Console, Elements, Network, Storage, Info) with
//  WebView selector, live error count badges, and reactive config/theme updates.
//  Can be embedded inside bottom sheets, debug screens, SwiftUI, or the floating overlay shell.
//

#if canImport(UIKit)
import Combine
import UIKit

/// Embeddable WebView Inspector DevTools panel (`Console`, `Elements`, `Network`, `Storage`, `Info`).
public final class WebViewInspectorPanelView: UIView {

    // MARK: - Properties

    private let inspector: WebViewInspectorProtocol
    private let hasExplicitTheme: Bool
    private let hasExplicitLocalizations: Bool
    private var theme: WebViewInspectorTheme
    private var localizations: WebViewInspectorLocalizations
    public private(set) var activeTab: WebViewInspectorTab
    public var onTabChanged: ((WebViewInspectorTab) -> Void)?

    private var cancellables: Set<AnyCancellable> = []
    private var consoleErrorCount: Int = 0
    private var networkErrorCount: Int = 0
    private var currentActiveWebView: WebViewInspectorInstance?
    private var currentSelectedElement: WebViewInspectorElementInfo?

    // Subviews
    private let rootStack = UIStackView()
    private let selectorView: WebViewInspectorWebViewSelectorView
    private let tabBarContainer = UIView()
    private let tabBarStack = UIStackView()
    private var tabButtons: [WebViewInspectorTab: UIButton] = [:]

    private let bodyContainer = UIView()
    private let consoleTab: WebViewInspectorConsoleTabView
    private let elementsTab: WebViewInspectorElementsTabView
    private let networkTab: WebViewInspectorNetworkTabView
    private let storageTab: WebViewInspectorStorageTabView
    private let infoTab: WebViewInspectorInfoTabView

    // MARK: - Init

    public init(
        inspector: WebViewInspectorProtocol = WebViewInspector.instance,
        theme: WebViewInspectorTheme? = nil,
        localizations: WebViewInspectorLocalizations? = nil,
        initialTab: WebViewInspectorTab = .console
    ) {
        self.inspector = inspector
        self.hasExplicitTheme = (theme != nil)
        self.hasExplicitLocalizations = (localizations != nil)
        self.theme = theme ?? inspector.config.theme
        self.localizations = localizations ?? inspector.config.localizations
        self.activeTab = initialTab

        let resolvedTheme = self.theme
        let resolvedLoc = self.localizations

        self.selectorView = WebViewInspectorWebViewSelectorView(theme: resolvedTheme, localizations: resolvedLoc)
        self.consoleTab = WebViewInspectorConsoleTabView(
            inspector: inspector,
            theme: resolvedTheme,
            localizations: resolvedLoc
        )
        self.elementsTab = WebViewInspectorElementsTabView(theme: resolvedTheme, localizations: resolvedLoc)
        self.networkTab = WebViewInspectorNetworkTabView(
            inspector: inspector,
            theme: resolvedTheme,
            localizations: resolvedLoc
        )
        self.storageTab = WebViewInspectorStorageTabView(theme: resolvedTheme, localizations: resolvedLoc)
        self.infoTab = WebViewInspectorInfoTabView(theme: resolvedTheme, localizations: resolvedLoc)

        super.init(frame: .zero)
        setupViews()
        bindElementTabActions()
        applyTheme()
        selectTab(initialTab, notify: false)
        subscribeToInspector()
        syncInitialState()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Setup

    private func setupViews() {
        rootStack.axis = .vertical
        rootStack.spacing = 4
        rootStack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(rootStack)

        NSLayoutConstraint.activate([
            rootStack.topAnchor.constraint(equalTo: topAnchor),
            rootStack.leadingAnchor.constraint(equalTo: leadingAnchor),
            rootStack.trailingAnchor.constraint(equalTo: trailingAnchor),
            rootStack.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])

        selectorView.onSelectWebView = { [weak self] id in
            self?.inspector.setActiveWebView(id)
        }
        rootStack.addArrangedSubview(wrapWithHorizontalInset(selectorView, top: 6, bottom: 0))

        setupTabBar()
        rootStack.addArrangedSubview(wrapWithHorizontalInset(tabBarContainer, top: 2, bottom: 0))

        bodyContainer.translatesAutoresizingMaskIntoConstraints = false
        rootStack.addArrangedSubview(bodyContainer)

        infoTab.onNavigate = { [weak self] url in
            guard let self = self, let id = self.inspector.activeWebViewId else { return }
            self.inspector.updateWebViewUrl(id, url: url)
        }

        for tabView in [consoleTab, elementsTab, networkTab, storageTab, infoTab] {
            tabView.translatesAutoresizingMaskIntoConstraints = false
            bodyContainer.addSubview(tabView)
            NSLayoutConstraint.activate([
                tabView.topAnchor.constraint(equalTo: bodyContainer.topAnchor),
                tabView.leadingAnchor.constraint(equalTo: bodyContainer.leadingAnchor),
                tabView.trailingAnchor.constraint(equalTo: bodyContainer.trailingAnchor),
                tabView.bottomAnchor.constraint(equalTo: bodyContainer.bottomAnchor)
            ])
        }
    }

    private func bindElementTabActions() {
        elementsTab.onStartPicker = { [weak self] in
            guard let self = self else { return }
            self.dismissPopups()
            Task { [weak self] in
                await self?.inspector.startElementPicker(webViewId: nil)
            }
        }
        elementsTab.onClearHighlight = { [weak self] in
            Task { [weak self] in
                await self?.inspector.clearElementHighlight()
            }
        }
        elementsTab.onNavigateNode = { [weak self] direction, childIndex in
            Task { [weak self] in
                await self?.inspector.selectRelativeElement(direction, childIndex: childIndex)
            }
        }
        elementsTab.onUseInConsole = { [weak self] in
            guard let self = self else { return }
            self.selectTab(.console, notify: true)
            self.consoleTab.prefillAndFocus(script: "$0")
        }
        elementsTab.onToggleVisibility = { [weak self] in
            Task { [weak self] in
                await self?.inspector.toggleSelectedElementVisibility()
            }
        }
        elementsTab.onDeleteElement = { [weak self] in
            Task { [weak self] in
                await self?.inspector.deleteSelectedElement()
            }
        }
        elementsTab.onUndoDelete = { [weak self] in
            Task { [weak self] in
                await self?.inspector.undoElementDelete()
            }
        }
        elementsTab.onDuplicateElement = { [weak self] in
            Task { [weak self] in
                await self?.inspector.duplicateSelectedElement()
            }
        }
        elementsTab.onSetText = { [weak self] text in
            Task { [weak self] in
                await self?.inspector.setSelectedElementText(text)
            }
        }
        elementsTab.onSetAttribute = { [weak self] name, value in
            Task { [weak self] in
                await self?.inspector.setSelectedElementAttribute(name: name, value: value)
            }
        }
        elementsTab.onRemoveAttribute = { [weak self] name in
            Task { [weak self] in
                await self?.inspector.removeSelectedElementAttribute(name: name)
            }
        }
        elementsTab.onSetStyle = { [weak self] prop, val in
            Task { [weak self] in
                await self?.inspector.setSelectedElementStyle(property: prop, value: val)
            }
        }
        elementsTab.onInsertChildHtml = { [weak self] html in
            Task { [weak self] in
                await self?.inspector.insertChildHtmlIntoSelectedElement(html)
            }
        }
    }

    private func wrapWithHorizontalInset(_ view: UIView, top: CGFloat, bottom: CGFloat) -> UIView {
        let holder = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        holder.addSubview(view)
        NSLayoutConstraint.activate([
            view.topAnchor.constraint(equalTo: holder.topAnchor, constant: top),
            view.leadingAnchor.constraint(equalTo: holder.leadingAnchor, constant: 8),
            view.trailingAnchor.constraint(equalTo: holder.trailingAnchor, constant: -8),
            view.bottomAnchor.constraint(equalTo: holder.bottomAnchor, constant: -bottom)
        ])
        return holder
    }

    private func setupTabBar() {
        tabBarContainer.layer.cornerRadius = 7
        tabBarContainer.layer.borderWidth = 0.8
        tabBarContainer.heightAnchor.constraint(equalToConstant: 30).isActive = true

        tabBarStack.axis = .horizontal
        tabBarStack.distribution = .fillEqually
        tabBarStack.spacing = 2
        tabBarStack.translatesAutoresizingMaskIntoConstraints = false
        tabBarContainer.addSubview(tabBarStack)

        NSLayoutConstraint.activate([
            tabBarStack.topAnchor.constraint(equalTo: tabBarContainer.topAnchor, constant: 2),
            tabBarStack.leadingAnchor.constraint(equalTo: tabBarContainer.leadingAnchor, constant: 2),
            tabBarStack.trailingAnchor.constraint(equalTo: tabBarContainer.trailingAnchor, constant: -2),
            tabBarStack.bottomAnchor.constraint(equalTo: tabBarContainer.bottomAnchor, constant: -2)
        ])

        for tab in WebViewInspectorTab.allCases {
            let btn = UIButton(type: .system)
            btn.layer.cornerRadius = 5
            btn.layer.borderWidth = 0.8
            btn.titleLabel?.font = .systemFont(ofSize: 9.0, weight: .semibold)
            btn.titleLabel?.lineBreakMode = .byTruncatingTail
            btn.titleLabel?.adjustsFontSizeToFitWidth = true
            btn.titleLabel?.minimumScaleFactor = 0.8
            btn.addAction(UIAction { [weak self] _ in
                self?.selectTab(tab, notify: true)
            }, for: .touchUpInside)
            tabButtons[tab] = btn
            tabBarStack.addArrangedSubview(btn)
        }
    }

    // MARK: - Subscriptions

    private func subscribeToInspector() {
        inspector.configPublisher
            .dropFirst()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] newConfig in
                guard let self = self else { return }
                let resolvedTheme = self.hasExplicitTheme ? self.theme : newConfig.theme
                let resolvedLoc = self.hasExplicitLocalizations ? self.localizations : newConfig.localizations
                self.updateStyle(theme: resolvedTheme, localizations: resolvedLoc)
            }
            .store(in: &cancellables)

        inspector.consoleLogsPublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] logs in
                guard let self = self else { return }
                self.consoleErrorCount = logs.reduce(0) { $0 + ($1.level == .error ? 1 : 0) }
                self.consoleTab.update(logs: logs)
                self.updateTabBarAppearance()
            }
            .store(in: &cancellables)

        inspector.networkLogsPublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] logs in
                guard let self = self else { return }
                self.networkErrorCount = logs.reduce(0) { $0 + ($1.isError ? 1 : 0) }
                self.networkTab.update(
                    logs: logs,
                    activeWebViewId: self.inspector.activeWebViewId,
                    isAutoStartEnabled: self.inspector.isNetworkAutoStartEnabled
                )
                self.updateTabBarAppearance()
            }
            .store(in: &cancellables)

        inspector.networkAutoStartPublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] autoStart in
                guard let self = self else { return }
                self.networkTab.update(
                    logs: self.inspector.getNetworkLogs(),
                    activeWebViewId: self.inspector.activeWebViewId,
                    isAutoStartEnabled: autoStart
                )
            }
            .store(in: &cancellables)

        inspector.webViewsPublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] webViews in
                guard let self = self else { return }
                self.selectorView.update(webViews: webViews)
                self.syncActiveWebViewToTabs(webViews)
            }
            .store(in: &cancellables)

        inspector.activeWebViewIdPublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                guard let self = self else { return }
                let webViews = self.inspector.getRegisteredWebViews()
                self.selectorView.update(webViews: webViews)
                self.syncActiveWebViewToTabs(webViews)
            }
            .store(in: &cancellables)

        inspector.selectedElementPublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] element in
                guard let self = self else { return }
                self.currentSelectedElement = element
                self.elementsTab.update(activeWebView: self.currentActiveWebView, selectedElement: element)
                if element != nil && self.activeTab != .elements {
                    self.selectTab(.elements, notify: true)
                }
            }
            .store(in: &cancellables)
    }

    private func syncInitialState() {
        let logs = inspector.getConsoleLogs()
        consoleErrorCount = logs.reduce(0) { $0 + ($1.level == .error ? 1 : 0) }
        consoleTab.update(logs: logs)

        let netLogs = inspector.getNetworkLogs()
        networkErrorCount = netLogs.reduce(0) { $0 + ($1.isError ? 1 : 0) }
        networkTab.update(
            logs: netLogs,
            activeWebViewId: inspector.activeWebViewId,
            isAutoStartEnabled: inspector.isNetworkAutoStartEnabled
        )

        currentSelectedElement = inspector.selectedElement
        let webViews = inspector.getRegisteredWebViews()
        selectorView.update(webViews: webViews)
        syncActiveWebViewToTabs(webViews)
        updateTabBarAppearance()
    }

    private func syncActiveWebViewToTabs(_ webViews: [WebViewInspectorInstance]) {
        let active = webViews.first(where: { $0.isActive }) ?? webViews.first
        currentActiveWebView = active
        elementsTab.update(activeWebView: active, selectedElement: currentSelectedElement)
        storageTab.setActiveWebView(active)
        infoTab.setActiveWebView(active)
        networkTab.update(
            logs: inspector.getNetworkLogs(),
            activeWebViewId: active?.id,
            isAutoStartEnabled: inspector.isNetworkAutoStartEnabled
        )
    }

    // MARK: - Public Controls

    public func selectTab(_ tab: WebViewInspectorTab, notify: Bool = true) {
        consoleTab.dismissPopups()
        elementsTab.dismissKeyboard()
        activeTab = tab
        consoleTab.isHidden = (tab != .console)
        elementsTab.isHidden = (tab != .elements)
        networkTab.isHidden = (tab != .network)
        storageTab.isHidden = (tab != .storage)
        infoTab.isHidden = (tab != .info)

        if tab == .storage {
            storageTab.reloadEntries()
        } else if tab == .info {
            infoTab.reloadPageInfo()
        }

        updateTabBarAppearance()
        if notify {
            onTabChanged?(tab)
        }
    }

    public func updateStyle(theme: WebViewInspectorTheme, localizations: WebViewInspectorLocalizations) {
        self.theme = theme
        self.localizations = localizations
        applyTheme()
        selectorView.updateStyle(theme: theme, localizations: localizations)
        consoleTab.updateStyle(theme: theme, localizations: localizations)
        elementsTab.updateStyle(theme: theme, localizations: localizations)
        networkTab.updateStyle(theme: theme, localizations: localizations)
        storageTab.updateStyle(theme: theme, localizations: localizations)
        infoTab.updateStyle(theme: theme, localizations: localizations)
        updateTabBarAppearance()
    }

    public func dismissPopups() {
        consoleTab.dismissPopups()
        elementsTab.dismissKeyboard()
        endEditing(true)
    }

    // MARK: - Styling

    private func applyTheme() {
        backgroundColor = theme.surface
        tabBarContainer.backgroundColor = theme.surfaceSubtle
        tabBarContainer.layer.borderColor = theme.border.cgColor
    }

    private func updateTabBarAppearance() {
        let items: [(WebViewInspectorTab, String, Int)] = [
            (.console, localizations.tabConsole, consoleErrorCount),
            (.elements, localizations.tabElements, 0),
            (.network, localizations.tabNetwork, networkErrorCount),
            (.storage, localizations.tabStorage, 0),
            (.info, localizations.tabInfo, 0)
        ]

        for (tab, title, badge) in items {
            guard let btn = tabButtons[tab] else { continue }
            let isSelected = (tab == activeTab)
            let displayTitle: String
            if badge > 0 {
                let badgeStr = badge > 99 ? "99+" : "\(badge)"
                displayTitle = "\(title) (\(badgeStr))"
            } else {
                displayTitle = title
            }
            btn.setTitle(displayTitle, for: .normal)
            btn.backgroundColor = isSelected ? theme.surfaceElevated : .clear
            btn.layer.borderColor = isSelected ? theme.accent.withAlphaComponent(0.45).cgColor : UIColor.clear.cgColor
            btn.setTitleColor(
                badge > 0 && !isSelected ? theme.errorColor : (isSelected ? theme.textPrimary : theme.textSecondary),
                for: .normal
            )
        }
    }
}
#endif
