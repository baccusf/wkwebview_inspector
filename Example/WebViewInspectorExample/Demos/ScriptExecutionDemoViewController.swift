//
//  ScriptExecutionDemoViewController.swift
//  WebViewInspectorExample
//
//  Demonstrates JavaScript execution features
//

import UIKit
import WebKit

class ScriptExecutionDemoViewController: UIViewController {

    private var webView: WKWebView?
    private let webViewId = "script-demo-webview"

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupWebView()
        loadDemoPage()
    }

    private func setupUI() {
        title = "Script Execution Demo"
        view.backgroundColor = UIColor.systemBackground

        navigationItem.rightBarButtonItem = UIBarButtonItem(
            title: "Inspector",
            style: .done,
            target: self,
            action: #selector(toggleInspector)
        )
    }

    private func setupWebView() {
        let configuration = WKWebViewConfiguration()
        configuration.preferences.javaScriptEnabled = true

        let wkWebView = WKWebView(frame: view.bounds, configuration: configuration)
        wkWebView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        webView = wkWebView
        view.addSubview(wkWebView)
    }

    private func loadDemoPage() {
        guard let webView = webView else { return }

        let htmlContent = """
        <!DOCTYPE html>
        <html>
        <head><title>Script Execution Demo</title></head>
        <body style="font-family: -apple-system; padding: 20px; text-align: center;">
            <h1>🚀 Script Execution Demo</h1>
            <p>Use the WebView Inspector to execute JavaScript on this page.</p>
            <div id="output" style="background: #f0f0f0; padding: 20px; margin: 20px 0; border-radius: 8px;">
                <p>Script results will appear here...</p>
            </div>
        </body>
        </html>
        """

        webView.loadHTMLString(htmlContent, baseURL: nil)
    }

    @objc private func toggleInspector() {
        print("🔍 Script execution demo inspector toggled")
    }
}

class ScriptHistoryDemoViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Script History Demo"
        view.backgroundColor = UIColor.systemBackground

        let label = UILabel()
        label.text = "Script History Demo\n\nThis demo shows persistent script management and usage tracking."
        label.numberOfLines = 0
        label.textAlignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(label)

        NSLayoutConstraint.activate([
            label.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            label.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            label.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            label.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20)
        ])
    }
}

class ConfigurationDemoViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Configuration Demo"
        view.backgroundColor = UIColor.systemBackground

        let label = UILabel()
        label.text = "Configuration Demo\n\nThis demo shows different WebViewInspector configuration options."
        label.numberOfLines = 0
        label.textAlignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(label)

        NSLayoutConstraint.activate([
            label.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            label.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            label.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            label.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20)
        ])
    }
}

class ErrorHandlingDemoViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Error Handling Demo"
        view.backgroundColor = UIColor.systemBackground

        let label = UILabel()
        label.text = "Error Handling Demo\n\nThis demo shows error scenarios and recovery mechanisms."
        label.numberOfLines = 0
        label.textAlignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(label)

        NSLayoutConstraint.activate([
            label.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            label.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            label.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            label.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20)
        ])
    }
}

class PerformanceTestingDemoViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Performance Testing Demo"
        view.backgroundColor = UIColor.systemBackground

        let label = UILabel()
        label.text = "Performance Testing Demo\n\nThis demo shows inspector performance metrics and optimization."
        label.numberOfLines = 0
        label.textAlignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(label)

        NSLayoutConstraint.activate([
            label.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            label.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            label.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            label.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20)
        ])
    }
}