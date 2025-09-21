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
    private var minimalRestorePanView: UIButton!
    private var minimalRestoreButtonWidthConstraint: NSLayoutConstraint!
    private var minimalRestoreButtonHeightConstraint: NSLayoutConstraint!
    private var headerControlsCenterYConstraint: NSLayoutConstraint!
    private var headerControlsTrailingConstraint: NSLayoutConstraint!
    private var isHeaderControlsAttached = true

    private var webViewSelectorContainer: UIView!
    private var webViewSelectorButton: UIButton!
    private var webViewDropdownMenu: UIMenu?
    private var webViewSelectorHeaderLabel: UILabel!

    private var consoleContainer: UIView!
    private var consoleTextView: UITextView!
    private var clearButton: UIButton!
    private var consoleOutputHeaderLabel: UILabel!
    private var consoleHeaderStack: UIStackView!

    private var inputContainer: UIView!
    private var scriptTextView: UITextView!
    private var executeButton: UIButton!
    private var historyButton: UIButton!
    private var consoleInputHeaderLabel: UILabel!

    private struct VisibilityConstraintRecord {
        let constraint: NSLayoutConstraint
        let visiblePriority: UILayoutPriority
    }

    private var contentStackView: UIStackView!
    private var contentVisibilityConstraints: [VisibilityConstraintRecord] = []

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
        setupContentStack()
        setupWebViewSelector()
        setupInputView()
        setupConsoleView()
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
        minimalRestoreButton.isUserInteractionEnabled = false

        minimalRestorePanView = UIButton(type: .custom)
        minimalRestorePanView.translatesAutoresizingMaskIntoConstraints = false
        minimalRestorePanView.backgroundColor = .clear
        minimalRestorePanView.adjustsImageWhenHighlighted = false
        minimalRestorePanView.isUserInteractionEnabled = true
        minimalRestorePanView.addSubview(minimalRestoreButton)

        // Title
        titleLabel = UILabel()
        titleLabel.text = "WebView Inspector"
        titleLabel.textColor = WebViewInspectorColors.text
        titleLabel.font = UIFont.systemFont(ofSize: WebViewInspectorConstants.defaultFontSize, weight: .semibold)
        titleLabel.translatesAutoresizingMaskIntoConstraints = false

        headerLeadingStack = UIStackView(arrangedSubviews: [minimalRestorePanView, titleLabel])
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

        minimalRestoreButtonWidthConstraint = minimalRestoreButton.widthAnchor.constraint(equalToConstant: WebViewInspectorConstants.minimalToggleButtonWidth)
        minimalRestoreButtonHeightConstraint = minimalRestoreButton.heightAnchor.constraint(equalToConstant: 32)
        minimalRestoreButtonWidthConstraint.isActive = true
        minimalRestoreButtonHeightConstraint.isActive = true

        NSLayoutConstraint.activate([
            minimalRestoreButton.centerXAnchor.constraint(equalTo: minimalRestorePanView.centerXAnchor),
            minimalRestoreButton.centerYAnchor.constraint(equalTo: minimalRestorePanView.centerYAnchor)
        ])

        headerLeadingLeadingConstraint = headerLeadingStack.leadingAnchor.constraint(equalTo: headerView.leadingAnchor, constant: WebViewInspectorConstants.defaultPadding)
        headerLeadingCenterConstraint = headerLeadingStack.centerXAnchor.constraint(equalTo: headerView.centerXAnchor)
        headerLeadingCenterConstraint.isActive = false
        headerLeadingLeadingConstraint.isActive = true

        let headerLeadingCenterYConstraint = headerLeadingStack.centerYAnchor.constraint(equalTo: headerView.centerYAnchor)
        headerControlsCenterYConstraint = headerButtonStack.centerYAnchor.constraint(equalTo: headerView.centerYAnchor)
        headerControlsTrailingConstraint = headerButtonStack.trailingAnchor.constraint(equalTo: headerView.trailingAnchor, constant: -WebViewInspectorConstants.defaultPadding)

        NSLayoutConstraint.activate([
            headerLeadingCenterYConstraint,
            headerControlsCenterYConstraint,
            headerControlsTrailingConstraint
        ])
        minimalRestorePanView.widthAnchor.constraint(equalTo: minimalRestoreButton.widthAnchor).isActive = true
        minimalRestorePanView.heightAnchor.constraint(equalTo: minimalRestoreButton.heightAnchor).isActive = true
        minimalRestorePanView.addTarget(self, action: #selector(minimalRestoreButtonTapped), for: .touchUpInside)
    }

    private func setupContentStack() {
        contentStackView = UIStackView()
        contentStackView.axis = .vertical
        contentStackView.spacing = 0
        contentStackView.alignment = .fill
        contentStackView.distribution = .fill
        contentStackView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(contentStackView)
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
        webViewSelectorHeaderLabel = createSectionLabel("Active WebView:")
        contentStackView.addArrangedSubview(webViewSelectorHeaderLabel)

        webViewSelectorContainer = UIView()
        webViewSelectorContainer.backgroundColor = WebViewInspectorColors.panelBackground
        webViewSelectorContainer.translatesAutoresizingMaskIntoConstraints = false
        contentStackView.addArrangedSubview(webViewSelectorContainer)

        webViewSelectorButton = UIButton(type: .system)
        webViewSelectorButton.setTitle("No WebViews", for: .normal)
        webViewSelectorButton.setTitleColor(WebViewInspectorColors.secondaryText, for: .normal)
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
        consoleOutputHeaderLabel = createSectionLabel("Console Output")

        clearButton = UIButton(type: .system)
        clearButton.setTitle("Clear", for: .normal)
        clearButton.setTitleColor(WebViewInspectorColors.buttonText, for: .normal)
        clearButton.titleLabel?.font = UIFont.systemFont(ofSize: WebViewInspectorConstants.smallFontSize)
        clearButton.backgroundColor = WebViewInspectorColors.buttonBackground
        clearButton.layer.cornerRadius = 4
        clearButton.addTarget(self, action: #selector(clearConsoleButtonTapped), for: .touchUpInside)
        clearButton.translatesAutoresizingMaskIntoConstraints = false

        consoleHeaderStack = UIStackView(arrangedSubviews: [consoleOutputHeaderLabel, UIView(), clearButton])
        consoleHeaderStack.axis = .horizontal
        consoleHeaderStack.alignment = .center
        consoleHeaderStack.spacing = 8
        consoleHeaderStack.translatesAutoresizingMaskIntoConstraints = false
        contentStackView.addArrangedSubview(consoleHeaderStack)

        consoleContainer = UIView()
        consoleContainer.backgroundColor = WebViewInspectorColors.panelBackground
        consoleContainer.translatesAutoresizingMaskIntoConstraints = false
        contentStackView.addArrangedSubview(consoleContainer)

        // Console text view
        consoleTextView = UITextView()
        consoleTextView.backgroundColor = WebViewInspectorColors.inputBackground
        consoleTextView.textColor = WebViewInspectorColors.text
        consoleTextView.font = UIFont.monospacedSystemFont(ofSize: WebViewInspectorConstants.verySmallFontSize, weight: .regular)
        consoleTextView.isEditable = false
        consoleTextView.isScrollEnabled = true
        consoleTextView.layer.cornerRadius = 4
        consoleTextView.layer.borderWidth = 1
        consoleTextView.layer.borderColor = WebViewInspectorColors.accentBorder.cgColor
        consoleTextView.translatesAutoresizingMaskIntoConstraints = false
        consoleContainer.addSubview(consoleTextView)
    }

    private func setupInputView() {
        consoleInputHeaderLabel = createSectionLabel("Console:")
        contentStackView.addArrangedSubview(consoleInputHeaderLabel)

        inputContainer = UIView()
        inputContainer.backgroundColor = WebViewInspectorColors.panelBackground
        inputContainer.translatesAutoresizingMaskIntoConstraints = false
        contentStackView.addArrangedSubview(inputContainer)

        // Script input text view
        scriptTextView = UITextView()
        scriptTextView.backgroundColor = WebViewInspectorColors.inputBackground
        scriptTextView.textColor = WebViewInspectorColors.inputText
        scriptTextView.font = UIFont.monospacedSystemFont(ofSize: WebViewInspectorConstants.smallFontSize, weight: .regular)
        scriptTextView.layer.cornerRadius = 4
        scriptTextView.layer.borderWidth = 1
        scriptTextView.layer.borderColor = WebViewInspectorColors.accentBorder.cgColor
        scriptTextView.text = "console.log('Hello from Inspector!');"
        scriptTextView.translatesAutoresizingMaskIntoConstraints = false
        inputContainer.addSubview(scriptTextView)

        // Execute button
        executeButton = UIButton(type: .system)
        executeButton.setTitle("Execute", for: .normal)
        executeButton.setTitleColor(WebViewInspectorColors.buttonText, for: .normal)
        executeButton.titleLabel?.font = UIFont.systemFont(ofSize: WebViewInspectorConstants.smallFontSize, weight: .semibold)
        executeButton.backgroundColor = WebViewInspectorColors.buttonBackground
        executeButton.layer.cornerRadius = 4
        executeButton.addTarget(self, action: #selector(executeButtonTapped), for: .touchUpInside)
        executeButton.translatesAutoresizingMaskIntoConstraints = false
        inputContainer.addSubview(executeButton)

        // History button
        historyButton = UIButton(type: .system)
        historyButton.setTitle("History", for: .normal)
        historyButton.setTitleColor(WebViewInspectorColors.buttonText, for: .normal)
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

        NSLayoutConstraint.activate([
            contentStackView.topAnchor.constraint(equalTo: headerView.bottomAnchor),
            contentStackView.leadingAnchor.constraint(equalTo: leadingAnchor),
            contentStackView.trailingAnchor.constraint(equalTo: trailingAnchor),
            contentStackView.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])

        let webViewSelectorHeight = webViewSelectorContainer.heightAnchor.constraint(equalToConstant: 40)
        let webViewSelectorButtonTop = webViewSelectorButton.topAnchor.constraint(equalTo: webViewSelectorContainer.topAnchor, constant: 4)
        let webViewSelectorButtonLeading = webViewSelectorButton.leadingAnchor.constraint(equalTo: webViewSelectorContainer.leadingAnchor, constant: WebViewInspectorConstants.defaultPadding)
        let webViewSelectorButtonTrailing = webViewSelectorButton.trailingAnchor.constraint(equalTo: webViewSelectorContainer.trailingAnchor, constant: -WebViewInspectorConstants.defaultPadding)
        let webViewSelectorButtonBottom = webViewSelectorButton.bottomAnchor.constraint(equalTo: webViewSelectorContainer.bottomAnchor, constant: -4)

        NSLayoutConstraint.activate([
            webViewSelectorHeight,
            webViewSelectorButtonTop,
            webViewSelectorButtonLeading,
            webViewSelectorButtonTrailing,
            webViewSelectorButtonBottom
        ])

        registerVisibilityConstraints([
            webViewSelectorHeight,
            webViewSelectorButtonTop,
            webViewSelectorButtonBottom
        ])

        let consoleTextTop = consoleTextView.topAnchor.constraint(equalTo: consoleContainer.topAnchor, constant: 4)
        let consoleTextLeading = consoleTextView.leadingAnchor.constraint(equalTo: consoleContainer.leadingAnchor, constant: WebViewInspectorConstants.defaultPadding)
        let consoleTextTrailing = consoleTextView.trailingAnchor.constraint(equalTo: consoleContainer.trailingAnchor, constant: -WebViewInspectorConstants.defaultPadding)
        let consoleTextBottom = consoleTextView.bottomAnchor.constraint(equalTo: consoleContainer.bottomAnchor, constant: -WebViewInspectorConstants.defaultPadding)

        NSLayoutConstraint.activate([
            consoleTextTop,
            consoleTextLeading,
            consoleTextTrailing,
            consoleTextBottom,
            clearButton.widthAnchor.constraint(equalToConstant: 60),
            clearButton.heightAnchor.constraint(equalToConstant: 30)
        ])

        registerVisibilityConstraints([
            consoleTextTop,
            consoleTextBottom
        ])

        let inputContainerMinHeight = inputContainer.heightAnchor.constraint(greaterThanOrEqualToConstant: 80)
        let scriptTextTop = scriptTextView.topAnchor.constraint(equalTo: inputContainer.topAnchor, constant: 4)
        let scriptTextLeading = scriptTextView.leadingAnchor.constraint(equalTo: inputContainer.leadingAnchor, constant: WebViewInspectorConstants.defaultPadding)
        let scriptTextTrailing = scriptTextView.trailingAnchor.constraint(equalTo: inputContainer.trailingAnchor, constant: -WebViewInspectorConstants.defaultPadding)
        let scriptTextHeight = scriptTextView.heightAnchor.constraint(equalToConstant: WebViewInspectorConstants.scriptInputDefaultHeight)
        scriptTextHeight.priority = .required
        let executeButtonTop = executeButton.topAnchor.constraint(equalTo: scriptTextView.bottomAnchor, constant: 4)
        let executeButtonTrailing = executeButton.trailingAnchor.constraint(equalTo: inputContainer.trailingAnchor, constant: -WebViewInspectorConstants.defaultPadding)
        let executeButtonBottom = executeButton.bottomAnchor.constraint(equalTo: inputContainer.bottomAnchor, constant: -4)
        let executeButtonHeight = executeButton.heightAnchor.constraint(equalToConstant: 30)
        let executeButtonWidth = executeButton.widthAnchor.constraint(equalToConstant: 70)
        let historyButtonTop = historyButton.topAnchor.constraint(equalTo: scriptTextView.bottomAnchor, constant: 4)
        let historyButtonTrailing = historyButton.trailingAnchor.constraint(equalTo: executeButton.leadingAnchor, constant: -8)
        let historyButtonBottom = historyButton.bottomAnchor.constraint(equalTo: inputContainer.bottomAnchor, constant: -4)
        let historyButtonHeight = historyButton.heightAnchor.constraint(equalToConstant: 30)
        let historyButtonWidth = historyButton.widthAnchor.constraint(equalToConstant: 60)

        NSLayoutConstraint.activate([
            inputContainerMinHeight,
            scriptTextTop,
            scriptTextLeading,
            scriptTextTrailing,
            scriptTextHeight,
            executeButtonTop,
            executeButtonTrailing,
            executeButtonBottom,
            executeButtonHeight,
            executeButtonWidth,
            historyButtonTop,
            historyButtonTrailing,
            historyButtonBottom,
            historyButtonHeight,
            historyButtonWidth
        ])

        registerVisibilityConstraints([
            inputContainerMinHeight,
            scriptTextTop,
            scriptTextHeight,
            executeButtonTop,
            executeButtonBottom,
            executeButtonHeight,
            historyButtonTop,
            historyButtonBottom,
            historyButtonHeight
        ])

    }

    // MARK: - Public Methods

    public func updateConsoleLogs() {
        guard let inspector = inspector else { return }

        let logs = inspector.getConsoleLogs().reversed()
        let logText = logs.map { $0.displayString }.joined(separator: "\n")

        DispatchQueue.main.async {
            self.consoleTextView.text = logText
            self.consoleTextView.setContentOffset(.zero, animated: false)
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
            setContentHidden(true)
            setHeaderControlsHidden(true)

        case .medium:
            // Show all content components - header stays as is
            setContentHidden(false)
            setHeaderControlsHidden(false)

        case .maximized:
            // Show all content components - header stays as is
            setContentHidden(false)
            setHeaderControlsHidden(false)
        }

        // Header remains unchanged regardless of size mode

        setNeedsLayout()

        // Avoid forcing a layout pass before auto layout has sized the view
        let hasValidBounds = bounds.width > 0 && bounds.height > 0
        let isInViewHierarchy = window != nil || superview != nil

        if isInViewHierarchy && hasValidBounds {
            layoutIfNeeded()
        }
    }

    // MARK: - Private Methods

    private func registerVisibilityConstraints(_ constraints: [NSLayoutConstraint]) {
        for constraint in constraints {
            contentVisibilityConstraints.append(
                VisibilityConstraintRecord(constraint: constraint, visiblePriority: constraint.priority)
            )
        }
    }

    private func setContentHidden(_ hidden: Bool) {
        guard contentStackView.isHidden != hidden else { return }

        contentStackView.isHidden = hidden
        contentStackView.isUserInteractionEnabled = !hidden

        webViewSelectorContainer.isHidden = hidden
        consoleContainer.isHidden = hidden
        inputContainer.isHidden = hidden
        webViewSelectorHeaderLabel.isHidden = hidden
        consoleInputHeaderLabel.isHidden = hidden
        consoleOutputHeaderLabel.isHidden = hidden
        consoleHeaderStack.isHidden = hidden

        for record in contentVisibilityConstraints {
            record.constraint.priority = hidden ? .fittingSizeLevel : record.visiblePriority
        }
    }

    private func setHeaderControlsHidden(_ hidden: Bool) {
        titleLabel.isHidden = hidden

        if hidden {
            guard isHeaderControlsAttached else { return }

            headerButtonStack.isHidden = true
            headerButtonStack.isUserInteractionEnabled = false
            headerControlsCenterYConstraint.isActive = false
            headerControlsTrailingConstraint.isActive = false
            headerButtonStack.removeFromSuperview()
            isHeaderControlsAttached = false
        } else {
            if !isHeaderControlsAttached {
                headerView.addSubview(headerButtonStack)
                NSLayoutConstraint.activate([
                    headerControlsCenterYConstraint,
                    headerControlsTrailingConstraint
                ])
                isHeaderControlsAttached = true
            }

            headerButtonStack.isHidden = false
            headerButtonStack.isUserInteractionEnabled = true
        }
    }

    func isDragHandleView(_ view: UIView) -> Bool {
        if view === minimalRestorePanView || view === minimalRestoreButton {
            return true
        }
        return view.isDescendant(of: minimalRestorePanView)
    }

    private func createSectionLabel(_ text: String) -> UILabel {
        let label = UILabel()
        label.text = text
        label.textColor = WebViewInspectorColors.secondaryText
        label.font = UIFont.systemFont(ofSize: WebViewInspectorConstants.smallFontSize, weight: .semibold)
        label.translatesAutoresizingMaskIntoConstraints = false
        label.textAlignment = .left
        label.setContentCompressionResistancePriority(.required, for: .vertical)
        label.setContentHuggingPriority(.required, for: .vertical)
        return label
    }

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
