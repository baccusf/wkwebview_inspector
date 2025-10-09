//
//  WebViewInspectorViewController.swift
//  WebViewInspector
//
//  Main view controller for inspector interface
//

#if canImport(UIKit)
import UIKit

/// Main view controller for WebView Inspector
public class WebViewInspectorViewController: UIViewController {

    // MARK: - Properties

    private weak var inspector: WebViewInspectorImpl?
    private var inspectorView: WebViewInspectorView?

    private var currentSize: CGSize = CGSize(
        width: WebViewInspectorConstants.defaultWidgetWidth,
        height: WebViewInspectorConstants.defaultWidgetHeight
    )
    private var currentSizeMode: WebViewInspectorSizeMode = .medium
    private var lastNonMinimalSizeMode: WebViewInspectorSizeMode = .medium
    private var lastNonMaximizedOrigin: CGPoint?

    // Dragging properties
    private var panGestureRecognizer: UIPanGestureRecognizer?
    private var initialTouchPoint: CGPoint = .zero

    // Size constraints
    private var widthConstraint: NSLayoutConstraint?
    private var heightConstraint: NSLayoutConstraint?

    // MARK: - Initialization

    public init(inspector: WebViewInspectorImpl) {
        self.inspector = inspector
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Lifecycle

    public override func viewDidLoad() {
        super.viewDidLoad()
        setupView()
        setupGestures()
        setupConstraints()
    }

    public override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        positionInitially()
    }

    // MARK: - Setup

    private func setupView() {
        guard let inspector = inspector else { return }

        // Create inspector view
        let inspectorView = WebViewInspectorView(inspector: inspector)
        inspectorView.delegate = self
        inspectorView.translatesAutoresizingMaskIntoConstraints = false
        self.inspectorView = inspectorView

        view.addSubview(inspectorView)

        // Set initial properties
        view.backgroundColor = UIColor.clear
        view.layer.cornerRadius = 8
        view.clipsToBounds = true
    }

    private func setupGestures() {
        // Pan gesture for dragging
        let panGesture = UIPanGestureRecognizer(target: self, action: #selector(handlePanGesture(_:)))
        panGesture.delegate = self
        view.addGestureRecognizer(panGesture)
        panGestureRecognizer = panGesture
    }

    private func setupConstraints() {
        guard let inspectorView = inspectorView else { return }

        // Create width and height constraints for the main view
        let widthConstraint = view.widthAnchor.constraint(equalToConstant: currentSize.width)
        let heightConstraint = view.heightAnchor.constraint(equalToConstant: currentSize.height)

        // Set very high priority to prevent conflicts
        widthConstraint.priority = UILayoutPriority(999)
        heightConstraint.priority = UILayoutPriority(999)

        NSLayoutConstraint.activate([
            widthConstraint,
            heightConstraint,

            // Inspector view fills the container
            inspectorView.topAnchor.constraint(equalTo: view.topAnchor),
            inspectorView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            inspectorView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            inspectorView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        // Store constraints for later updates
        self.widthConstraint = widthConstraint
        self.heightConstraint = heightConstraint
    }

    private func positionInitially() {
        // Position in top-right corner with padding
        let screenBounds = UIScreen.main.bounds
        let padding: CGFloat = 20

        let x = screenBounds.width - currentSize.width - padding
        let y = padding + (view.safeAreaInsets.top > 0 ? view.safeAreaInsets.top : 20)

        view.frame = CGRect(x: x, y: y, width: currentSize.width, height: currentSize.height)
    }

    // MARK: - Public Methods

    /// Update console logs display
    public func updateConsoleLogs() {
        inspectorView?.updateConsoleLogs()
    }

    public func updateWebViewSelector() {
        inspectorView?.updateWebViewSelector()
    }

    // MARK: - Gesture Handling

    @objc private func handlePanGesture(_ gesture: UIPanGestureRecognizer) {
        let translation = gesture.translation(in: view.superview)

        switch gesture.state {
        case .began:
            initialTouchPoint = view.center

        case .changed:
            let newCenter = CGPoint(
                x: initialTouchPoint.x + translation.x,
                y: initialTouchPoint.y + translation.y
            )
            view.center = constrainToScreenBounds(newCenter)

        case .ended, .cancelled:
            // Only snap to edges for medium and maximized modes
            if currentSizeMode != .minimal {
                snapToNearestEdge()
            }

        default:
            break
        }
    }

    private func constrainToScreenBounds(_ center: CGPoint) -> CGPoint {
        let screenBounds = UIScreen.main.bounds
        let halfWidth = view.frame.width / 2
        let halfHeight = view.frame.height / 2

        let padding: CGFloat = 10
        let safeInsets = view.window?.safeAreaInsets ?? view.safeAreaInsets

        let topInset: CGFloat = (currentSizeMode == .maximized) ? safeInsets.top : max(safeInsets.top, padding)
        let bottomInset: CGFloat = (currentSizeMode == .maximized) ? safeInsets.bottom : max(safeInsets.bottom, padding)
        let leftInset: CGFloat = (currentSizeMode == .maximized) ? safeInsets.left : 0
        let rightInset: CGFloat = (currentSizeMode == .maximized) ? safeInsets.right : 0

        let minX = halfWidth + leftInset
        let maxX = screenBounds.width - halfWidth - rightInset

        // For minimal mode, don't enforce additional topInset padding
        let minY: CGFloat
        if currentSizeMode == .minimal {
            minY = halfHeight  // Just ensure it doesn't go above screen top
        } else {
            minY = halfHeight + topInset
        }
        let maxY = screenBounds.height - halfHeight - bottomInset

        return CGPoint(
            x: min(max(center.x, minX), maxX),
            y: min(max(center.y, minY), maxY)
        )
    }

    private func snapToNearestEdge() {
        let screenBounds = UIScreen.main.bounds

        if currentSizeMode == .maximized {
            let safeInsets = view.window?.safeAreaInsets ?? view.safeAreaInsets
            let safeAreaFrame = CGRect(
                x: safeInsets.left,
                y: safeInsets.top,
                width: screenBounds.width - safeInsets.left - safeInsets.right,
                height: screenBounds.height - safeInsets.top - safeInsets.bottom
            )

            UIView.animate(withDuration: 0.3, delay: 0, usingSpringWithDamping: 0.8, initialSpringVelocity: 0, options: .curveEaseInOut) {
                self.view.center = CGPoint(x: safeAreaFrame.midX, y: safeAreaFrame.midY)
            }
            return
        }

        let currentCenter = view.center

        // Determine if closer to left or right edge
        let distanceToLeft = currentCenter.x
        let distanceToRight = screenBounds.width - currentCenter.x

        let targetX: CGFloat
        if distanceToLeft < distanceToRight {
            targetX = view.frame.width / 2 + 10 // Snap to left with padding
        } else {
            targetX = screenBounds.width - view.frame.width / 2 - 10 // Snap to right with padding
        }

        UIView.animate(withDuration: 0.3, delay: 0, usingSpringWithDamping: 0.8, initialSpringVelocity: 0, options: .curveEaseInOut) {
            self.view.center = CGPoint(x: targetX, y: currentCenter.y)
        }
    }

    // MARK: - Size Management

    private func updateSize(to sizeMode: WebViewInspectorSizeMode) {
        let previousMode = currentSizeMode
        let previousFrame = view.frame

        if sizeMode == .minimal {
            if previousMode != .minimal {
                lastNonMinimalSizeMode = previousMode
            }
        } else {
            lastNonMinimalSizeMode = sizeMode
        }

        currentSizeMode = sizeMode

        let screenBounds = UIScreen.main.bounds
        let safeInsets = view.window?.safeAreaInsets ?? view.safeAreaInsets
        let safeAreaFrame = CGRect(
            x: safeInsets.left,
            y: safeInsets.top,
            width: screenBounds.width - safeInsets.left - safeInsets.right,
            height: screenBounds.height - safeInsets.top - safeInsets.bottom
        )
        let maximizedSize = CGSize(
            width: max(safeAreaFrame.width, 0),
            height: max(safeAreaFrame.height, 0)
        )

        let newSize = sizeMode.getSize(maximizedSize: maximizedSize, screenWidth: screenBounds.width)
        currentSize = newSize

        let previousOrigin = previousFrame.origin

        if previousMode != .maximized {
            lastNonMaximizedOrigin = previousOrigin
        }

        // Update size constraints
        widthConstraint?.constant = newSize.width
        heightConstraint?.constant = newSize.height

        let shouldDeferContentUpdate = sizeMode != .minimal

        if !shouldDeferContentUpdate {
            inspectorView?.updateForSizeMode(sizeMode)
        }

        // Animate size change using constraints
        let targetOrigin: CGPoint = {
            if sizeMode == .maximized {
                return safeAreaFrame.origin
            }

            if previousMode == .maximized {
                return previousFrame.origin
            }

            if let stored = lastNonMaximizedOrigin {
                return stored
            }

            return previousOrigin
        }()

        let clampedOrigin: CGPoint = {
            var origin = targetOrigin
            let minX = safeAreaFrame.minX
            let maxX = safeAreaFrame.maxX - newSize.width
            let minY = safeAreaFrame.minY
            let maxY = safeAreaFrame.maxY - newSize.height

            if maxX >= minX {
                origin.x = max(minX, min(origin.x, maxX))
            } else {
                origin.x = safeAreaFrame.minX
            }

            if maxY >= minY {
                origin.y = max(minY, min(origin.y, maxY))
            } else {
                origin.y = safeAreaFrame.minY
            }

            return origin
        }()

        if sizeMode != .maximized {
            lastNonMaximizedOrigin = clampedOrigin
        }

        UIView.animate(withDuration: WebViewInspectorConstants.animationDuration, animations: {
            let newFrame = CGRect(origin: clampedOrigin, size: newSize)
            self.view.frame = newFrame

            self.view.layoutIfNeeded()
        }, completion: { _ in
            if shouldDeferContentUpdate {
                self.inspectorView?.updateForSizeMode(sizeMode)
            }
        })
    }
}

// MARK: - WebViewInspectorView Delegate

extension WebViewInspectorViewController: WebViewInspectorViewDelegate {

    func inspectorViewDidRequestSizeChange(_ sizeMode: WebViewInspectorSizeMode) {
        updateSize(to: sizeMode)
    }

    func inspectorViewDidRequestRestoreFromMinimal() {
        updateSize(to: lastNonMinimalSizeMode)
    }

    func inspectorViewDidRequestClose() {
        inspector?.hide()
    }
}

// MARK: - WebViewInspectorView Delegate Protocol

protocol WebViewInspectorViewDelegate: AnyObject {
    func inspectorViewDidRequestSizeChange(_ sizeMode: WebViewInspectorSizeMode)
    func inspectorViewDidRequestRestoreFromMinimal()
    func inspectorViewDidRequestClose()
}

// MARK: - UIGestureRecognizer Delegate

extension WebViewInspectorViewController: UIGestureRecognizerDelegate {

    public func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        // Get touch location in the view controller's view
        let touchLocation = touch.location(in: view)

        // Check if touch is within the actual inspector view bounds
        guard let inspectorView = inspectorView else { return false }
        let inspectorFrame = inspectorView.frame

        // Only allow pan gesture if touch is within the inspector content area
        if !inspectorFrame.contains(touchLocation) {
            return false
        }

        // Allow button touches to work by preventing pan gesture on buttons
        if let touchedView = touch.view {
            var currentView: UIView? = touchedView
            while let view = currentView {
                if inspectorView.isDragHandleView(view) {
                    return true
                }

                if view is UIButton {
                    return false
                }

                currentView = view.superview
            }
        }

        return true
    }

    public func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool {
        // Allow simultaneous recognition with other gestures
        return false
    }
}
#endif
