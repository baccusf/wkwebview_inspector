//
//  WebViewInspectorConsoleTabView.swift
//  WebViewInspector
//
//  Combines ConsoleInputView, ConsoleOutputView, and Script History popup.
//

#if canImport(UIKit)
import UIKit

/// Console DevTools tab combining JavaScript input, history popover, and filtered output.
final class WebViewInspectorConsoleTabView: UIView {

    private let inspector: WebViewInspectorProtocol
    private var theme: WebViewInspectorTheme
    private var localizations: WebViewInspectorLocalizations

    private let inputViewBar: WebViewInspectorConsoleInputView
    private let outputView: WebViewInspectorConsoleOutputView
    private let historyPopup: WebViewInspectorHistoryPopupView
    private var historyHeightConstraint: NSLayoutConstraint!
    private var isHistoryOpen = false

    init(
        inspector: WebViewInspectorProtocol,
        theme: WebViewInspectorTheme,
        localizations: WebViewInspectorLocalizations
    ) {
        self.inspector = inspector
        self.theme = theme
        self.localizations = localizations
        self.inputViewBar = WebViewInspectorConsoleInputView(theme: theme, localizations: localizations)
        self.outputView = WebViewInspectorConsoleOutputView(theme: theme, localizations: localizations)
        self.historyPopup = WebViewInspectorHistoryPopupView(theme: theme, localizations: localizations)
        super.init(frame: .zero)
        setupViews()
        bindActions()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupViews() {
        inputViewBar.translatesAutoresizingMaskIntoConstraints = false
        outputView.translatesAutoresizingMaskIntoConstraints = false
        historyPopup.translatesAutoresizingMaskIntoConstraints = false
        historyPopup.isHidden = true

        addSubview(inputViewBar)
        addSubview(outputView)
        addSubview(historyPopup)

        historyHeightConstraint = historyPopup.heightAnchor.constraint(equalToConstant: 0)
        let historyBottomClamp = historyPopup.bottomAnchor.constraint(lessThanOrEqualTo: bottomAnchor, constant: -8)
        historyBottomClamp.priority = UILayoutPriority(950)

        NSLayoutConstraint.activate([
            inputViewBar.topAnchor.constraint(equalTo: topAnchor, constant: 4),
            inputViewBar.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 8),
            inputViewBar.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -8),

            outputView.topAnchor.constraint(equalTo: inputViewBar.bottomAnchor, constant: 6),
            outputView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 8),
            outputView.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -8),
            outputView.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -8),

            historyPopup.topAnchor.constraint(equalTo: inputViewBar.bottomAnchor, constant: 4),
            historyPopup.leadingAnchor.constraint(equalTo: inputViewBar.leadingAnchor),
            historyPopup.trailingAnchor.constraint(equalTo: inputViewBar.trailingAnchor),
            historyHeightConstraint,
            historyBottomClamp
        ])
    }

    private func bindActions() {
        inputViewBar.onExecute = { [weak self] script in
            guard let self = self else { return }
            self.hideHistory()
            Task { @MainActor in
                do {
                    _ = try await self.inspector.executeScript(script)
                } catch {
                    let targetId = self.inspector.activeWebViewId ?? "inspector"
                    self.inspector.addConsoleLog(
                        targetId,
                        message: WebViewInspectorConsoleMessage(
                            webViewId: targetId,
                            level: .error,
                            message: ">> \(error.localizedDescription)",
                            source: "WebViewInspector",
                            line: 0,
                            timestamp: Date()
                        )
                    )
                }
                self.outputView.scrollToTop()
            }
        }

        inputViewBar.onBeginEditing = { [weak self] in
            guard let self = self, self.inspector.config.enableScriptHistory else { return }
            self.showHistory()
        }

        inputViewBar.onHistoryToggle = { [weak self] in
            guard let self = self, self.inspector.config.enableScriptHistory else { return }
            if self.isHistoryOpen {
                self.hideHistory()
            } else {
                self.showHistory()
            }
        }

        outputView.onClear = { [weak self] in
            self?.inspector.clearConsoleLogs()
        }

        historyPopup.onSelectScript = { [weak self] script in
            guard let self = self else { return }
            self.inputViewBar.text = script
            self.hideHistory()
        }

        historyPopup.onClose = { [weak self] in
            self?.hideHistory()
        }
    }

    func update(logs: [WebViewInspectorConsoleMessage]) {
        outputView.update(logs: logs)
    }

    func updateStyle(theme: WebViewInspectorTheme, localizations: WebViewInspectorLocalizations) {
        self.theme = theme
        self.localizations = localizations
        inputViewBar.updateStyle(theme: theme, localizations: localizations)
        outputView.updateStyle(theme: theme, localizations: localizations)
        if isHistoryOpen {
            refreshHistoryPopup()
        }
    }

    func prefillAndFocus(script: String) {
        inputViewBar.text = script
        hideHistory()
        inputViewBar.focusInput()
    }

    func dismissPopups() {
        inputViewBar.dismissKeyboard()
        hideHistory()
    }

    private func showHistory() {
        isHistoryOpen = true
        refreshHistoryPopup()
        historyPopup.isHidden = false
        bringSubviewToFront(historyPopup)
    }

    private func refreshHistoryPopup() {
        let controller = WebViewInspectorScriptHistoryController(manager: inspector.scriptHistoryManager)
        let formatted = controller.getFormattedHistory(localizations: localizations)
        historyPopup.update(entries: formatted, theme: theme, localizations: localizations)
        layoutIfNeeded()
        let available = max(54.0, bounds.height - inputViewBar.frame.maxY - 12.0)
        historyHeightConstraint.constant = historyPopup.preferredHeight(maxAvailable: available)
    }

    private func hideHistory() {
        isHistoryOpen = false
        historyPopup.isHidden = true
        historyHeightConstraint.constant = 0
    }
}
#endif
