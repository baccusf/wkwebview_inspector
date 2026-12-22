//
//  WebViewInspectorFloatingButton.swift
//  WebViewInspector
//
//  Draggable, edge-snapping floating debug button overlay with combined
//  console + network error badge.
//

#if canImport(UIKit)
import Combine
import UIKit

/// Initial corner alignment for `WebViewInspectorFloatingButton`.
public enum WebViewInspectorFloatingAlignment: Sendable {
    case topLeft
    case topRight
    case bottomLeft
    case bottomRight
}

/// Draggable, edge-snapping floating debug button overlay that toggles the inspector.
public final class WebViewInspectorFloatingButtonWindow: UIWindow {

    private let buttonSize: CGFloat = 46.0
    private let edgeMargin: CGFloat = 12.0

    private let inspector: WebViewInspectorProtocol
    private let hasExplicitTheme: Bool
    private var theme: WebViewInspectorTheme
    private let onPressed: () -> Void
    private let initialAlignment: WebViewInspectorFloatingAlignment
    private var cancellables: Set<AnyCancellable> = []

    private var consoleErrors: Int = 0
    private var networkErrors: Int = 0

    private let buttonContainer = UIView()
    private let iconView = UIImageView()
    private let badgeLabel = UILabel()
    private var panStartCenter: CGPoint = .zero
    private var hasPositionedInitially = false

    public init(
        inspector: WebViewInspectorProtocol = WebViewInspector.instance,
        theme: WebViewInspectorTheme? = nil,
        initialAlignment: WebViewInspectorFloatingAlignment = .bottomRight,
        onPressed: @escaping () -> Void = { WebViewInspector.toggle() }
    ) {
        self.inspector = inspector
        self.hasExplicitTheme = (theme != nil)
        self.theme = theme ?? inspector.config.theme
        self.initialAlignment = initialAlignment
        self.onPressed = onPressed

        let scene = WebViewInspectorOverlayWindow.activeWindowScene()
        if let scene = scene {
            super.init(windowScene: scene)
        } else {
            super.init(frame: UIScreen.main.bounds)
        }

        setupWindow()
        setupButton()
        subscribeToErrors()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupWindow() {
        windowLevel = .alert + 2
        backgroundColor = .clear
        let rootVC = UIViewController()
        rootVC.view.backgroundColor = .clear
        rootViewController = rootVC
    }

    private func setupButton() {
        guard let rootView = rootViewController?.view else { return }

        buttonContainer.frame = CGRect(x: 0, y: 0, width: buttonSize, height: buttonSize)
        buttonContainer.layer.cornerRadius = buttonSize / 2.0
        buttonContainer.layer.borderWidth = 1.2
        buttonContainer.layer.shadowColor = UIColor.black.cgColor
        buttonContainer.layer.shadowOpacity = 0.32
        buttonContainer.layer.shadowRadius = 8
        buttonContainer.layer.shadowOffset = CGSize(width: 0, height: 3)
        rootView.addSubview(buttonContainer)

        iconView.image = UIImage(
            systemName: "ladybug.fill",
            withConfiguration: UIImage.SymbolConfiguration(pointSize: 18, weight: .semibold)
        )
        iconView.contentMode = .scaleAspectFit
        iconView.translatesAutoresizingMaskIntoConstraints = false
        buttonContainer.addSubview(iconView)

        NSLayoutConstraint.activate([
            iconView.centerXAnchor.constraint(equalTo: buttonContainer.centerXAnchor),
            iconView.centerYAnchor.constraint(equalTo: buttonContainer.centerYAnchor)
        ])

        badgeLabel.font = .monospacedSystemFont(ofSize: 9, weight: .bold)
        badgeLabel.textColor = .white
        badgeLabel.textAlignment = .center
        badgeLabel.layer.cornerRadius = 8
        badgeLabel.clipsToBounds = true
        badgeLabel.isHidden = true
        badgeLabel.translatesAutoresizingMaskIntoConstraints = false
        buttonContainer.addSubview(badgeLabel)

        NSLayoutConstraint.activate([
            badgeLabel.topAnchor.constraint(equalTo: buttonContainer.topAnchor, constant: -4),
            badgeLabel.trailingAnchor.constraint(equalTo: buttonContainer.trailingAnchor, constant: 4),
            badgeLabel.heightAnchor.constraint(equalToConstant: 16),
            badgeLabel.widthAnchor.constraint(greaterThanOrEqualToConstant: 16)
        ])

        let tap = UITapGestureRecognizer(target: self, action: #selector(handleTap))
        buttonContainer.addGestureRecognizer(tap)

        let pan = UIPanGestureRecognizer(target: self, action: #selector(handlePan(_:)))
        buttonContainer.addGestureRecognizer(pan)

        applyTheme()
    }

    private func subscribeToErrors() {
        consoleErrors = inspector.getConsoleLogs().reduce(0) { $0 + ($1.level == .error ? 1 : 0) }
        networkErrors = inspector.getNetworkLogs().reduce(0) { $0 + ($1.isError ? 1 : 0) }
        updateBadge()

        inspector.consoleLogsPublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] logs in
                guard let self = self else { return }
                self.consoleErrors = logs.reduce(0) { $0 + ($1.level == .error ? 1 : 0) }
                self.updateBadge()
            }
            .store(in: &cancellables)

        inspector.networkLogsPublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] logs in
                guard let self = self else { return }
                self.networkErrors = logs.reduce(0) { $0 + ($1.isError ? 1 : 0) }
                self.updateBadge()
            }
            .store(in: &cancellables)

        inspector.configPublisher
            .dropFirst()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] newConfig in
                guard let self = self, !self.hasExplicitTheme else { return }
                self.theme = newConfig.theme
                self.applyTheme()
            }
            .store(in: &cancellables)
    }

    public func showButton() {
        if windowScene == nil, let scene = WebViewInspectorOverlayWindow.activeWindowScene() {
            windowScene = scene
        }
        isHidden = false
        if !hasPositionedInitially {
            hasPositionedInitially = true
            positionInitially()
        }
    }

    public func hideButton() {
        isHidden = true
    }

    private func positionInitially() {
        let safe = safeAreaInsets
        let bounds = self.bounds
        let half = buttonSize / 2.0
        let minX = safe.left + edgeMargin + half
        let maxX = max(minX, bounds.width - safe.right - edgeMargin - half)
        let minY = safe.top + edgeMargin + half
        let maxY = max(minY, bounds.height - safe.bottom - edgeMargin - half)

        let center: CGPoint
        switch initialAlignment {
        case .topLeft: center = CGPoint(x: minX, y: minY)
        case .topRight: center = CGPoint(x: maxX, y: minY)
        case .bottomLeft: center = CGPoint(x: minX, y: maxY)
        case .bottomRight: center = CGPoint(x: maxX, y: maxY)
        }
        buttonContainer.center = center
    }

    private func applyTheme() {
        buttonContainer.backgroundColor = theme.surfaceElevated.withAlphaComponent(theme.opacity)
        iconView.tintColor = theme.accent
        badgeLabel.backgroundColor = theme.errorColor
        updateBadge()
    }

    private func updateBadge() {
        let total = consoleErrors + networkErrors
        buttonContainer.layer.borderColor = (total > 0 ? theme.errorColor : theme.border).cgColor
        if total > 0 {
            badgeLabel.text = total > 99 ? " 99+ " : " \(total) "
            badgeLabel.isHidden = false
        } else {
            badgeLabel.isHidden = true
        }
    }

    @objc private func handleTap() {
        onPressed()
    }

    @objc private func handlePan(_ gesture: UIPanGestureRecognizer) {
        let translation = gesture.translation(in: self)
        switch gesture.state {
        case .began:
            panStartCenter = buttonContainer.center
        case .changed:
            let target = CGPoint(x: panStartCenter.x + translation.x, y: panStartCenter.y + translation.y)
            buttonContainer.center = clampedCenter(target)
        case .ended, .cancelled:
            let snapped = snappedCenter(from: buttonContainer.center)
            UIView.animate(
                withDuration: 0.25,
                delay: 0,
                usingSpringWithDamping: 0.8,
                initialSpringVelocity: 0.2
            ) {
                self.buttonContainer.center = snapped
            }
        default:
            break
        }
    }

    private func clampedCenter(_ raw: CGPoint) -> CGPoint {
        let safe = safeAreaInsets
        let half = buttonSize / 2.0
        let minX = safe.left + edgeMargin + half
        let maxX = max(minX, bounds.width - safe.right - edgeMargin - half)
        let minY = safe.top + edgeMargin + half
        let maxY = max(minY, bounds.height - safe.bottom - edgeMargin - half)
        return CGPoint(
            x: min(max(raw.x, minX), maxX),
            y: min(max(raw.y, minY), maxY)
        )
    }

    private func snappedCenter(from current: CGPoint) -> CGPoint {
        let safe = safeAreaInsets
        let half = buttonSize / 2.0
        let minX = safe.left + edgeMargin + half
        let maxX = max(minX, bounds.width - safe.right - edgeMargin - half)
        let targetX = current.x < bounds.width / 2.0 ? minX : maxX
        return clampedCenter(CGPoint(x: targetX, y: current.y))
    }

    // Pass through all touches outside the floating button
    public override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        let pt = convert(point, to: buttonContainer)
        if buttonContainer.bounds.insetBy(dx: -6, dy: -6).contains(pt) {
            return super.hitTest(point, with: event)
        }
        return nil
    }
}
#endif
