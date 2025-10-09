//
//  ConsoleLoggingDemoViewController.swift
//  WebViewInspectorExample
//
//  Demonstrates console logging features of WebViewInspector
//

import UIKit
import WebKit
import WebViewInspector

class ConsoleLoggingDemoViewController: UIViewController {

    // MARK: - Properties

    private var webView: WKWebView?
    private var controlsStackView: UIStackView?
    private let webViewId = "console-demo-webview"

    private let logTypes = [
        (title: "Log", script: "console.log('This is a log message with timestamp: ' + new Date().toLocaleTimeString());"),
        (title: "Info", script: "console.info('This is an info message - inspector monitors all console types');"),
        (title: "Warn", script: "console.warn('This is a warning message - check the inspector for color coding');"),
        (title: "Error", script: "console.error('This is an error message - errors are highlighted in red');"),
        (title: "Debug", script: "console.debug('This is a debug message - may not be visible in all browsers');"),
        (title: "Table", script: "console.table([{name: 'John', age: 30}, {name: 'Jane', age: 25}]);"),
        (title: "Group", script: "console.group('User Info'); console.log('Name: John Doe'); console.log('Age: 30'); console.groupEnd();"),
        (title: "Time", script: "console.time('timer'); setTimeout(() => console.timeEnd('timer'), 1000);")
    ]

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupWebView()
        setupInspector()
        loadTestPage()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        WebViewInspector.unregisterWebView(webViewId)
    }

    // MARK: - Setup

    private func setupUI() {
        title = "Console Logging Demo"
        view.backgroundColor = UIColor.systemBackground

        // Add inspector toggle button
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            title: "Inspector",
            style: .done,
            target: self,
            action: #selector(toggleInspector)
        )

        setupControlsSection()
    }

    private func setupControlsSection() {
        let scrollView = UIScrollView()
        scrollView.translatesAutoresizingMaskIntoConstraints = false

        let stackView = UIStackView()
        stackView.axis = .vertical
        stackView.spacing = 12
        stackView.translatesAutoresizingMaskIntoConstraints = false
        controlsStackView = stackView

        scrollView.addSubview(stackView)
        view.addSubview(scrollView)

        guard let stackView = controlsStackView else { return }

        // Add section header
        let headerLabel = UILabel()
        headerLabel.text = "Console Logging Controls"
        headerLabel.font = UIFont.systemFont(ofSize: 18, weight: .semibold)
        headerLabel.textAlignment = .center
        stackView.addArrangedSubview(headerLabel)

        // Add description
        let descriptionLabel = UILabel()
        descriptionLabel.text = "Tap buttons below to generate different types of console messages. Watch them appear in the WebView Inspector in real-time."
        descriptionLabel.font = UIFont.systemFont(ofSize: 14)
        descriptionLabel.textColor = UIColor.secondaryLabel
        descriptionLabel.numberOfLines = 0
        descriptionLabel.textAlignment = .center
        stackView.addArrangedSubview(descriptionLabel)

        // Add buttons for each log type
        for logType in logTypes {
            let button = createLogButton(title: logType.title, script: logType.script)
            stackView.addArrangedSubview(button)
        }

        // Add utility buttons
        let utilityStackView = UIStackView()
        utilityStackView.axis = .horizontal
        utilityStackView.distribution = .fillEqually
        utilityStackView.spacing = 12

        let clearButton = createUtilityButton(title: "Clear Console", action: #selector(clearConsole))
        let bulkLogButton = createUtilityButton(title: "Bulk Logs", action: #selector(addBulkLogs))
        let stressTestButton = createUtilityButton(title: "Stress Test", action: #selector(runStressTest))

        utilityStackView.addArrangedSubview(clearButton)
        utilityStackView.addArrangedSubview(bulkLogButton)
        utilityStackView.addArrangedSubview(stressTestButton)

        stackView.addArrangedSubview(utilityStackView)

        guard let stackView = controlsStackView else { return }

        // Setup constraints
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.heightAnchor.constraint(equalToConstant: 300),

            stackView.topAnchor.constraint(equalTo: scrollView.topAnchor, constant: 16),
            stackView.leadingAnchor.constraint(equalTo: scrollView.leadingAnchor, constant: 16),
            stackView.trailingAnchor.constraint(equalTo: scrollView.trailingAnchor, constant: -16),
            stackView.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor, constant: -16),
            stackView.widthAnchor.constraint(equalTo: scrollView.widthAnchor, constant: -32)
        ])
    }

    private func createLogButton(title: String, script: String) -> UIButton {
        let button = UIButton(type: .system)
        button.setTitle(title, for: .normal)
        button.backgroundColor = UIColor.systemBlue
        button.setTitleColor(UIColor.white, for: .normal)
        button.titleLabel?.font = UIFont.systemFont(ofSize: 16, weight: .medium)
        button.layer.cornerRadius = 8
        button.heightAnchor.constraint(equalToConstant: 44).isActive = true

        button.addTarget(self, action: #selector(executeLogScript(_:)), for: .touchUpInside)
        button.tag = logTypes.firstIndex(where: { $0.title == title }) ?? 0

        return button
    }

    private func createUtilityButton(title: String, action: Selector) -> UIButton {
        let button = UIButton(type: .system)
        button.setTitle(title, for: .normal)
        button.backgroundColor = UIColor.systemGray
        button.setTitleColor(UIColor.white, for: .normal)
        button.titleLabel?.font = UIFont.systemFont(ofSize: 14, weight: .medium)
        button.layer.cornerRadius = 8
        button.heightAnchor.constraint(equalToConstant: 44).isActive = true
        button.addTarget(self, action: action, for: .touchUpInside)

        return button
    }

    private func setupWebView() {
        let configuration = WKWebViewConfiguration()
        configuration.preferences.javaScriptEnabled = true

        let wkWebView = WKWebView(frame: .zero, configuration: configuration)
        wkWebView.navigationDelegate = self
        wkWebView.translatesAutoresizingMaskIntoConstraints = false
        webView = wkWebView

        view.addSubview(wkWebView)

        guard let controlsBottom = view.subviews.first(where: { $0 is UIScrollView }) else { return }

        NSLayoutConstraint.activate([
            wkWebView.topAnchor.constraint(equalTo: controlsBottom.bottomAnchor, constant: 8),
            wkWebView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            wkWebView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            wkWebView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor)
        ])
    }

    private func setupInspector() {
        guard let webView = webView else { return }

        WebViewInspector.initializeDevelopment(
            maxConsoleLogCount: 1000,
            enableScriptHistory: true,
            debugMode: true
        )

        WebViewInspector.registerWebView(webViewId, webView: webView, url: "console-demo")
        print("🚀 Console logging demo initialized")
    }

    private func loadTestPage() {
        guard let webView = webView else { return }

        let htmlContent = """
        <!DOCTYPE html>
        <html>
        <head>
            <title>Console Logging Demo</title>
            <style>
                body {
                    font-family: -apple-system, BlinkMacSystemFont, sans-serif;
                    padding: 20px;
                    background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
                    color: white;
                    min-height: 100vh;
                    margin: 0;
                }
                .container {
                    max-width: 600px;
                    margin: 0 auto;
                    text-align: center;
                }
                h1 { margin-bottom: 30px; }
                .info { background: rgba(255,255,255,0.1); padding: 20px; border-radius: 10px; margin: 20px 0; }
                .console-info { font-size: 14px; opacity: 0.9; }
            </style>
        </head>
        <body>
            <div class="container">
                <h1>🔍 Console Logging Demo</h1>
                <div class="info">
                    <h3>WebView Inspector Integration</h3>
                    <p>This page demonstrates real-time console monitoring. Use the controls above to generate different types of console messages.</p>
                </div>
                <div class="console-info">
                    <p><strong>📱 WebView ID:</strong> \(webViewId)</p>
                    <p><strong>🕐 Loaded at:</strong> <span id="loadTime"></span></p>
                    <p><strong>📊 Console events will appear in the inspector</strong></p>
                </div>
            </div>

            <script>
                document.getElementById('loadTime').textContent = new Date().toLocaleTimeString();
                console.log('Console demo page loaded successfully');
                console.info('Ready to demonstrate console logging features');
            </script>
        </body>
        </html>
        """

        webView.loadHTMLString(htmlContent, baseURL: nil)
    }

    // MARK: - Actions

    @objc private func toggleInspector() {
        WebViewInspector.toggle()
        print("🔍 Inspector toggled for console demo")
    }

    @objc private func clearConsole() {
        WebViewInspector.clearConsoleLogs()
        print("🗑️ Console cleared")
    }

    @objc private func addBulkLogs() {
        let bulkScript = """
        for (let i = 1; i <= 10; i++) {
            console.log('Bulk log message #' + i + ' - Generated at ' + new Date().toLocaleTimeString());
        }
        console.info('Generated 10 bulk log messages');
        """

        executeScript(bulkScript, description: "Generated 10 bulk log messages")
    }

    @objc private func runStressTest() {
        let stressScript = """
        console.log('Starting console stress test...');
        let count = 0;
        const interval = setInterval(() => {
            count++;
            console.log('Stress test message #' + count + ' - ' + new Date().toLocaleTimeString());

            if (count % 5 === 0) {
                console.warn('Stress test warning #' + (count/5));
            }

            if (count >= 25) {
                clearInterval(interval);
                console.error('Stress test completed - Generated 25 messages + 5 warnings');
            }
        }, 200);
        """

        executeScript(stressScript, description: "Started console stress test")

        let alertController = UIAlertController(
            title: "Stress Test Started",
            message: "Generating 25 messages + 5 warnings over 5 seconds. Watch the inspector!",
            preferredStyle: .alert
        )
        alertController.addAction(UIAlertAction(title: "OK", style: .default))
        present(alertController, animated: true)
    }

    @objc private func executeLogScript(_ sender: UIButton) {
        let logType = logTypes[sender.tag]
        executeScript(logType.script, description: "Executed \(logType.title) command")
    }

    private func executeScript(_ script: String, description: String) {
        guard let webView = webView else { return }

        webView.evaluateJavaScript(script) { result, error in
            if let error = error {
                print("❌ Script error: \(error.localizedDescription)")
            } else {
                print("✅ \(description)")
            }
        }
    }
}

// MARK: - WKNavigationDelegate

extension ConsoleLoggingDemoViewController: WKNavigationDelegate {

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        print("✅ Console demo page loaded")

        // Add initial demo logs
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            let welcomeScript = """
            console.log('🎉 Welcome to Console Logging Demo!');
            console.info('👆 Use the controls above to generate different console messages');
            console.warn('⚠️ Watch how different log levels are color-coded in the inspector');
            console.log('📊 The inspector shows timestamps, WebView ID, and message content');
            """
            self.executeScript(welcomeScript, description: "Added welcome console messages")
        }
    }
}