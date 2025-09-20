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

    private var webView: WKWebView!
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

        // Add toolbar with controls
        setupToolbar()
    }

    private func setupToolbar() {
        let toolbar = UIToolbar()
        toolbar.translatesAutoresizingMaskIntoConstraints = false

        let backButton = UIBarButtonItem(
            title: "Back",
            style: .plain,
            target: self,
            action: #selector(goBack)
        )

        let forwardButton = UIBarButtonItem(
            title: "Forward",
            style: .plain,
            target: self,
            action: #selector(goForward)
        )

        let refreshButton = UIBarButtonItem(
            title: "Refresh",
            style: .plain,
            target: self,
            action: #selector(refresh)
        )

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

        let flexSpace = UIBarButtonItem(barButtonSystemItem: .flexibleSpace, target: nil, action: nil)

        toolbar.setItems([
            backButton, flexSpace, forwardButton, flexSpace,
            refreshButton, flexSpace, urlButton, flexSpace, inspectorButton
        ], animated: false)

        view.addSubview(toolbar)

        NSLayoutConstraint.activate([
            toolbar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            toolbar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            toolbar.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor)
        ])
    }

    private func setupWebView() {
        let configuration = WKWebViewConfiguration()

        // Enable JavaScript
        configuration.preferences.javaScriptEnabled = true

        // Allow arbitrary loads for demo purposes
        configuration.preferences.setValue(true, forKey: "allowFileAccessFromFileURLs")

        webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = self
        webView.translatesAutoresizingMaskIntoConstraints = false

        view.addSubview(webView)

        // Get toolbar constraint
        let toolbar = view.subviews.first { $0 is UIToolbar } as! UIToolbar

        NSLayoutConstraint.activate([
            webView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            webView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            webView.bottomAnchor.constraint(equalTo: toolbar.topAnchor)
        ])
    }

    private func setupInspector() {
        // Initialize WebViewInspector in development mode
        WebViewInspector.initializeDevelopment(
            maxConsoleLogCount: 500,
            enableScriptHistory: true,
            debugMode: true
        )

        // Register the WebView
        WebViewInspector.registerWebView(webViewId, webView: webView, url: testURLs[0])

        print("🚀 WebViewInspector initialized for single WebView demo")
        print("📱 WebView registered with ID: \(webViewId)")
    }

    private func loadDefaultPage() {
        guard let url = URL(string: testURLs[0]) else { return }
        let request = URLRequest(url: url)
        webView.load(request)

        // Update WebView URL in inspector
        WebViewInspector.updateWebViewUrl(webViewId, url: testURLs[0])
    }

    // MARK: - Actions

    @objc private func goBack() {
        if webView.canGoBack {
            webView.goBack()
        }
    }

    @objc private func goForward() {
        if webView.canGoForward {
            webView.goForward()
        }
    }

    @objc private func refresh() {
        webView.reload()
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

    private func loadURL(_ urlString: String) {
        guard let url = URL(string: urlString) else { return }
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

        // Inject some demo console logs
        injectDemoConsoleLogs()
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        print("❌ Navigation failed: \(error.localizedDescription)")
    }

    private func injectDemoConsoleLogs() {
        // Add some demo console logs for demonstration
        let demoScripts = [
            "console.log('Welcome to WebView Inspector Demo!');",
            "console.log('Page loaded successfully');",
            "console.warn('This is a demo warning message');",
            "console.error('This is a demo error message');",
            "console.info('Inspector is monitoring this WebView');"
        ]

        for (index, script) in demoScripts.enumerated() {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(index) * 0.5) { [weak self] in
                self?.webView.evaluateJavaScript(script) { result, error in
                    if let error = error {
                        print("Script execution error: \(error)")
                    }
                }
            }
        }
    }
}