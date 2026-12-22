//
//  ScriptExecutionDemoViewController.swift
//  WebViewInspectorExample
//
//  Interactive demos for Script Execution and Advanced Features (Network & Storage,
//  Theme & Language, Error & JSON Tree, Performance Testing).
//

import UIKit
import WebKit
import WebViewInspector

// MARK: - Script Execution Demo

class ScriptExecutionDemoViewController: UIViewController {

    private var webView: WKWebView?
    private let webViewId = "script-demo-webview"

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupWebView()
        loadDemoPage()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        webView?.unregisterInspector()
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
        WebViewInspector.initializeDevelopment(
            enableNetworkMonitoring: true,
            localizations: .current,
            theme: .system
        )

        let configuration = WKWebViewConfiguration()
        WebViewInspector.prepare(configuration, webViewId: webViewId, enableNetworkMonitoring: true)

        let wkWebView = WKWebView(frame: view.bounds, configuration: configuration)
        wkWebView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        webView = wkWebView
        view.addSubview(wkWebView)

        wkWebView.registerInspector(
            id: webViewId,
            url: "https://script-demo.local/",
            observeURL: true,
            enableNetworkMonitoring: true
        )
    }

    private func loadDemoPage() {
        guard let webView = webView else { return }

        let htmlContent = """
        <!DOCTYPE html>
        <html>
        <head>
            <meta name="viewport" content="width=device-width, initial-scale=1.0">
            <title>Script Execution Demo</title>
        </head>
        <body style="font-family: -apple-system; padding: 20px; text-align: center;">
            <h1>🚀 Script Execution Demo</h1>
            <p>Use the WebView Inspector to execute JavaScript on this page.</p>
            <div id="output" style="background: #f0f0f0; padding: 20px; margin: 20px 0; border-radius: 8px;">
                <p>Script results will appear here...</p>
            </div>
        </body>
        </html>
        """

        webView.loadHTMLString(htmlContent, baseURL: URL(string: "https://script-demo.local/"))
    }

    @objc private func toggleInspector() {
        WebViewInspector.toggle()
    }
}

// MARK: - Network & Storage Demo (ScriptHistoryDemoViewController)

class ScriptHistoryDemoViewController: UIViewController {

    private var webView: WKWebView?
    private let webViewId = "network-storage-demo"
    private let statusLabel = UILabel()

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Network & Storage Demo"
        view.backgroundColor = .systemBackground

        navigationItem.rightBarButtonItems = [
            UIBarButtonItem(title: "Inspector", style: .done, target: self, action: #selector(openOverlay)),
            UIBarButtonItem(title: "Sheet", style: .plain, target: self, action: #selector(openNetworkSheet))
        ]

        setupWebViewAndControls()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        webView?.unregisterInspector()
    }

    private func setupWebViewAndControls() {
        WebViewInspector.initializeDevelopment(
            enableNetworkMonitoring: true,
            localizations: .current,
            theme: .system
        )

        let config = WKWebViewConfiguration()
        WebViewInspector.prepare(config, webViewId: webViewId, enableNetworkMonitoring: true)

        let wkWebView = WKWebView(frame: .zero, configuration: config)
        wkWebView.translatesAutoresizingMaskIntoConstraints = false
        wkWebView.layer.cornerRadius = 10
        wkWebView.layer.borderWidth = 1
        wkWebView.layer.borderColor = UIColor.separator.cgColor
        webView = wkWebView

        wkWebView.registerInspector(
            id: webViewId,
            url: "https://devtools.example.com/demo",
            observeURL: true,
            enableNetworkMonitoring: true
        )

        statusLabel.font = .monospacedSystemFont(ofSize: 12, weight: .regular)
        statusLabel.textColor = .secondaryLabel
        statusLabel.numberOfLines = 2
        statusLabel.text = "Tap buttons below to trigger fetch/XHR & Storage/Cookie mutations."

        let stack = UIStackView(arrangedSubviews: [
            statusLabel,
            makeButtonRow([
                ("fetch 200 OK", .systemBlue, #selector(triggerFetchSuccess)),
                ("fetch 404 Err", .systemRed, #selector(triggerFetchError))
            ]),
            makeButtonRow([
                ("XHR GET", .systemTeal, #selector(triggerXHR)),
                ("Save JSON Storage", .systemGreen, #selector(seedStorageJSON))
            ]),
            makeButtonRow([
                ("Set Cookie", .systemOrange, #selector(seedCookie)),
                ("Open Storage Sheet", .systemIndigo, #selector(openStorageSheet))
            ])
        ])
        stack.axis = .vertical
        stack.spacing = 10
        stack.translatesAutoresizingMaskIntoConstraints = false

        view.addSubview(stack)
        view.addSubview(wkWebView)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 12),
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),

            wkWebView.topAnchor.constraint(equalTo: stack.bottomAnchor, constant: 12),
            wkWebView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            wkWebView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            wkWebView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -12)
        ])

        let html = """
        <!doctype html>
        <html>
        <head><meta name="viewport" content="width=device-width, initial-scale=1.0"><title>Network & Storage Lab</title></head>
        <body style="font-family:-apple-system;padding:16px;">
          <h3>Network & Storage Lab</h3>
          <p id="log">Ready.</p>
        </body>
        </html>
        """
        wkWebView.loadHTMLString(html, baseURL: URL(string: "https://devtools.example.com/demo"))
    }

    private func makeButtonRow(_ items: [(String, UIColor, Selector)]) -> UIStackView {
        let row = UIStackView()
        row.axis = .horizontal
        row.distribution = .fillEqually
        row.spacing = 8
        for (title, color, action) in items {
            var cfg = UIButton.Configuration.filled()
            cfg.title = title
            cfg.baseBackgroundColor = color
            cfg.cornerStyle = .medium
            let btn = UIButton(configuration: cfg)
            btn.addTarget(self, action: action, for: .touchUpInside)
            row.addArrangedSubview(btn)
        }
        return row
    }

    private func runJS(_ js: String, status: String) {
        statusLabel.text = status
        webView?.evaluateJavaScript(js, completionHandler: nil)
    }

    @objc private func triggerFetchSuccess() {
        runJS(
            "fetch('https://jsonplaceholder.typicode.com/todos/1').then(r => r.json()).then(d => { document.getElementById('log').textContent = 'Fetched: ' + d.title; console.log(d); });",
            status: "Sent GET fetch -> jsonplaceholder.typicode.com/todos/1"
        )
    }

    @objc private func triggerFetchError() {
        runJS(
            "fetch('https://httpstat.us/500').catch(e => { document.getElementById('log').textContent = 'Fetch failed: ' + e; });",
            status: "Sent failing fetch -> check Network tab ERR badge"
        )
    }

    @objc private func triggerXHR() {
        runJS(
            "(function(){ var x = new XMLHttpRequest(); x.open('GET', 'https://jsonplaceholder.typicode.com/users/1'); x.onload = function(){ document.getElementById('log').textContent = 'XHR ' + x.status; }; x.send(); })();",
            status: "Sent GET XHR -> jsonplaceholder.typicode.com/users/1"
        )
    }

    @objc private func seedStorageJSON() {
        runJS(
            "localStorage.setItem('profile', JSON.stringify({ id: 101, name: 'Seungho', roles: ['ios', 'devtools'], updatedAt: new Date().toISOString() })); sessionStorage.setItem('step', 'checkout'); document.getElementById('log').textContent = 'Saved localStorage & sessionStorage';",
            status: "Saved JSON to localStorage ('profile') & sessionStorage ('step')"
        )
    }

    @objc private func seedCookie() {
        runJS(
            "document.cookie = 'inspector_demo_cookie=hello_ios15; path=/'; document.getElementById('log').textContent = 'Set cookie: inspector_demo_cookie';",
            status: "Set cookie 'inspector_demo_cookie' -> check Storage > Cookies"
        )
    }

    @objc private func openOverlay() { WebViewInspector.toggle() }

    @objc private func openNetworkSheet() {
        WebViewInspectorPanelViewController.presentSheet(from: self, initialTab: .network)
    }

    @objc private func openStorageSheet() {
        WebViewInspectorPanelViewController.presentSheet(from: self, initialTab: .storage)
    }
}

// MARK: - Theme, Language & Entry Trigger Demo (ConfigurationDemoViewController)

class ConfigurationDemoViewController: UIViewController {

    private let themeSegment = UISegmentedControl(items: ["Dark", "Light", "System"])
    private let langSegment = UISegmentedControl(items: ["한국어", "English", "日本語", "中文"])
    private let statusLabel = UILabel()
    private var selectedTheme: WebViewInspectorTheme {
        switch themeSegment.selectedSegmentIndex {
        case 1: return .light
        case 2: return .system
        default: return .dark
        }
    }
    private var selectedLocalization: WebViewInspectorLocalizations {
        switch langSegment.selectedSegmentIndex {
        case 1: return .english
        case 2: return .japanese
        case 3: return .chineseSimplified
        default: return .korean
        }
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Theme & Language Demo"
        view.backgroundColor = .systemBackground

        themeSegment.selectedSegmentIndex = 0
        langSegment.selectedSegmentIndex = 0
        themeSegment.addTarget(self, action: #selector(liveConfigChanged), for: .valueChanged)
        langSegment.addTarget(self, action: #selector(liveConfigChanged), for: .valueChanged)

        statusLabel.font = .systemFont(ofSize: 13)
        statusLabel.textColor = .secondaryLabel
        statusLabel.numberOfLines = 0
        statusLabel.text = "Switching theme or language updates mounted overlays live via setTheme / setLocalizations without losing state."

        let tapBox = UILabel()
        tapBox.text = "Tap here 5 times rapidly (within 2s)\nto trigger WebViewInspector"
        tapBox.numberOfLines = 2
        tapBox.textAlignment = .center
        tapBox.font = .systemFont(ofSize: 13, weight: .semibold)
        tapBox.backgroundColor = .secondarySystemBackground
        tapBox.layer.cornerRadius = 10
        tapBox.clipsToBounds = true
        tapBox.heightAnchor.constraint(equalToConstant: 64).isActive = true
        tapBox.addWebViewInspectorTapTrigger(tapCount: 5, window: 2.0, enabled: true) { [weak self] in
            self?.applyAndOpenSheet()
        }

        let openSheetBtn = makeActionButton(title: "Apply & Open Sheet Panel", color: .systemBlue, action: #selector(applyAndOpenSheet))
        let toggleFloatBtn = makeActionButton(title: "Toggle Floating Button", color: .systemPurple, action: #selector(toggleFloating))
        let seedLogsBtn = makeActionButton(title: "Seed Sample Console Logs", color: .systemTeal, action: #selector(seedSampleLogs))

        let stack = UIStackView(arrangedSubviews: [
            makeHeader("DevTools Theme"),
            themeSegment,
            makeHeader("Localization (8 Languages Supported)"),
            langSegment,
            openSheetBtn,
            toggleFloatBtn,
            seedLogsBtn,
            makeHeader("Hidden Gesture Trigger"),
            tapBox,
            statusLabel
        ])
        stack.axis = .vertical
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16),
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16)
        ])

        applyConfig()
    }

    private func makeHeader(_ text: String) -> UILabel {
        let lbl = UILabel()
        lbl.text = text
        lbl.font = .systemFont(ofSize: 13, weight: .semibold)
        lbl.textColor = .label
        return lbl
    }

    private func makeActionButton(title: String, color: UIColor, action: Selector) -> UIButton {
        var cfg = UIButton.Configuration.filled()
        cfg.title = title
        cfg.baseBackgroundColor = color
        cfg.cornerStyle = .medium
        let btn = UIButton(configuration: cfg)
        btn.addTarget(self, action: action, for: .touchUpInside)
        return btn
    }

    private func applyConfig() {
        if !WebViewInspector.isInitialized {
            WebViewInspector.initializeDevelopment(
                enableNetworkMonitoring: true,
                localizations: selectedLocalization,
                theme: selectedTheme
            )
        } else {
            WebViewInspector.setTheme(selectedTheme)
            WebViewInspector.setLocalizations(selectedLocalization)
        }
    }

    @objc private func liveConfigChanged() {
        applyConfig()
        let themeName = themeSegment.titleForSegment(at: themeSegment.selectedSegmentIndex) ?? ""
        let langName = langSegment.titleForSegment(at: langSegment.selectedSegmentIndex) ?? ""
        statusLabel.text = "Updated live -> Theme: \(themeName), Language: \(langName) (logs & WebViews preserved)."
    }

    @objc private func applyAndOpenSheet() {
        applyConfig()
        statusLabel.text = "Applied theme & localization. Presenting embedded panel..."
        WebViewInspectorPanelViewController.presentSheet(
            from: self,
            initialTab: .console
        )
    }

    @objc private func toggleFloating() {
        applyConfig()
        if WebViewInspector.isFloatingButtonVisible {
            WebViewInspector.hideFloatingButton()
            statusLabel.text = "Floating button hidden."
        } else {
            WebViewInspector.showFloatingButton(initialAlignment: .bottomRight)
            statusLabel.text = "Floating button shown at bottom-right."
        }
    }

    @objc private func seedSampleLogs() {
        applyConfig()
        WebViewInspector.addConsoleLogs("config-demo", messages: [
            WebViewInspectorConsoleMessage(webViewId: "config-demo", level: .info, message: "Theme & language preset applied"),
            WebViewInspectorConsoleMessage(webViewId: "config-demo", level: .log, message: ">> {\"theme\":\"\(themeSegment.titleForSegment(at: themeSegment.selectedSegmentIndex) ?? "")\",\"lang\":\"\(langSegment.titleForSegment(at: langSegment.selectedSegmentIndex) ?? "")\"}"),
            WebViewInspectorConsoleMessage(webViewId: "config-demo", level: .warning, message: "Sample warning log for filter chips"),
            WebViewInspectorConsoleMessage(webViewId: "config-demo", level: .error, message: "Sample error log for live error badges")
        ])
        statusLabel.text = "Added 4 sample logs. Open Sheet or Inspector to view."
    }
}

// MARK: - Error & JSON Tree Demo (ErrorHandlingDemoViewController)

class ErrorHandlingDemoViewController: UIViewController {

    private var webView: WKWebView?
    private let webViewId = "error-json-demo"
    private let statusLabel = UILabel()

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Error & JSON Tree Demo"
        view.backgroundColor = .systemBackground

        navigationItem.rightBarButtonItem = UIBarButtonItem(
            title: "Inspector",
            style: .done,
            target: self,
            action: #selector(toggleInspector)
        )

        WebViewInspector.initializeDevelopment(
            enableNetworkMonitoring: false,
            localizations: .current,
            theme: .system
        )

        let config = WKWebViewConfiguration()
        WebViewInspector.prepare(config, webViewId: webViewId, enableNetworkMonitoring: false)
        let wkWebView = WKWebView(frame: .zero, configuration: config)
        wkWebView.translatesAutoresizingMaskIntoConstraints = false
        webView = wkWebView
        wkWebView.registerInspector(id: webViewId, url: "https://error-demo.local/", observeURL: false)

        statusLabel.font = .monospacedSystemFont(ofSize: 12, weight: .regular)
        statusLabel.textColor = .secondaryLabel
        statusLabel.numberOfLines = 0
        statusLabel.text = "Test JSON Tree, >10KB lazy Parse JSON, Circular object, DOM query, and JS runtime errors."

        let stack = UIStackView(arrangedSubviews: [
            statusLabel,
            makeBtn("Nested JSON Tree", .systemBlue, #selector(runNestedJson)),
            makeBtn(">10 KB Large JSON (Lazy Parse)", .systemIndigo, #selector(runLargeJson)),
            makeBtn("Circular Reference Object (WeakSet)", .systemTeal, #selector(runCircular)),
            makeBtn("DOM Query (document.querySelectorAll)", .systemGreen, #selector(runDomQuery)),
            makeBtn("JS Runtime Error", .systemRed, #selector(runRuntimeError)),
            makeBtn("Open Inspector Overlay", .label, #selector(toggleInspector))
        ])
        stack.axis = .vertical
        stack.spacing = 10
        stack.translatesAutoresizingMaskIntoConstraints = false

        view.addSubview(stack)
        view.addSubview(wkWebView)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16),
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),

            wkWebView.topAnchor.constraint(equalTo: stack.bottomAnchor, constant: 12),
            wkWebView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            wkWebView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            wkWebView.heightAnchor.constraint(equalToConstant: 120)
        ])

        wkWebView.loadHTMLString(
            "<html><body style='font-family:-apple-system;padding:12px;'><p id='p1' class='lead'>First paragraph</p><p id='p2'>Second paragraph</p></body></html>",
            baseURL: URL(string: "https://error-demo.local/")
        )
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        webView?.unregisterInspector()
    }

    private func makeBtn(_ title: String, _ color: UIColor, _ action: Selector) -> UIButton {
        var cfg = UIButton.Configuration.filled()
        cfg.title = title
        cfg.baseBackgroundColor = color
        cfg.cornerStyle = .medium
        let btn = UIButton(configuration: cfg)
        btn.addTarget(self, action: action, for: .touchUpInside)
        return btn
    }

    private func exec(_ script: String, label: String) {
        statusLabel.text = "Executed: \(label)"
        Task {
            _ = try? await WebViewInspector.executeScript(script)
        }
    }

    @objc private func runNestedJson() {
        exec("({ app: 'WebViewInspector', version: '1.0.0', tabs: ['Console', 'Network', 'Storage', 'Info'], nested: { swift6: true, iosMin: 15 } })", label: "Nested JSON")
    }

    @objc private func runLargeJson() {
        let items = (0..<120).map { "{\"id\":\($0),\"title\":\"Item #\($0) payload for lazy JSON parsing test\"}" }.joined(separator: ",")
        let largePayload = "{\"count\":120,\"items\":[\(items)]}"
        WebViewInspector.addCustomConsoleLog(webViewId, level: .log, message: ">> \(largePayload)")
        statusLabel.text = "Logged \(largePayload.utf8.count / 1024) KB JSON -> tap 'Parse JSON' inside Console!"
    }

    @objc private func runCircular() {
        exec("const obj = { name: '순환 객체 테스트', ok: true }; obj.self = obj; return obj;", label: "Circular Object")
    }

    @objc private func runDomQuery() {
        exec("document.querySelectorAll('p')", label: "document.querySelectorAll('p')")
    }

    @objc private func runRuntimeError() {
        exec("nonExistentFunctionCall()", label: "Runtime ReferenceError")
    }

    @objc private func toggleInspector() { WebViewInspector.toggle() }
}

// MARK: - Performance Testing Demo (PerformanceTestingDemoViewController)

class PerformanceTestingDemoViewController: UIViewController {

    private let metricsLabel = UILabel()

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Performance Testing Demo"
        view.backgroundColor = .systemBackground

        navigationItem.rightBarButtonItem = UIBarButtonItem(
            title: "Inspector",
            style: .done,
            target: self,
            action: #selector(openInspector)
        )

        WebViewInspector.initializeDevelopment(
            maxConsoleLogCount: 1000,
            maxNetworkLogCount: 300,
            localizations: .current,
            theme: .system
        )

        metricsLabel.font = .monospacedSystemFont(ofSize: 12, weight: .regular)
        metricsLabel.textColor = .secondaryLabel
        metricsLabel.numberOfLines = 0
        metricsLabel.text = "Benchmark batch console ingestion, cached JSON scrolling, and network list rendering."

        let stack = UIStackView(arrangedSubviews: [
            metricsLabel,
            makeBtn("Batch Add 100 Console Logs", .systemBlue, #selector(add100Logs)),
            makeBtn("Batch Add 500 Console Logs (with JSON)", .systemIndigo, #selector(add500Logs)),
            makeBtn("Add 50 Network Requests", .systemTeal, #selector(add50NetworkLogs)),
            makeBtn("Clear All Logs", .systemRed, #selector(clearAll)),
            makeBtn("Open Inspector Overlay", .systemGreen, #selector(openInspector))
        ])
        stack.axis = .vertical
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16),
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16)
        ])
    }

    private func makeBtn(_ title: String, _ color: UIColor, _ action: Selector) -> UIButton {
        var cfg = UIButton.Configuration.filled()
        cfg.title = title
        cfg.baseBackgroundColor = color
        cfg.cornerStyle = .medium
        let btn = UIButton(configuration: cfg)
        btn.addTarget(self, action: action, for: .touchUpInside)
        return btn
    }

    @objc private func add100Logs() {
        insertBatch(count: 100)
    }

    @objc private func add500Logs() {
        insertBatch(count: 500)
    }

    private func insertBatch(count: Int) {
        let start = CFAbsoluteTimeGetCurrent()
        let levels: [WebViewInspectorConsoleLevel] = [.log, .info, .warning, .error, .debug]
        let batch: [WebViewInspectorConsoleMessage] = (1...count).map { idx in
            let level = levels[idx % levels.count]
            let msg = (idx % 4 == 0)
                ? ">> {\"index\":\(idx),\"status\":\"ok\",\"tags\":[\"perf\",\"cached\"]}"
                : "Perf log #\(idx) — smooth reusable cell scrolling"
            return WebViewInspectorConsoleMessage(webViewId: "perf", level: level, message: msg)
        }
        WebViewInspector.addConsoleLogs("perf", messages: batch)
        let elapsedMs = (CFAbsoluteTimeGetCurrent() - start) * 1000.0
        metricsLabel.text = String(
            format: "Inserted %d logs in a single batch in %.2f ms.\nTotal console logs: %d",
            count, elapsedMs, WebViewInspector.getConsoleLogs().count
        )
    }

    @objc private func add50NetworkLogs() {
        let start = CFAbsoluteTimeGetCurrent()
        let methods = ["GET", "POST", "PUT", "DELETE"]
        let impl = WebViewInspector.instance
        for idx in 1...50 {
            let isErr = (idx % 7 == 0)
            let isSlow = (idx % 9 == 0)
            impl.addNetworkLog(WebViewInspectorNetworkLog(
                webViewId: "perf",
                method: methods[idx % methods.count],
                url: "https://api.example.com/v1/items/\(idx)",
                type: idx % 2 == 0 ? "fetch" : "xhr",
                statusCode: isErr ? 500 : 200,
                durationMs: isSlow ? 3400 : (40 + idx * 3),
                responseBody: "{\"id\":\(idx),\"ok\":\(!isErr)}"
            ))
        }
        let elapsedMs = (CFAbsoluteTimeGetCurrent() - start) * 1000.0
        metricsLabel.text = String(
            format: "Added 50 network logs in %.2f ms.\nTotal network logs: %d",
            elapsedMs, WebViewInspector.getNetworkLogs().count
        )
    }

    @objc private func clearAll() {
        WebViewInspector.clearConsoleLogs()
        WebViewInspector.clearNetworkLogs()
        metricsLabel.text = "Cleared all console and network logs."
    }

    @objc private func openInspector() {
        WebViewInspector.show()
    }
}

// MARK: - Element Inspector Lab Demo (ElementInspectorDemoViewController)

class ElementInspectorDemoViewController: UIViewController {

    private var webView: WKWebView!
    private let webViewId = "elements_lab"

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Element Inspector Lab"
        view.backgroundColor = .systemBackground

        if !WebViewInspector.isInitialized {
            WebViewInspector.initializeDevelopment()
        }

        let pickItem = UIBarButtonItem(
            image: UIImage(systemName: "scope"),
            style: .plain,
            target: self,
            action: #selector(startPickerTapped)
        )
        let toggleItem = UIBarButtonItem(
            image: UIImage(systemName: "ladybug"),
            style: .plain,
            target: self,
            action: #selector(toggleInspectorTapped)
        )
        navigationItem.rightBarButtonItems = [toggleItem, pickItem]

        let config = WKWebViewConfiguration()
        WebViewInspector.prepare(config, webViewId: webViewId)
        webView = WKWebView(frame: .zero, configuration: config)
        webView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(webView)

        NSLayoutConstraint.activate([
            webView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            webView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            webView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        webView.registerInspector(id: webViewId, url: "https://elements-demo.local/")
        loadLabHTML()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        if isMovingFromParent {
            Task {
                await WebViewInspector.stopElementPicker(clearHighlight: true)
            }
            webView.unregisterInspector()
        }
    }

    @objc private func startPickerTapped() {
        WebViewInspector.show()
        Task {
            await WebViewInspector.startElementPicker(webViewId: webViewId)
        }
    }

    @objc private func toggleInspectorTapped() {
        WebViewInspector.toggle()
    }

    private func loadLabHTML() {
        let html = """
        <!DOCTYPE html>
        <html lang="en">
        <head>
          <meta charset="utf-8">
          <meta name="viewport" content="width=device-width, initial-scale=1.0">
          <style>
            * { box-sizing: border-box; }
            body {
              margin: 0;
              padding: 18px;
              font-family: -apple-system, BlinkMacSystemFont, sans-serif;
              background: #F8FAFC;
              color: #0F172A;
            }
            .hero-card {
              background: #FFFFFF;
              border: 1px solid #E2E8F0;
              border-radius: 14px;
              padding: 18px;
              margin-bottom: 16px;
              box-shadow: 0 4px 14px rgba(15, 23, 42, 0.06);
            }
            .badge {
              display: inline-block;
              padding: 4px 10px;
              border-radius: 999px;
              background: #DBEAFE;
              color: #1D4ED8;
              font-size: 12px;
              font-weight: 700;
              margin-bottom: 8px;
            }
            .action-row {
              display: flex;
              gap: 10px;
              margin-top: 14px;
            }
            .btn {
              padding: 10px 16px;
              border-radius: 8px;
              border: none;
              font-size: 14px;
              font-weight: 600;
              cursor: pointer;
            }
            .btn-primary {
              background: #2563EB;
              color: #FFFFFF;
            }
            .btn-secondary {
              background: #E2E8F0;
              color: #1E293B;
            }
            .metrics-grid {
              display: grid;
              grid-template-columns: 1fr 1fr;
              gap: 12px;
              margin-bottom: 16px;
            }
            .metric-card {
              background: #FFFFFF;
              border: 1px solid #E2E8F0;
              border-radius: 12px;
              padding: 14px;
            }
            .metric-label { font-size: 12px; color: #64748B; }
            .metric-value { font-size: 22px; font-weight: 700; margin-top: 4px; }
          </style>
        </head>
        <body>
          <section id="hero" class="hero-card">
            <span class="badge">v2.0.0 Element Lab</span>
            <h2 id="hero-title" style="margin: 4px 0 6px;">Interactive DOM Inspector</h2>
            <p id="hero-desc" style="margin: 0; color: #475569; font-size: 14px;">
              Tap the target icon above or "Pick Element" in the Elements tab to inspect Box Model, Shadow DOM, and edit live DOM nodes.
            </p>
            <div class="action-row">
              <button id="buy-btn" class="btn btn-primary" data-action="purchase">Primary Button</button>
              <button id="reset-btn" class="btn btn-secondary">Secondary</button>
            </div>
          </section>

          <div class="metrics-grid">
            <div id="metric-latency" class="metric-card">
              <div class="metric-label">Latency</div>
              <div class="metric-value" style="color: #16A34A;">42 ms</div>
            </div>
            <div id="metric-status" class="metric-card">
              <div class="metric-label">Status</div>
              <div class="metric-value" style="color: #2563EB;">Healthy</div>
            </div>
          </div>

          <shadow-demo-card id="shadow-host"></shadow-demo-card>

          <script>
            class ShadowDemoCard extends HTMLElement {
              constructor() {
                super();
                const root = this.attachShadow({ mode: 'open' });
                root.innerHTML = `
                  <div id="shadow-inner" style="background:#FFFFFF;border:1px dashed #6366F1;border-radius:12px;padding:14px;">
                    <strong id="shadow-title" style="color:#4F46E5;display:block;margin-bottom:4px;">Open Shadow DOM Component</strong>
                    <span id="shadow-text" style="font-size:13px;color:#475569;">Pick elements inside this shadow root and test Delete + Undo!</span>
                  </div>
                `;
              }
            }
            customElements.define('shadow-demo-card', ShadowDemoCard);

            document.getElementById('buy-btn').addEventListener('click', function() {
              console.log('Primary button clicked');
            });
            document.getElementById('reset-btn').addEventListener('click', function() {
              location.reload();
            });
          </script>
        </body>
        </html>
        """
        webView.loadHTMLString(html, baseURL: URL(string: "https://elements-demo.local/"))
    }
}
