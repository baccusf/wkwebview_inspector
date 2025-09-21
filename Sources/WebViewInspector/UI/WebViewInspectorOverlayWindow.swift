//
//  WebViewInspectorOverlayWindow.swift
//  WebViewInspector
//
//  Overlay window for floating inspector interface
//

#if canImport(UIKit)
import UIKit

/// Floating overlay window for WebView Inspector
public class WebViewInspectorOverlayWindow: UIWindow {

    // MARK: - Properties

    private weak var inspector: WebViewInspectorImpl?
    private var viewController: WebViewInspectorViewController?

    // MARK: - Initialization

    public init(inspector: WebViewInspectorImpl) {
        self.inspector = inspector

        // Initialize with screen bounds
        super.init(frame: UIScreen.main.bounds)

        setupWindow()
        setupViewController()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Setup

    private func setupWindow() {
        // Set window level to appear above other content
        windowLevel = UIWindow.Level.alert + 1

        // Make window transparent
        backgroundColor = UIColor.clear

        // Enable touch events
        isUserInteractionEnabled = true

        // Handle different iOS versions for scene support
        if #available(iOS 13.0, *) {
            // Find the current window scene
            if let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene {
                windowScene = scene
            }
        }
    }

    private func setupViewController() {
        guard let inspector = inspector else { return }

        viewController = WebViewInspectorViewController(inspector: inspector)
        rootViewController = viewController
    }

    // MARK: - Public Methods

    /// Show the overlay window
    public func show() {
        isHidden = false
        makeKeyAndVisible()

        // Animate appearance
        alpha = 0
        UIView.animate(withDuration: WebViewInspectorConstants.animationDuration) {
            self.alpha = 1
        }
    }

    /// Hide the overlay window
    public func hide() {
        UIView.animate(withDuration: WebViewInspectorConstants.animationDuration, animations: {
            self.alpha = 0
        }) { _ in
            self.isHidden = true
            self.resignKey()
        }
    }

    /// Update console logs in the UI
    public func updateConsoleLogs() {
        viewController?.updateConsoleLogs()
    }

    /// Refresh WebView selector state
    public func updateWebViewSelector() {
        viewController?.updateWebViewSelector()
    }

    // MARK: - Touch Handling

    public override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        // Only handle touches on the inspector view, not the entire window
        guard let inspectorView = viewController?.view else {
            return nil
        }

        let inspectorPoint = convert(point, to: inspectorView)
        if inspectorView.bounds.contains(inspectorPoint) {
            return super.hitTest(point, with: event)
        }

        return nil
    }
}
#endif
