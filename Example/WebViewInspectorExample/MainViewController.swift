//
//  MainViewController.swift
//  WebViewInspectorExample
//
//  Main view controller demonstrating WebViewInspector features
//

import UIKit
import WebKit
import WebViewInspector

class MainViewController: UIViewController {

    // MARK: - Properties

    private let tableView = UITableView(frame: .zero, style: .insetGrouped)

    private let demoSections: [(title: String, items: [DemoItem])] = [
        ("Basic Demos", [
            DemoItem(title: "Single WebView", subtitle: "Basic inspector setup", action: .singleWebView),
            DemoItem(title: "Multiple WebViews", subtitle: "Multi-tab interface", action: .multipleWebViews),
            DemoItem(title: "Console Logging", subtitle: "Real-time console monitoring", action: .consoleLogging),
            DemoItem(title: "JavaScript Execution", subtitle: "Execute custom scripts", action: .scriptExecution)
        ]),
        ("Advanced Features", [
            DemoItem(title: "Script History", subtitle: "Persistent script management", action: .scriptHistory),
            DemoItem(title: "Configuration Demo", subtitle: "Different config options", action: .configurationDemo),
            DemoItem(title: "Error Handling", subtitle: "Error scenarios and recovery", action: .errorHandling),
            DemoItem(title: "Performance Testing", subtitle: "Inspector performance metrics", action: .performanceTesting)
        ]),
        ("Inspector Controls", [
            DemoItem(title: "Show Inspector", subtitle: "Display the inspector overlay", action: .showInspector),
            DemoItem(title: "Hide Inspector", subtitle: "Hide the inspector overlay", action: .hideInspector),
            DemoItem(title: "Toggle Inspector", subtitle: "Toggle inspector visibility", action: .toggleInspector),
            DemoItem(title: "Clear Console", subtitle: "Clear all console logs", action: .clearConsole)
        ])
    ]

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupTableView()
    }

    // MARK: - Setup

    private func setupUI() {
        title = "WebView Inspector Demo"
        view.backgroundColor = UIColor.systemGroupedBackground

        // Add inspector toggle button
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            title: "Inspector",
            style: .plain,
            target: self,
            action: #selector(toggleInspectorTapped)
        )

        // Add info button
        navigationItem.leftBarButtonItem = UIBarButtonItem(
            image: UIImage(systemName: "info.circle"),
            style: .plain,
            target: self,
            action: #selector(showInfoTapped)
        )
    }

    private func setupTableView() {
        tableView.delegate = self
        tableView.dataSource = self
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "DemoCell")
        tableView.translatesAutoresizingMaskIntoConstraints = false

        view.addSubview(tableView)

        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }

    // MARK: - Actions

    @objc private func toggleInspectorTapped() {
        WebViewInspector.toggle()
        print("Inspector toggle tapped")
    }

    @objc private func showInfoTapped() {
        let alertController = UIAlertController(
            title: "WebView Inspector Demo",
            message: """
            This app demonstrates the WebViewInspector library features:

            • Real-time console monitoring
            • JavaScript execution
            • Script history management
            • Multi-WebView support
            • Draggable inspector interface

            Tap 'Inspector' to toggle the inspector overlay.
            """,
            preferredStyle: .alert
        )

        alertController.addAction(UIAlertAction(title: "Got it!", style: .default))
        present(alertController, animated: true)
    }

    private func performDemoAction(_ action: DemoAction) {
        switch action {
        case .singleWebView:
            presentSingleWebViewDemo()
        case .multipleWebViews:
            presentMultipleWebViewsDemo()
        case .consoleLogging:
            presentConsoleLoggingDemo()
        case .scriptExecution:
            presentScriptExecutionDemo()
        case .scriptHistory:
            presentScriptHistoryDemo()
        case .configurationDemo:
            presentConfigurationDemo()
        case .errorHandling:
            presentErrorHandlingDemo()
        case .performanceTesting:
            presentPerformanceTestingDemo()
        case .showInspector:
            WebViewInspector.show()
            print("Show inspector")
        case .hideInspector:
            WebViewInspector.hide()
            print("Hide inspector")
        case .toggleInspector:
            WebViewInspector.toggle()
            print("Toggle inspector")
        case .clearConsole:
            WebViewInspector.clearConsoleLogs()
            print("Clear console")
        }
    }

    // MARK: - Demo Presentations

    private func presentSingleWebViewDemo() {
        let demoVC = SingleWebViewDemoViewController()
        navigationController?.pushViewController(demoVC, animated: true)
    }

    private func presentMultipleWebViewsDemo() {
        let demoVC = MultipleWebViewsDemoViewController()
        navigationController?.pushViewController(demoVC, animated: true)
    }

    private func presentConsoleLoggingDemo() {
        let demoVC = ConsoleLoggingDemoViewController()
        navigationController?.pushViewController(demoVC, animated: true)
    }

    private func presentScriptExecutionDemo() {
        let demoVC = ScriptExecutionDemoViewController()
        navigationController?.pushViewController(demoVC, animated: true)
    }

    private func presentScriptHistoryDemo() {
        let demoVC = ScriptHistoryDemoViewController()
        navigationController?.pushViewController(demoVC, animated: true)
    }

    private func presentConfigurationDemo() {
        let demoVC = ConfigurationDemoViewController()
        navigationController?.pushViewController(demoVC, animated: true)
    }

    private func presentErrorHandlingDemo() {
        let demoVC = ErrorHandlingDemoViewController()
        navigationController?.pushViewController(demoVC, animated: true)
    }

    private func presentPerformanceTestingDemo() {
        let demoVC = PerformanceTestingDemoViewController()
        navigationController?.pushViewController(demoVC, animated: true)
    }
}

// MARK: - TableView DataSource & Delegate

extension MainViewController: UITableViewDataSource, UITableViewDelegate {

    func numberOfSections(in tableView: UITableView) -> Int {
        return demoSections.count
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return demoSections[section].items.count
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        return demoSections[section].title
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "DemoCell", for: indexPath)
        let item = demoSections[indexPath.section].items[indexPath.row]

        cell.textLabel?.text = item.title
        cell.detailTextLabel?.text = item.subtitle
        cell.accessoryType = .disclosureIndicator

        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let item = demoSections[indexPath.section].items[indexPath.row]
        performDemoAction(item.action)
    }
}

// MARK: - Demo Models

struct DemoItem {
    let title: String
    let subtitle: String
    let action: DemoAction
}

enum DemoAction {
    case singleWebView
    case multipleWebViews
    case consoleLogging
    case scriptExecution
    case scriptHistory
    case configurationDemo
    case errorHandling
    case performanceTesting
    case showInspector
    case hideInspector
    case toggleInspector
    case clearConsole
}