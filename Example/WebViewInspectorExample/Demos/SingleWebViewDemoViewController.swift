//
//  SingleWebViewDemoViewController.swift
//  WebViewInspectorExample
//
//  Demonstrates basic WebViewInspector setup with a single WebView
//

import UIKit
import WebKit
import WebViewInspector

class SingleWebViewDemoViewController: UIViewController {

    // MARK: - Properties

    private var webView: WKWebView?
    private let webViewId = "demo-webview"

    private let testURLs = [
        "https://apple.com",
        "https://github.com",
        "https://stackoverflow.com",
        "https://developer.mozilla.org"
    ]

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupWebView()
        setupInspector()
        loadDefaultPage()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        // Unregister WebView when leaving
        WebViewInspector.unregisterWebView(webViewId)
    }

    // MARK: - Setup

    private func setupUI() {
        title = "Single WebView Demo"
        view.backgroundColor = UIColor.systemBackground

        // Hidden 5-tap gesture trigger on navigation title view
        let titleLabel = UILabel()
        titleLabel.text = "Single WebView Demo (5x Tap)"
        titleLabel.font = .systemFont(ofSize: 15, weight: .semibold)
        titleLabel.addWebViewInspectorTapTrigger(tapCount: 5, window: 2.0, enabled: true)
        navigationItem.titleView = titleLabel

        let sheetButton = UIBarButtonItem(
            image: UIImage(systemName: "rectangle.bottomhalf.inset.filled"),
            style: .plain,
            target: self,
            action: #selector(presentEmbeddedSheet)
        )
        let floatingButton = UIBarButtonItem(
            image: UIImage(systemName: "ladybug"),
            style: .plain,
            target: self,
            action: #selector(toggleFloatingButton)
        )
        navigationItem.rightBarButtonItems = [sheetButton, floatingButton]

        // Add toolbar with controls
        setupToolbar()
    }

    private func setupToolbar() {
        let toolbar = UIToolbar()
        toolbar.translatesAutoresizingMaskIntoConstraints = false

        let backButton = UIBarButtonItem(
            image: UIImage(systemName: "chevron.backward"),
            style: .plain,
            target: self,
            action: #selector(goBack)
        )
        backButton.accessibilityLabel = "Back"

        let forwardButton = UIBarButtonItem(
            image: UIImage(systemName: "chevron.forward"),
            style: .plain,
            target: self,
            action: #selector(goForward)
        )
        forwardButton.accessibilityLabel = "Forward"

        let refreshButton = UIBarButtonItem(
            image: UIImage(systemName: "arrow.clockwise"),
            style: .plain,
            target: self,
            action: #selector(refresh)
        )
        refreshButton.accessibilityLabel = "Refresh"

        let urlButton = UIBarButtonItem(
            title: "URLs",
            style: .plain,
            target: self,
            action: #selector(showURLPicker)
        )

        let inspectorButton = UIBarButtonItem(
            title: "Inspector",
            style: .done,
            target: self,
            action: #selector(toggleInspector)
        )

        toolbar.setItems([
            backButton, forwardButton, refreshButton,
            .flexibleSpace(), urlButton, .flexibleSpace(), inspectorButton
        ], animated: false)

        view.addSubview(toolbar)

        NSLayoutConstraint.activate([
            toolbar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            toolbar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            toolbar.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor)
        ])
    }

    private func setupWebView() {
        // Initialize before creating WKWebView to support 0ms start-time capture
        WebViewInspector.initializeDevelopment(
            maxConsoleLogCount: 500,
            enableScriptHistory: true,
            enableNetworkMonitoring: true,
            localizations: .current,
            theme: .system,
            debugMode: true
        )

        let configuration = WKWebViewConfiguration()
        // Pre-arm AT_DOCUMENT_START console & network capture before initial page load
        WebViewInspector.prepare(configuration, webViewId: webViewId, enableNetworkMonitoring: true)

        let wkWebView = WKWebView(frame: .zero, configuration: configuration)
        wkWebView.navigationDelegate = self
        wkWebView.translatesAutoresizingMaskIntoConstraints = false
        webView = wkWebView

        view.addSubview(wkWebView)

        // Get toolbar constraint
        guard let toolbar = view.subviews.first(where: { $0 is UIToolbar }) as? UIToolbar else { return }

        NSLayoutConstraint.activate([
            wkWebView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            wkWebView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            wkWebView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            wkWebView.bottomAnchor.constraint(equalTo: toolbar.topAnchor)
        ])
    }

    private func setupInspector() {
        guard let webView = webView else { return }

        // Zero-wrapper registration with parameter-controlled URL KVO & start-time network capture
        webView.registerInspector(
            id: webViewId,
            url: testURLs[0],
            observeURL: true,
            enableNetworkMonitoring: true
        )
    }

    private func loadDefaultPage() {
        guard let webView = webView,
              let url = URL(string: testURLs[0]) else { return }
        let request = URLRequest(url: url)
        webView.load(request)

        // Update WebView URL in inspector
        WebViewInspector.updateWebViewUrl(webViewId, url: testURLs[0])
    }

    // MARK: - Actions

    @objc private func goBack() {
        if webView?.canGoBack == true {
            webView?.goBack()
        }
    }

    @objc private func goForward() {
        if webView?.canGoForward == true {
            webView?.goForward()
        }
    }

    @objc private func refresh() {
        webView?.reload()
    }

    @objc private func showURLPicker() {
        let alertController = UIAlertController(
            title: "Choose URL",
            message: "Select a URL to load in the WebView",
            preferredStyle: .actionSheet
        )

        for url in testURLs {
            let action = UIAlertAction(title: url, style: .default) { _ in
                self.loadURL(url)
            }
            alertController.addAction(action)
        }

        let customAction = UIAlertAction(title: "Custom URL...", style: .default) { _ in
            self.showCustomURLInput()
        }
        alertController.addAction(customAction)

        let cancelAction = UIAlertAction(title: "Cancel", style: .cancel)
        alertController.addAction(cancelAction)

        // Configure for iPad
        if let popover = alertController.popoverPresentationController {
            popover.sourceView = view
            popover.sourceRect = CGRect(x: view.bounds.midX, y: view.bounds.midY, width: 0, height: 0)
        }

        present(alertController, animated: true)
    }

    @objc private func toggleInspector() {
        WebViewInspector.toggle()
        print("🔍 Inspector toggled")
    }

    @objc private func presentEmbeddedSheet() {
        WebViewInspectorPanelViewController.presentSheet(from: self)
    }

    @objc private func toggleFloatingButton() {
        if WebViewInspector.isFloatingButtonVisible {
            WebViewInspector.hideFloatingButton()
        } else {
            WebViewInspector.showFloatingButton()
        }
    }

    private func loadURL(_ urlString: String) {
        guard let webView = webView,
              let url = URL(string: urlString) else { return }
        let request = URLRequest(url: url)
        webView.load(request)

        // Update WebView URL in inspector
        WebViewInspector.updateWebViewUrl(webViewId, url: urlString)
        print("🌐 Loading URL: \(urlString)")
    }

    private func showCustomURLInput() {
        let alertController = UIAlertController(
            title: "Custom URL",
            message: "Enter a URL to load",
            preferredStyle: .alert
        )

        alertController.addTextField { textField in
            textField.placeholder = "https://example.com"
            textField.keyboardType = .URL
            textField.autocapitalizationType = .none
            textField.autocorrectionType = .no
        }

        let loadAction = UIAlertAction(title: "Load", style: .default) { _ in
            guard let textField = alertController.textFields?.first,
                  let urlString = textField.text,
                  !urlString.isEmpty else { return }

            // Add https:// if missing
            let finalURL = urlString.hasPrefix("http") ? urlString : "https://\(urlString)"
            self.loadURL(finalURL)
        }

        let cancelAction = UIAlertAction(title: "Cancel", style: .cancel)

        alertController.addAction(loadAction)
        alertController.addAction(cancelAction)

        present(alertController, animated: true)
    }
}

// MARK: - WKNavigationDelegate

extension SingleWebViewDemoViewController: WKNavigationDelegate {

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        print("🚀 Started loading: \(webView.url?.absoluteString ?? "unknown")")
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        print("✅ Finished loading: \(webView.url?.absoluteString ?? "unknown")")

        // Update inspector with current URL
        if let url = webView.url?.absoluteString {
            WebViewInspector.updateWebViewUrl(webViewId, url: url)
        }

    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        print("❌ Navigation failed: \(error.localizedDescription)")
    }

}
