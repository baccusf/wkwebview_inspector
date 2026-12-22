//
//  WebViewInspectorViewController.swift
//  WebViewInspector
//
//  Floating overlay controller hosting HeaderView + WebViewInspectorPanelView,
//  PickBannerView for Element Pick Mode, minimal pill mode, reactive config updates,
//  and safe-area clamping.
//

#if canImport(UIKit)
import Combine
import UIKit

/// Main overlay view controller for WebView Inspector.
public final class WebViewInspectorViewController: UIViewController {

    // MARK: - Properties

    private let inspector: WebViewInspectorProtocol
    private var theme: WebViewInspectorTheme
    private var localizations: WebViewInspectorLocalizations
    private var cancellables: Set<AnyCancellable> = []

    private var currentSizeMode: WebViewInspectorSizeMode = .medium
    private var lastNonMinimalSizeMode: WebViewInspectorSizeMode = .medium
    private var lastNonMaximizedOrigin: CGPoint?
    private var hasPositionedInitially = false

    private var consoleErrorCount = 0
    private var networkErrorCount = 0
    private var hasActiveWebViews = false
    private var isElementPickerActive = false

    // Containers
    private let cardContainer = UIView()
    private let headerView: WebViewInspectorHeaderView
    private let panelView: WebViewInspectorPanelView
    private let minimalView: WebViewInspectorMinimalView
    private let pickBannerView: WebViewInspectorPickBannerView

    // Drag state (strictly bound to headerView or minimalView)
    private var dragStartCenter: CGPoint = .zero

    /// The currently visible interactive overlay shell used by `WebViewInspectorOverlayWindow.hitTest`.
    var interactiveContainerView: UIView? {
        if isElementPickerActive {
            return pickBannerView
        }
        return currentSizeMode == .minimal ? minimalView : cardContainer
    }

    // MARK: - Init

    public init(inspector: WebViewInspectorProtocol) {
        self.inspector = inspector
        self.theme = inspector.config.theme
        self.localizations = inspector.config.localizations
        self.headerView = WebViewInspectorHeaderView(theme: theme, localizations: localizations)
        self.panelView = WebViewInspectorPanelView(
            inspector: inspector,
            theme: nil,
            localizations: nil
        )
        self.minimalView = WebViewInspectorMinimalView(theme: theme)
        self.pickBannerView = WebViewInspectorPickBannerView(theme: theme, localizations: localizations)
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Lifecycle

    public override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
        setupCardContainer()
        setupMinimalView()
        setupPickBannerView()
        bindHeaderActions()
        setupDragGestures()
        subscribeToInspector()
    }

    public override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        if !hasPositionedInitially && view.bounds.width > 0 && view.bounds.height > 0 {
            hasPositionedInitially = true
            layoutForCurrentMode(animated: false)
        } else if isElementPickerActive {
            layoutPickBanner()
        }
    }

    // MARK: - Setup

    private func setupCardContainer() {
        applyCardTheme()
        view.addSubview(cardContainer)

        let innerClip = UIView()
        innerClip.tag = 9801
        innerClip.layer.cornerRadius = theme.borderRadius
        innerClip.clipsToBounds = true
        innerClip.translatesAutoresizingMaskIntoConstraints = false
        cardContainer.addSubview(innerClip)

        headerView.translatesAutoresizingMaskIntoConstraints = false
        panelView.translatesAutoresizingMaskIntoConstraints = false
        innerClip.addSubview(headerView)
        innerClip.addSubview(panelView)

        NSLayoutConstraint.activate([
            innerClip.topAnchor.constraint(equalTo: cardContainer.topAnchor),
            innerClip.leadingAnchor.constraint(equalTo: cardContainer.leadingAnchor),
            innerClip.trailingAnchor.constraint(equalTo: cardContainer.trailingAnchor),
            innerClip.bottomAnchor.constraint(equalTo: cardContainer.bottomAnchor),

            headerView.topAnchor.constraint(equalTo: innerClip.topAnchor),
            headerView.leadingAnchor.constraint(equalTo: innerClip.leadingAnchor),
            headerView.trailingAnchor.constraint(equalTo: innerClip.trailingAnchor),

            panelView.topAnchor.constraint(equalTo: headerView.bottomAnchor),
            panelView.leadingAnchor.constraint(equalTo: innerClip.leadingAnchor),
            panelView.trailingAnchor.constraint(equalTo: innerClip.trailingAnchor),
            panelView.bottomAnchor.constraint(equalTo: innerClip.bottomAnchor)
        ])
    }

    private func setupMinimalView() {
        minimalView.isHidden = true
        minimalView.onRestore = { [weak self] in
            guard let self = self else { return }
            self.updateSizeMode(self.lastNonMinimalSizeMode)
        }
        view.addSubview(minimalView)
    }

    private func setupPickBannerView() {
        pickBannerView.isHidden = true
        pickBannerView.onCancelTapped = { [weak self] in
            Task { [weak self] in
                await self?.inspector.stopElementPicker(clearHighlight: true)
            }
        }
        view.addSubview(pickBannerView)
    }

    private func bindHeaderActions() {
        headerView.onInspectElementTapped = { [weak self] in
            guard let self = self else { return }
            self.panelView.dismissPopups()
            Task { [weak self] in
                await self?.inspector.startElementPicker(webViewId: nil)
            }
        }
        headerView.onMinimalTapped = { [weak self] in
            self?.updateSizeMode(.minimal)
        }
        headerView.onMediumTapped = { [weak self] in
            self?.updateSizeMode(.medium)
        }
        headerView.onMaximizeTapped = { [weak self] in
            self?.updateSizeMode(.maximized)
        }
        headerView.onCloseTapped = { [weak self] in
            self?.inspector.hide()
        }
    }

    /// Header-only & minimal-pill-only pan gestures eliminate GestureArena contention
    /// with vertical UITableView / UIScrollView scrolling inside DevTools tabs.
    private func setupDragGestures() {
        let headerPan = UIPanGestureRecognizer(target: self, action: #selector(handleHeaderPan(_:)))
        headerPan.delegate = self
        headerView.addGestureRecognizer(headerPan)

        let minimalPan = UIPanGestureRecognizer(target: self, action: #selector(handleMinimalPan(_:)))
        minimalView.addGestureRecognizer(minimalPan)
    }

    private func subscribeToInspector() {
        consoleErrorCount = inspector.getConsoleLogs().reduce(0) { $0 + ($1.level == .error ? 1 : 0) }
        networkErrorCount = inspector.getNetworkLogs().reduce(0) { $0 + ($1.isError ? 1 : 0) }
        hasActiveWebViews = !inspector.getRegisteredWebViews().isEmpty
        isElementPickerActive = inspector.isElementPickerActive
        headerView.updateInspectElementState(enabled: hasActiveWebViews, isActive: isElementPickerActive)
        refreshMinimalPill()

        inspector.configPublisher
            .dropFirst()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] newConfig in
                self?.applyConfig(newConfig)
            }
            .store(in: &cancellables)

        inspector.consoleLogsPublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] logs in
                guard let self = self else { return }
                self.consoleErrorCount = logs.reduce(0) { $0 + ($1.level == .error ? 1 : 0) }
                self.refreshMinimalPill()
            }
            .store(in: &cancellables)

        inspector.networkLogsPublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] logs in
                guard let self = self else { return }
                self.networkErrorCount = logs.reduce(0) { $0 + ($1.isError ? 1 : 0) }
                self.refreshMinimalPill()
            }
            .store(in: &cancellables)

        inspector.webViewsPublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] webViews in
                guard let self = self else { return }
                self.hasActiveWebViews = !webViews.isEmpty
                self.headerView.updateInspectElementState(
                    enabled: self.hasActiveWebViews,
                    isActive: self.isElementPickerActive
                )
                self.refreshMinimalPill()
            }
            .store(in: &cancellables)

        inspector.isElementPickerActivePublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] active in
                guard let self = self else { return }
                let wasActive = self.isElementPickerActive
                self.isElementPickerActive = active
                self.headerView.updateInspectElementState(enabled: self.hasActiveWebViews, isActive: active)

                if wasActive && !active && self.inspector.selectedElement != nil {
                    if self.currentSizeMode == .minimal {
                        self.currentSizeMode = self.lastNonMinimalSizeMode
                        self.headerView.updateSizeMode(self.currentSizeMode)
                    }
                    self.panelView.selectTab(.elements, notify: true)
                }

                self.layoutForCurrentMode(animated: true)
            }
            .store(in: &cancellables)
    }

    private func applyConfig(_ config: WebViewInspectorConfig) {
        self.theme = config.theme
        self.localizations = config.localizations
        applyCardTheme()
        headerView.updateStyle(theme: theme, localizations: localizations)
        pickBannerView.applyStyle(theme: theme, localizations: localizations)
        refreshMinimalPill()
    }

    private func applyCardTheme() {
        cardContainer.backgroundColor = theme.surface.withAlphaComponent(theme.opacity)
        cardContainer.layer.cornerRadius = theme.borderRadius
        cardContainer.layer.borderWidth = 1
        cardContainer.layer.borderColor = theme.border.cgColor
        cardContainer.layer.shadowColor = UIColor.black.cgColor
        cardContainer.layer.shadowOpacity = 0.35
        cardContainer.layer.shadowRadius = 14
        cardContainer.layer.shadowOffset = CGSize(width: 0, height: 6)
        cardContainer.viewWithTag(9801)?.layer.cornerRadius = theme.borderRadius
    }

    private func refreshMinimalPill() {
        let totalErrors = consoleErrorCount + networkErrorCount
        minimalView.update(hasActiveWebViews: hasActiveWebViews, errorCount: totalErrors, theme: theme)
        if !isElementPickerActive && currentSizeMode == .minimal {
            let pillWidth: CGFloat = totalErrors > 0 ? 74 : 46
            minimalView.bounds.size = CGSize(width: pillWidth, height: 38)
            minimalView.center = clampedCenter(minimalView.center, size: minimalView.bounds.size)
        }
    }

    // MARK: - Public Updates (Backward Compatibility)

    public func updateConsoleLogs() {}
    public func updateWebViewSelector() {}

    // MARK: - Size Mode Management

    public func updateSizeMode(_ mode: WebViewInspectorSizeMode) {
        let previous = currentSizeMode
        if mode == .minimal {
            if previous != .minimal {
                lastNonMinimalSizeMode = previous
            }
            panelView.dismissPopups()
        } else {
            lastNonMinimalSizeMode = mode
        }

        if previous == .medium {
            lastNonMaximizedOrigin = cardContainer.frame.origin
        }

        currentSizeMode = mode
        headerView.updateSizeMode(mode)
        layoutForCurrentMode(animated: true)
    }

    private func safeAreaBounds() -> CGRect {
        let insets = view.window?.safeAreaInsets ?? view.safeAreaInsets
        let bounds = view.bounds
        return CGRect(
            x: insets.left,
            y: insets.top,
            width: max(0, bounds.width - insets.left - insets.right),
            height: max(0, bounds.height - insets.top - insets.bottom)
        )
    }

    private func layoutPickBanner() {
        let safe = safeAreaBounds()
        let horizontalInset: CGFloat = 12
        let width = min(420, max(240, safe.width - horizontalInset * 2))
        let height: CGFloat = 42
        let x = safe.minX + (safe.width - width) / 2.0
        let y = safe.minY + 8
        pickBannerView.frame = CGRect(x: x, y: y, width: width, height: height)
    }

    private func layoutForCurrentMode(animated: Bool) {
        let safe = safeAreaBounds()
        let padding: CGFloat = 10

        let applyLayout: () -> Void = {
            if self.isElementPickerActive {
                self.layoutPickBanner()
                self.pickBannerView.isHidden = false
                self.cardContainer.isHidden = true
                self.minimalView.isHidden = true
                return
            }

            self.pickBannerView.isHidden = true

            switch self.currentSizeMode {
            case .minimal:
                let totalErrors = self.consoleErrorCount + self.networkErrorCount
                let pillSize = CGSize(width: totalErrors > 0 ? 74 : 46, height: 38)
                let origin = self.lastNonMaximizedOrigin ?? CGPoint(
                    x: safe.maxX - pillSize.width - padding,
                    y: safe.minY + padding
                )
                let clamped = self.clampedOrigin(origin, size: pillSize, in: safe)
                self.minimalView.frame = CGRect(origin: clamped, size: pillSize)
                self.minimalView.isHidden = false
                self.cardContainer.isHidden = true

            case .medium:
                let width = min(WebViewInspectorConstants.defaultWidgetWidth, max(260, safe.width - padding * 2))
                let height = min(460, max(280, safe.height - padding * 2))
                let size = CGSize(width: width, height: height)
                let defaultOrigin = CGPoint(x: safe.maxX - width - padding, y: safe.minY + padding)
                let origin = self.clampedOrigin(self.lastNonMaximizedOrigin ?? defaultOrigin, size: size, in: safe)
                self.cardContainer.frame = CGRect(origin: origin, size: size)
                self.cardContainer.isHidden = false
                self.minimalView.isHidden = true
                self.cardContainer.layoutIfNeeded()

            case .maximized:
                let maxFrame = safe.insetBy(dx: 4, dy: 4)
                self.cardContainer.frame = maxFrame
                self.cardContainer.isHidden = false
                self.minimalView.isHidden = true
                self.cardContainer.layoutIfNeeded()
            }
        }

        if animated {
            UIView.animate(withDuration: 0.25, delay: 0, options: [.curveEaseInOut], animations: applyLayout)
        } else {
            applyLayout()
        }
    }

    // MARK: - Dragging

    @objc private func handleHeaderPan(_ gesture: UIPanGestureRecognizer) {
        guard !isElementPickerActive && currentSizeMode == .medium else { return }
        handlePan(gesture, target: cardContainer, snapToEdge: false)
    }

    @objc private func handleMinimalPan(_ gesture: UIPanGestureRecognizer) {
        guard !isElementPickerActive && currentSizeMode == .minimal else { return }
        handlePan(gesture, target: minimalView, snapToEdge: true)
    }

    private func handlePan(_ gesture: UIPanGestureRecognizer, target: UIView, snapToEdge: Bool) {
        let translation = gesture.translation(in: view)
        switch gesture.state {
        case .began:
            dragStartCenter = target.center
            panelView.dismissPopups()
        case .changed:
            let next = CGPoint(x: dragStartCenter.x + translation.x, y: dragStartCenter.y + translation.y)
            target.center = clampedCenter(next, size: target.bounds.size)
            lastNonMaximizedOrigin = target.frame.origin
        case .ended, .cancelled:
            if snapToEdge {
                let safe = safeAreaBounds()
                let halfW = target.bounds.width / 2.0
                let leftX = safe.minX + 8 + halfW
                let rightX = max(leftX, safe.maxX - 8 - halfW)
                let snapX = target.center.x < view.bounds.width / 2.0 ? leftX : rightX
                let snapped = clampedCenter(CGPoint(x: snapX, y: target.center.y), size: target.bounds.size)
                UIView.animate(withDuration: 0.25, delay: 0, usingSpringWithDamping: 0.82, initialSpringVelocity: 0.2) {
                    target.center = snapped
                }
                lastNonMaximizedOrigin = target.frame.origin
            }
        default:
            break
        }
    }

    private func clampedOrigin(_ origin: CGPoint, size: CGSize, in safe: CGRect) -> CGPoint {
        let maxX = max(safe.minX, safe.maxX - size.width)
        let maxY = max(safe.minY, safe.maxY - size.height)
        return CGPoint(
            x: min(max(origin.x, safe.minX), maxX),
            y: min(max(origin.y, safe.minY), maxY)
        )
    }

    private func clampedCenter(_ center: CGPoint, size: CGSize) -> CGPoint {
        let safe = safeAreaBounds()
        let halfW = size.width / 2.0
        let halfH = size.height / 2.0
        let minX = safe.minX + halfW
        let maxX = max(minX, safe.maxX - halfW)
        let minY = safe.minY + halfH
        let maxY = max(minY, safe.maxY - halfH)
        return CGPoint(
            x: min(max(center.x, minX), maxX),
            y: min(max(center.y, minY), maxY)
        )
    }
}

// MARK: - UIGestureRecognizerDelegate

extension WebViewInspectorViewController: UIGestureRecognizerDelegate {
    public func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        var current = touch.view
        while let v = current {
            if v is UIControl { return false }
            current = v.superview
        }
        return true
    }
}
#endif
