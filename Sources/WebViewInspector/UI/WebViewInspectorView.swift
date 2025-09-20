//
//  WebViewInspectorView.swift
//  WebViewInspector
//
//  Main inspector UI view with all components
//

#if canImport(UIKit)
import UIKit

/// Main inspector view containing all UI components
public class WebViewInspectorView: UIView {

    // MARK: - Properties

    private weak var inspector: WebViewInspectorImpl?
    weak var delegate: WebViewInspectorViewDelegate?

    // UI Components
    private var headerView: UIView!
    private var titleLabel: UILabel!
    private var minimizeButton: UIButton!
    private var mediumButton: UIButton!
    private var maximizeButton: UIButton!
    private var closeButton: UIButton!
    private var headerButtonStack: UIStackView!
    private var headerLeadingStack: UIStackView!
    private var headerLeadingLeadingConstraint: NSLayoutConstraint!
    private var headerLeadingCenterConstraint: NSLayoutConstraint!
    private var minimalRestoreButton: UIButton!
    private var minimalRestoreButtonWidthConstraint: NSLayoutConstraint!
    private var minimalRestoreButtonHeightConstraint: NSLayoutConstraint!

    private var webViewSelectorContainer: UIView!
    private var webViewSelectorButton: UIButton!
    private var webViewDropdownMenu: UIMenu?

    private var consoleContainer: UIView!
    private var consoleTextView: UITextView!
    private var clearButton: UIButton!

    private var inputContainer: UIView!
    private var scriptTextView: UITextView!
    private var executeButton: UIButton!
    private var historyButton: UIButton!

    private var currentSizeMode: WebViewInspectorSizeMode = .medium

    // Constraints
    private var headerHeightConstraint: NSLayoutConstraint!

    // Script history
    private let historyController = WebViewInspectorScriptHistoryController()

    // MARK: - Initialization

    public init(inspector: WebViewInspectorImpl) {
        self.inspector = inspector
        super.init(frame: .zero)
        setupView()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Setup

    private func setupView() {
        backgroundColor = WebViewInspectorColors.background

        setupHeader()
        setupWebViewSelector()
        setupConsoleView()
        setupInputView()
        setupConstraints()
        updateForSizeMode(.medium)
    }

    private func setupHeader() {
        headerView = UIView()
        headerView.backgroundColor = WebViewInspectorColors.headerBackground
        headerView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(headerView)

        // Primary icon button used in all modes
        minimalRestoreButton = UIButton(type: .custom)
        let symbolConfig = UIImage.SymbolConfiguration(pointSize: 20, weight: .medium)
        if let iconImage = UIImage(systemName: "macwindow", withConfiguration: symbolConfig) {
            minimalRestoreButton.setImage(iconImage.withRenderingMode(.alwaysTemplate), for: .normal)
        }
        minimalRestoreButton.tintColor = WebViewInspectorColors.text
        minimalRestoreButton.backgroundColor = .clear
        minimalRestoreButton.accessibilityLabel = "Toggle inspector size"
        minimalRestoreButton.contentEdgeInsets = UIEdgeInsets(top: 4, left: 4, bottom: 4, right: 4)
        minimalRestoreButton.translatesAutoresizingMaskIntoConstraints = false
        minimalRestoreButton.imageView?.contentMode = .scaleAspectFit
        minimalRestoreButton.addTarget(self, action: #selector(minimalRestoreButtonTapped), for: .touchUpInside)
        minimalRestoreButton.layer.cornerRadius = 8
        minimalRestoreButton.clipsToBounds = true
        minimalRestoreButton.adjustsImageWhenHighlighted = false
        minimalRestoreButton.contentVerticalAlignment = .center
        minimalRestoreButton.contentHorizontalAlignment = .center

        // Title
        titleLabel = UILabel()
        titleLabel.text = "WebView Inspector"
        titleLabel.textColor = WebViewInspectorColors.text
        titleLabel.font = UIFont.systemFont(ofSize: WebViewInspectorConstants.defaultFontSize, weight: .semibold)
        titleLabel.translatesAutoresizingMaskIntoConstraints = false

        headerLeadingStack = UIStackView(arrangedSubviews: [minimalRestoreButton, titleLabel])
        headerLeadingStack.axis = .horizontal
        headerLeadingStack.alignment = .center
        headerLeadingStack.distribution = .fill
        headerLeadingStack.spacing = 8
        headerLeadingStack.translatesAutoresizingMaskIntoConstraints = false
        headerView.addSubview(headerLeadingStack)

        // Header control buttons
        minimizeButton = createHeaderButton(title: "−", action: #selector(minimizeButtonTapped))
        mediumButton = createHeaderButton(title: "□", action: #selector(mediumButtonTapped))
        maximizeButton = createHeaderButton(title: "⊡", action: #selector(maximizeButtonTapped))
        closeButton = createHeaderButton(title: "×", action: #selector(closeButtonTapped))

        headerButtonStack = UIStackView(arrangedSubviews: [minimizeButton, mediumButton, maximizeButton, closeButton])
        headerButtonStack.axis = .horizontal
        headerButtonStack.spacing = 8
        headerButtonStack.translatesAutoresizingMaskIntoConstraints = false
        headerView.addSubview(headerButtonStack)

        minimalRestoreButton.setContentHuggingPriority(.required, for: .horizontal)
        minimalRestoreButton.setContentHuggingPriority(.required, for: .vertical)
        minimalRestoreButton.setContentCompressionResistancePriority(.required, for: .vertical)
        titleLabel.setContentHuggingPriority(.defaultHigh, for: .horizontal)
        headerLeadingStack.setContentCompressionResistancePriority(.defaultHigh, for: .horizontal)

        minimalRestoreButtonWidthConstraint = minimalRestoreButton.widthAnchor.constraint(equalToConstant: 32)
        minimalRestoreButtonHeightConstraint = minimalRestoreButton.heightAnchor.constraint(equalToConstant: 32)
        minimalRestoreButtonWidthConstraint.isActive = true
        minimalRestoreButtonHeightConstraint.isActive = true

        headerLeadingLeadingConstraint = headerLeadingStack.leadingAnchor.constraint(equalTo: headerView.leadingAnchor, constant: WebViewInspectorConstants.defaultPadding)
        headerLeadingCenterConstraint = headerLeadingStack.centerXAnchor.constraint(equalTo: headerView.centerXAnchor)
        headerLeadingCenterConstraint.isActive = false
        headerLeadingLeadingConstraint.isActive = true

        NSLayoutConstraint.activate([
            headerLeadingStack.centerYAnchor.constraint(equalTo: headerView.centerYAnchor),
            headerButtonStack.centerYAnchor.constraint(equalTo: headerView.centerYAnchor),
            headerButtonStack.trailingAnchor.constraint(equalTo: headerView.trailingAnchor, constant: -WebViewInspectorConstants.defaultPadding)
        ])
    }

    private func createHeaderButton(title: String, action: Selector) -> UIButton {
        let button = UIButton(type: .system)
        button.setTitle(title, for: .normal)
        button.setTitleColor(WebViewInspectorColors.text, for: .normal)
        button.setTitleColor(WebViewInspectorColors.text.withAlphaComponent(0.3), for: .disabled)
        button.titleLabel?.font = UIFont.systemFont(ofSize: WebViewInspectorConstants.defaultFontSize, weight: .bold)
        button.backgroundColor = WebViewInspectorColors.buttonBackground
        button.layer.cornerRadius = 4
        button.addTarget(self, action: action, for: .touchUpInside)
        button.translatesAutoresizingMaskIntoConstraints = false

        // Ensure button receives touch events
        button.isUserInteractionEnabled = true
        button.isExclusiveTouch = true

        NSLayoutConstraint.activate([
            button.widthAnchor.constraint(equalToConstant: 24),
            button.heightAnchor.constraint(equalToConstant: 24)
        ])

        return button
    }

    private func setupWebViewSelector() {
        webViewSelectorContainer = UIView()
        webViewSelectorContainer.backgroundColor = WebViewInspectorColors.background
        webViewSelectorContainer.translatesAutoresizingMaskIntoConstraints = false
        addSubview(webViewSelectorContainer)

        webViewSelectorButton = UIButton(type: .system)
        webViewSelectorButton.setTitle("No WebViews", for: .normal)
        webViewSelectorButton.setTitleColor(WebViewInspectorColors.text, for: .normal)
        webViewSelectorButton.titleLabel?.font = UIFont.systemFont(ofSize: WebViewInspectorConstants.smallFontSize)
        webViewSelectorButton.backgroundColor = WebViewInspectorColors.inputBackground
        webViewSelectorButton.layer.cornerRadius = 4
        webViewSelectorButton.contentHorizontalAlignment = .left
        webViewSelectorButton.contentEdgeInsets = UIEdgeInsets(top: 4, left: 8, bottom: 4, right: 8)
        webViewSelectorButton.translatesAutoresizingMaskIntoConstraints = false

        if #available(iOS 14.0, *) {
            webViewSelectorButton.addTarget(self, action: #selector(showWebViewSelector), for: .touchUpInside)
        }

        webViewSelectorContainer.addSubview(webViewSelectorButton)

        updateWebViewSelector()
    }

    private func setupConsoleView() {
        consoleContainer = UIView()
        consoleContainer.backgroundColor = WebViewInspectorColors.background
        consoleContainer.translatesAutoresizingMaskIntoConstraints = false
        addSubview(consoleContainer)

        // Console text view
        consoleTextView = UITextView()
        consoleTextView.backgroundColor = UIColor.black
        consoleTextView.textColor = WebViewInspectorColors.text
        consoleTextView.font = UIFont.monospacedSystemFont(ofSize: WebViewInspectorConstants.verySmallFontSize, weight: .regular)
        consoleTextView.isEditable = false
        consoleTextView.isScrollEnabled = true
        consoleTextView.layer.cornerRadius = 4
        consoleTextView.translatesAutoresizingMaskIntoConstraints = false
        consoleContainer.addSubview(consoleTextView)

        // Clear button
        clearButton = UIButton(type: .system)
        clearButton.setTitle("Clear", for: .normal)
        clearButton.setTitleColor(WebViewInspectorColors.text, for: .normal)
        clearButton.titleLabel?.font = UIFont.systemFont(ofSize: WebViewInspectorConstants.smallFontSize)
        clearButton.backgroundColor = WebViewInspectorColors.buttonBackground
        clearButton.layer.cornerRadius = 4
        clearButton.addTarget(self, action: #selector(clearConsoleButtonTapped), for: .touchUpInside)
        clearButton.translatesAutoresizingMaskIntoConstraints = false
        consoleContainer.addSubview(clearButton)
    }

    private func setupInputView() {
        inputContainer = UIView()
        inputContainer.backgroundColor = WebViewInspectorColors.background
        inputContainer.translatesAutoresizingMaskIntoConstraints = false
        addSubview(inputContainer)

        // Script input text view
        scriptTextView = UITextView()
        scriptTextView.backgroundColor = WebViewInspectorColors.inputBackground
        scriptTextView.textColor = WebViewInspectorColors.inputText
        scriptTextView.font = UIFont.monospacedSystemFont(ofSize: WebViewInspectorConstants.smallFontSize, weight: .regular)
        scriptTextView.layer.cornerRadius = 4
        scriptTextView.layer.borderWidth = 1
        scriptTextView.layer.borderColor = WebViewInspectorColors.separator.cgColor
        scriptTextView.text = "console.log('Hello from Inspector!');"
        scriptTextView.translatesAutoresizingMaskIntoConstraints = false
        inputContainer.addSubview(scriptTextView)

        // Execute button
        executeButton = UIButton(type: .system)
        executeButton.setTitle("Execute", for: .normal)
        executeButton.setTitleColor(WebViewInspectorColors.text, for: .normal)
        executeButton.titleLabel?.font = UIFont.systemFont(ofSize: WebViewInspectorConstants.smallFontSize, weight: .semibold)
        executeButton.backgroundColor = WebViewInspectorColors.buttonBackground
        executeButton.layer.cornerRadius = 4
        executeButton.addTarget(self, action: #selector(executeButtonTapped), for: .touchUpInside)
        executeButton.translatesAutoresizingMaskIntoConstraints = false
        inputContainer.addSubview(executeButton)

        // History button
        historyButton = UIButton(type: .system)
        historyButton.setTitle("History", for: .normal)
        historyButton.setTitleColor(WebViewInspectorColors.text, for: .normal)
        historyButton.titleLabel?.font = UIFont.systemFont(ofSize: WebViewInspectorConstants.smallFontSize)
        historyButton.backgroundColor = WebViewInspectorColors.buttonBackground
        historyButton.layer.cornerRadius = 4
        historyButton.addTarget(self, action: #selector(historyButtonTapped), for: .touchUpInside)
        historyButton.translatesAutoresizingMaskIntoConstraints = false
        inputContainer.addSubview(historyButton)
    }

    private func setupConstraints() {
        // Header constraints - height will be adjusted in updateForSizeMode
        headerHeightConstraint = headerView.heightAnchor.constraint(equalToConstant: WebViewInspectorConstants.headerHeight)

        NSLayoutConstraint.activate([
            headerView.topAnchor.constraint(equalTo: topAnchor),
            headerView.leadingAnchor.constraint(equalTo: leadingAnchor),
            headerView.trailingAnchor.constraint(equalTo: trailingAnchor),
            headerHeightConstraint
        ])

        // WebView selector constraints
        NSLayoutConstraint.activate([
            webViewSelectorContainer.topAnchor.constraint(equalTo: headerView.bottomAnchor),
            webViewSelectorContainer.leadingAnchor.constraint(equalTo: leadingAnchor),
            webViewSelectorContainer.trailingAnchor.constraint(equalTo: trailingAnchor),
            webViewSelectorContainer.heightAnchor.constraint(equalToConstant: 40),

            webViewSelectorButton.topAnchor.constraint(equalTo: webViewSelectorContainer.topAnchor, constant: 4),
            webViewSelectorButton.leadingAnchor.constraint(equalTo: webViewSelectorContainer.leadingAnchor, constant: WebViewInspectorConstants.defaultPadding),
            webViewSelectorButton.trailingAnchor.constraint(equalTo: webViewSelectorContainer.trailingAnchor, constant: -WebViewInspectorConstants.defaultPadding),
            webViewSelectorButton.bottomAnchor.constraint(equalTo: webViewSelectorContainer.bottomAnchor, constant: -4)
        ])

        // Console constraints
        NSLayoutConstraint.activate([
            consoleContainer.topAnchor.constraint(equalTo: webViewSelectorContainer.bottomAnchor),
            consoleContainer.leadingAnchor.constraint(equalTo: leadingAnchor),
            consoleContainer.trailingAnchor.constraint(equalTo: trailingAnchor),

            consoleTextView.topAnchor.constraint(equalTo: consoleContainer.topAnchor, constant: 4),
            consoleTextView.leadingAnchor.constraint(equalTo: consoleContainer.leadingAnchor, constant: WebViewInspectorConstants.defaultPadding),
            consoleTextView.trailingAnchor.constraint(equalTo: consoleContainer.trailingAnchor, constant: -WebViewInspectorConstants.defaultPadding),
            consoleTextView.bottomAnchor.constraint(equalTo: clearButton.topAnchor, constant: -4),

            clearButton.leadingAnchor.constraint(equalTo: consoleContainer.leadingAnchor, constant: WebViewInspectorConstants.defaultPadding),
            clearButton.bottomAnchor.constraint(equalTo: consoleContainer.bottomAnchor, constant: -4),
            clearButton.heightAnchor.constraint(equalToConstant: 30),
            clearButton.widthAnchor.constraint(equalToConstant: 60)
        ])

        // Input constraints
        NSLayoutConstraint.activate([
            inputContainer.topAnchor.constraint(equalTo: consoleContainer.bottomAnchor),
            inputContainer.leadingAnchor.constraint(equalTo: leadingAnchor),
            inputContainer.trailingAnchor.constraint(equalTo: trailingAnchor),
            inputContainer.bottomAnchor.constraint(equalTo: bottomAnchor),
            inputContainer.heightAnchor.constraint(greaterThanOrEqualToConstant: 80),

            scriptTextView.topAnchor.constraint(equalTo: inputContainer.topAnchor, constant: 4),
            scriptTextView.leadingAnchor.constraint(equalTo: inputContainer.leadingAnchor, constant: WebViewInspectorConstants.defaultPadding),
            scriptTextView.trailingAnchor.constraint(equalTo: inputContainer.trailingAnchor, constant: -WebViewInspectorConstants.defaultPadding),
            scriptTextView.heightAnchor.constraint(greaterThanOrEqualToConstant: WebViewInspectorConstants.scriptInputMinHeight),
            scriptTextView.heightAnchor.constraint(lessThanOrEqualToConstant: WebViewInspectorConstants.scriptInputMaxHeight),

            executeButton.topAnchor.constraint(equalTo: scriptTextView.bottomAnchor, constant: 4),
            executeButton.trailingAnchor.constraint(equalTo: inputContainer.trailingAnchor, constant: -WebViewInspectorConstants.defaultPadding),
            executeButton.bottomAnchor.constraint(equalTo: inputContainer.bottomAnchor, constant: -4),
            executeButton.heightAnchor.constraint(equalToConstant: 30),
            executeButton.widthAnchor.constraint(equalToConstant: 70),

            historyButton.topAnchor.constraint(equalTo: scriptTextView.bottomAnchor, constant: 4),
            historyButton.trailingAnchor.constraint(equalTo: executeButton.leadingAnchor, constant: -8),
            historyButton.bottomAnchor.constraint(equalTo: inputContainer.bottomAnchor, constant: -4),
            historyButton.heightAnchor.constraint(equalToConstant: 30),
            historyButton.widthAnchor.constraint(equalToConstant: 60)
        ])
    }

    // MARK: - Public Methods

    public func updateConsoleLogs() {
        guard let inspector = inspector else { return }

        let logs = inspector.getConsoleLogs()
        let logText = logs.map { $0.displayString }.joined(separator: "\n")

        DispatchQueue.main.async {
            self.consoleTextView.text = logText

            // Scroll to bottom
            if !logText.isEmpty {
                let bottom = NSMakeRange(self.consoleTextView.text.count - 1, 1)
                self.consoleTextView.scrollRangeToVisible(bottom)
            }
        }
    }

    public func updateWebViewSelector() {
        guard let inspector = inspector else { return }

        let webViews = inspector.getRegisteredWebViews()

        if webViews.isEmpty {
            webViewSelectorButton.setTitle("No WebViews", for: .normal)
        } else if let activeWebView = webViews.first(where: { $0.isActive }) {
            let title = "\(activeWebView.id) • \(activeWebView.url ?? "No URL")"
            webViewSelectorButton.setTitle(title, for: .normal)
        } else {
            webViewSelectorButton.setTitle("\(webViews.count) WebViews", for: .normal)
        }

        // Update dropdown menu for iOS 14+
        if #available(iOS 14.0, *) {
            updateWebViewDropdown(webViews)
        }
    }

    public func updateForSizeMode(_ sizeMode: WebViewInspectorSizeMode) {
        currentSizeMode = sizeMode

        // Keep all buttons enabled but change visual appearance
        minimizeButton.isEnabled = true
        mediumButton.isEnabled = true
        maximizeButton.isEnabled = true

        // Ensure all buttons maintain user interaction in minimal mode
        minimizeButton.isUserInteractionEnabled = true
        mediumButton.isUserInteractionEnabled = true
        maximizeButton.isUserInteractionEnabled = true
        closeButton.isUserInteractionEnabled = true

        // Update button appearance for current state (visual feedback only)
        minimizeButton.alpha = (sizeMode == .minimal) ? 0.3 : 1.0
        mediumButton.alpha = (sizeMode == .medium) ? 0.3 : 1.0
        maximizeButton.alpha = (sizeMode == .maximized) ? 0.3 : 1.0

        switch sizeMode {
        case .minimal:
            // Only hide content components - don't modify anything in the header
            webViewSelectorContainer.isHidden = true
            consoleContainer.isHidden = true
            inputContainer.isHidden = true

        case .medium:
            // Show all content components - header stays as is
            webViewSelectorContainer.isHidden = false
            consoleContainer.isHidden = false
            inputContainer.isHidden = false

        case .maximized:
            // Show all content components - header stays as is
            webViewSelectorContainer.isHidden = false
            consoleContainer.isHidden = false
            inputContainer.isHidden = false
        }

        // Header remains unchanged regardless of size mode

        setNeedsLayout()
        layoutIfNeeded()
    }

    // MARK: - Private Methods

    @available(iOS 14.0, *)
    private func updateWebViewDropdown(_ webViews: [WebViewInspectorInstance]) {
        var actions: [UIAction] = []

        for webView in webViews {
            let title = "\(webView.id) • \(webView.url ?? "No URL")"
            let action = UIAction(title: title, state: webView.isActive ? .on : .off) { _ in
                self.inspector?.setActiveWebView(webView.id)
                self.updateWebViewSelector()
            }
            actions.append(action)
        }

        if actions.isEmpty {
            actions.append(UIAction(title: "No WebViews", attributes: .disabled) { _ in })
        }

        webViewDropdownMenu = UIMenu(title: "Select WebView", children: actions)
        webViewSelectorButton.menu = webViewDropdownMenu
        webViewSelectorButton.showsMenuAsPrimaryAction = true
    }

    // MARK: - Actions

    @objc private func minimizeButtonTapped() {
        delegate?.inspectorViewDidRequestSizeChange(.minimal)
    }

    @objc private func mediumButtonTapped() {
        delegate?.inspectorViewDidRequestSizeChange(.medium)
    }

    @objc private func maximizeButtonTapped() {
        delegate?.inspectorViewDidRequestSizeChange(.maximized)
    }

    @objc private func minimalRestoreButtonTapped() {
        if currentSizeMode == .minimal {
            delegate?.inspectorViewDidRequestRestoreFromMinimal()
        } else {
            delegate?.inspectorViewDidRequestSizeChange(.minimal)
        }
    }

    @objc private func closeButtonTapped() {
        delegate?.inspectorViewDidRequestClose()
    }

    @objc private func showWebViewSelector() {
        // Fallback for iOS < 14.0
        updateWebViewSelector()
    }

    @objc private func clearConsoleButtonTapped() {
        inspector?.clearConsoleLogs()
    }

    @objc private func executeButtonTapped() {
        let script = scriptTextView.text ?? ""
        guard !script.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }

        Task {
            do {
                _ = try await inspector?.executeScript(script)
            } catch {
                print("Script execution error: \(error.localizedDescription)")
            }
        }
    }

    @objc private func historyButtonTapped() {
        showScriptHistory()
    }

    private func showScriptHistory() {
        let alertController = UIAlertController(title: "Script History", message: "Select a script to execute", preferredStyle: .actionSheet)

        let history = historyController.getFormattedHistory()

        for historyItem in history.prefix(10) { // Show only recent 10 items
            let action = UIAlertAction(title: historyItem.display, style: .default) { _ in
                self.scriptTextView.text = historyItem.script
            }
            alertController.addAction(action)
        }

        // Clear history action
        if !history.isEmpty {
            let clearAction = UIAlertAction(title: "Clear History", style: .destructive) { _ in
                self.historyController.clearHistory()
            }
            alertController.addAction(clearAction)
        }

        let cancelAction = UIAlertAction(title: "Cancel", style: .cancel)
        alertController.addAction(cancelAction)

        // Present from the nearest view controller
        if let viewController = findViewController() {
            // Configure for iPad
            if let popover = alertController.popoverPresentationController {
                popover.sourceView = historyButton
                popover.sourceRect = historyButton.bounds
            }

            viewController.present(alertController, animated: true)
        }
    }

    private func findViewController() -> UIViewController? {
        var responder: UIResponder? = self
        while responder != nil {
            if let viewController = responder as? UIViewController {
                return viewController
            }
            responder = responder?.next
        }
        return nil
    }
}
#endif
