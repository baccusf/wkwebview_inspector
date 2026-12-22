//
//  MultipleWebViewsDemoViewController.swift
//  WebViewInspectorExample
//
//  Demonstrates WebViewInspector with multiple WebViews in a tab interface
//

import UIKit
import WebKit
import WebViewInspector

class MultipleWebViewsDemoViewController: UIViewController {

    // MARK: - Properties

    private var segmentedControl: UISegmentedControl?
    private var containerView: UIView?
    private var webViews: [WKWebView] = []
    private var currentWebViewIndex: Int = 0

    private let webViewConfigs = [
        (id: "tab1", title: "Apple", url: "https://apple.com"),
        (id: "tab2", title: "GitHub", url: "https://github.com"),
        (id: "tab3", title: "Stack Overflow", url: "https://stackoverflow.com"),
        (id: "tab4", title: "MDN", url: "https://developer.mozilla.org")
    ]

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupWebViews()
        setupInspector()
        loadInitialPages()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        // Unregister all WebViews
        for config in webViewConfigs {
            WebViewInspector.unregisterWebView(config.id)
        }
    }

    // MARK: - Setup

    private func setupUI() {
        title = "Multiple WebViews Demo"
        view.backgroundColor = UIColor.systemBackground

        // Create segmented control for tabs
        let tabTitles = webViewConfigs.map { $0.title }
        let segmentedControl = UISegmentedControl(items: tabTitles)
        segmentedControl.selectedSegmentIndex = 0
        segmentedControl.addTarget(self, action: #selector(tabChanged), for: .valueChanged)
        segmentedControl.translatesAutoresizingMaskIntoConstraints = false
        self.segmentedControl = segmentedControl

        // Create container for WebViews
        let containerView = UIView()
        containerView.backgroundColor = UIColor.systemBackground
        containerView.translatesAutoresizingMaskIntoConstraints = false
        self.containerView = containerView

        view.addSubview(segmentedControl)
        view.addSubview(containerView)

        // Add toolbar
        setupToolbar()

        // Setup constraints
        guard let toolbar = view.subviews.first(where: { $0 is UIToolbar }) as? UIToolbar else { return }

        NSLayoutConstraint.activate([
            segmentedControl.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16),
            segmentedControl.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            segmentedControl.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),

            containerView.topAnchor.constraint(equalTo: segmentedControl.bottomAnchor, constant: 16),
            containerView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            containerView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            containerView.bottomAnchor.constraint(equalTo: toolbar.topAnchor)
        ])

        // Add inspector toggle button
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            title: "Inspector",
            style: .done,
            target: self,
            action: #selector(toggleInspector)
        )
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

        let addLogButton = UIBarButtonItem(
            title: "Add Log",
            style: .plain,
            target: self,
            action: #selector(addDemoLog)
        )

        let clearButton = UIBarButtonItem(
            title: "Clear",
            style: .plain,
            target: self,
            action: #selector(clearConsole)
        )

        toolbar.setItems([
            backButton, forwardButton, refreshButton,
            .flexibleSpace(), addLogButton, .flexibleSpace(), clearButton
        ], animated: false)

        view.addSubview(toolbar)

        NSLayoutConstraint.activate([
            toolbar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            toolbar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            toolbar.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor)
        ])
    }

    private func setupWebViews() {
        guard let containerView = containerView else { return }

        for (index, _) in webViewConfigs.enumerated() {
            let configuration = WKWebViewConfiguration()

            let webView = WKWebView(frame: .zero, configuration: configuration)
            webView.navigationDelegate = self
            webView.translatesAutoresizingMaskIntoConstraints = false
            webView.tag = index

            containerView.addSubview(webView)

            NSLayoutConstraint.activate([
                webView.topAnchor.constraint(equalTo: containerView.topAnchor),
                webView.leadingAnchor.constraint(equalTo: containerView.leadingAnchor),
                webView.trailingAnchor.constraint(equalTo: containerView.trailingAnchor),
                webView.bottomAnchor.constraint(equalTo: containerView.bottomAnchor)
            ])

            webView.isHidden = (index != 0) // Show only first WebView initially
            webViews.append(webView)
        }
    }

    private func setupInspector() {
        // Initialize WebViewInspector
        WebViewInspector.initializeDevelopment(
            maxConsoleLogCount: 1000,
            enableScriptHistory: true,
            debugMode: true
        )

        // Register all WebViews
        for (index, config) in webViewConfigs.enumerated() {
            WebViewInspector.registerWebView(config.id, webView: webViews[index], url: config.url)
            print("📱 Registered WebView: \(config.id) - \(config.title)")
        }

        // Set first WebView as active
        WebViewInspector.setActiveWebView(webViewConfigs[0].id)
        print("🎯 Active WebView set to: \(webViewConfigs[0].id)")
    }

    private func loadInitialPages() {
        for (index, config) in webViewConfigs.enumerated() {
            guard let url = URL(string: config.url) else { continue }
            let request = URLRequest(url: url)
            webViews[index].load(request)
        }
    }

    // MARK: - Actions

    @objc private func tabChanged() {
        guard let segmentedControl = segmentedControl else { return }
        let newIndex = segmentedControl.selectedSegmentIndex
        switchToTab(newIndex)
    }

    @objc private func toggleInspector() {
        WebViewInspector.toggle()
        print("🔍 Inspector toggled for multiple WebViews")
    }

    @objc private func goBack() {
        let currentWebView = webViews[currentWebViewIndex]
        if currentWebView.canGoBack {
            currentWebView.goBack()
        }
    }

    @objc private func goForward() {
        let currentWebView = webViews[currentWebViewIndex]
        if currentWebView.canGoForward {
            currentWebView.goForward()
        }
    }

    @objc private func refresh() {
        let currentWebView = webViews[currentWebViewIndex]
        currentWebView.reload()
    }

    @objc private func addDemoLog() {
        let currentWebView = webViews[currentWebViewIndex]
        let config = webViewConfigs[currentWebViewIndex]

        let demoScript = "console.log('Demo log from \\(config.title) tab at ' + new Date().toLocaleTimeString());"

        currentWebView.evaluateJavaScript(demoScript) { result, error in
            if let error = error {
                print("Demo script error: \(error)")
            } else {
                print("📝 Added demo log to \(config.title)")
            }
        }
    }

    @objc private func clearConsole() {
        WebViewInspector.clearConsoleLogs()
        print("🗑️ Console cleared")
    }

    private func switchToTab(_ index: Int) {
        guard index >= 0 && index < webViews.count else { return }

        // Hide current WebView
        webViews[currentWebViewIndex].isHidden = true

        // Show new WebView
        currentWebViewIndex = index
        webViews[currentWebViewIndex].isHidden = false

        // Update active WebView in inspector
        let config = webViewConfigs[currentWebViewIndex]
        WebViewInspector.setActiveWebView(config.id)

        print("🔄 Switched to tab: \(config.title) (\(config.id))")

        // Add a demo log to show the switch
        addSwitchLog()
    }

    private func addSwitchLog() {
        let currentWebView = webViews[currentWebViewIndex]
        let switchScript = "console.info('Switched to \\(webViewConfigs[currentWebViewIndex].title) tab - Inspector now monitoring this WebView');"

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            currentWebView.evaluateJavaScript(switchScript) { result, error in
                if let error = error {
                    print("Switch script error: \(error)")
                }
            }
        }
    }
}

// MARK: - WKNavigationDelegate

extension MultipleWebViewsDemoViewController: WKNavigationDelegate {

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        let config = webViewConfigs[webView.tag]
        print("🚀 [\(config.title)] Started loading: \(webView.url?.absoluteString ?? "unknown")")
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        let config = webViewConfigs[webView.tag]
        print("✅ [\(config.title)] Finished loading: \(webView.url?.absoluteString ?? "unknown")")

        // Update inspector with current URL
        if let url = webView.url?.absoluteString {
            WebViewInspector.updateWebViewUrl(config.id, url: url)
        }

        // Add some demo logs for the first load
        if webView.tag == currentWebViewIndex {
            addInitialDemoLogs(for: webView, config: config)
        }
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        let config = webViewConfigs[webView.tag]
        print("❌ [\(config.title)] Navigation failed: \(error.localizedDescription)")
    }

    private func addInitialDemoLogs(for webView: WKWebView, config: (id: String, title: String, url: String)) {
        let demoScripts = [
            "console.log('Welcome to \\(config.title)!');",
            "console.log('This WebView is registered with ID: \\(config.id)');",
            "console.info('Use the inspector to monitor multiple WebViews');",
            "console.warn('Switch tabs to see different WebViews in action');"
        ]

        for (index, script) in demoScripts.enumerated() {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(index) * 0.5) {
                webView.evaluateJavaScript(script) { result, error in
                    if let error = error {
                        print("Demo script error: \(error)")
                    }
                }
            }
        }
    }
}