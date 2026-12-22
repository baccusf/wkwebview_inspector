//
//  WebViewInspectorOverlayWindow.swift
//  WebViewInspector
//
//  Pass-through floating overlay window with active UIWindowScene discovery.
//

#if canImport(UIKit)
import UIKit

/// Floating overlay window for WebView Inspector.
public final class WebViewInspectorOverlayWindow: UIWindow {

    // MARK: - Properties

    private weak var inspector: WebViewInspectorProtocol?
    private var inspectorViewController: WebViewInspectorViewController?

    // MARK: - Scene Discovery

    static func activeWindowScene() -> UIWindowScene? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        return scenes.first(where: { $0.activationState == .foregroundActive })
            ?? scenes.first(where: { $0.activationState == .foregroundInactive })
            ?? scenes.first
    }

    // MARK: - Initialization

    public init(inspector: WebViewInspectorProtocol) {
        self.inspector = inspector

        if let scene = Self.activeWindowScene() {
            super.init(windowScene: scene)
        } else {
            super.init(frame: UIScreen.main.bounds)
        }

        setupWindow()
        setupViewController()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Setup

    private func setupWindow() {
        windowLevel = UIWindow.Level.alert + 1
        backgroundColor = .clear
        isUserInteractionEnabled = true
    }

    private func setupViewController() {
        guard let inspector = inspector else { return }
        let vc = WebViewInspectorViewController(inspector: inspector)
        inspectorViewController = vc
        rootViewController = vc
    }

    // MARK: - Public Methods

    public func show() {
        if windowScene == nil, let scene = Self.activeWindowScene() {
            windowScene = scene
        }
        isHidden = false
        alpha = 0
        UIView.animate(withDuration: WebViewInspectorConstants.animationDuration) {
            self.alpha = 1
        }
    }

    public func hide() {
        endEditing(true)
        UIView.animate(withDuration: WebViewInspectorConstants.animationDuration, animations: {
            self.alpha = 0
        }) { _ in
            self.isHidden = true
            self.resignKey()
        }
    }

    public func updateConsoleLogs() {
        inspectorViewController?.updateConsoleLogs()
    }

    public func updateWebViewSelector() {
        inspectorViewController?.updateWebViewSelector()
    }

    // MARK: - Touch Handling

    public override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        guard let vc = inspectorViewController,
              let container = vc.interactiveContainerView else {
            return nil
        }

        let localPoint = convert(point, to: container)
        guard container.bounds.contains(localPoint) else {
            return nil
        }

        // Only become key window when user actually interacts with the inspector overlay
        if !isKeyWindow {
            makeKey()
        }
        return super.hitTest(point, with: event)
    }
}
#endif
