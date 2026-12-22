//
//  WebViewInspectorPanelViewController.swift
//  WebViewInspector
//
//  Ready-to-present UIViewController wrapping WebViewInspectorPanelView for
//  iOS 15+ UISheetPresentationController bottom sheets or dedicated debug screens.
//

#if canImport(UIKit)
import Combine
import UIKit

/// Standalone view controller hosting `WebViewInspectorPanelView`.
/// Ideal for presenting as an iOS 15+ sheet (`sheetPresentationController`) or pushing in a navigation stack.
public final class WebViewInspectorPanelViewController: UIViewController {

    public let panelView: WebViewInspectorPanelView
    private let inspector: WebViewInspectorProtocol
    private let hasExplicitTheme: Bool
    private let hasExplicitLocalizations: Bool
    private var cancellables: Set<AnyCancellable> = []

    public init(
        inspector: WebViewInspectorProtocol = WebViewInspector.instance,
        theme: WebViewInspectorTheme? = nil,
        localizations: WebViewInspectorLocalizations? = nil,
        initialTab: WebViewInspectorTab = .console
    ) {
        self.inspector = inspector
        self.hasExplicitTheme = (theme != nil)
        self.hasExplicitLocalizations = (localizations != nil)
        self.panelView = WebViewInspectorPanelView(
            inspector: inspector,
            theme: theme,
            localizations: localizations,
            initialTab: initialTab
        )
        super.init(nibName: nil, bundle: nil)
        self.title = (localizations ?? inspector.config.localizations).title
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    public override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = panelView.backgroundColor
        panelView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(panelView)

        NSLayoutConstraint.activate([
            panelView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            panelView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            panelView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            panelView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor)
        ])

        if presentingViewController != nil && navigationItem.rightBarButtonItem == nil {
            navigationItem.rightBarButtonItem = UIBarButtonItem(
                barButtonSystemItem: .close,
                target: self,
                action: #selector(closeTapped)
            )
        }

        inspector.configPublisher
            .dropFirst()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] newConfig in
                guard let self = self else { return }
                if !self.hasExplicitTheme {
                    self.view.backgroundColor = newConfig.theme.surface
                }
                if !self.hasExplicitLocalizations {
                    self.title = newConfig.localizations.title
                }
            }
            .store(in: &cancellables)
    }

    @objc private func closeTapped() {
        dismiss(animated: true)
    }

    /// Convenience helper to present the inspector panel as an iOS 15+ resizable sheet.
    public static func presentSheet(
        from presenter: UIViewController,
        inspector: WebViewInspectorProtocol = WebViewInspector.instance,
        theme: WebViewInspectorTheme? = nil,
        localizations: WebViewInspectorLocalizations? = nil,
        initialTab: WebViewInspectorTab = .console
    ) {
        let panelVC = WebViewInspectorPanelViewController(
            inspector: inspector,
            theme: theme,
            localizations: localizations,
            initialTab: initialTab
        )
        if let sheet = panelVC.sheetPresentationController {
            sheet.detents = [.medium(), .large()]
            sheet.prefersGrabberVisible = true
            sheet.prefersScrollingExpandsWhenScrolledToEdge = false
        }
        presenter.present(panelVC, animated: true)
    }
}
#endif
