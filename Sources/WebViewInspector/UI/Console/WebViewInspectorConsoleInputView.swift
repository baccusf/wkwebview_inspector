//
//  WebViewInspectorConsoleInputView.swift
//  WebViewInspector
//
//  JavaScript prompt input bar (`>`) with execute & history trigger buttons.
//

#if canImport(UIKit)
import UIKit

/// Single/multi-line `>` JavaScript prompt input bar.
final class WebViewInspectorConsoleInputView: UIView, UITextViewDelegate {

    private var theme: WebViewInspectorTheme
    private var localizations: WebViewInspectorLocalizations

    var onExecute: ((String) -> Void)?
    var onBeginEditing: (() -> Void)?
    var onEndEditing: (() -> Void)?
    var onHistoryToggle: (() -> Void)?

    private let containerView = UIView()
    private let promptLabel = UILabel()
    private let textView = UITextView()
    private let placeholderLabel = UILabel()
    private let historyButton = UIButton(type: .system)
    private let executeButton = UIButton(type: .system)

    var text: String {
        get { textView.text ?? "" }
        set {
            textView.text = newValue
            placeholderLabel.isHidden = !newValue.isEmpty
        }
    }

    init(theme: WebViewInspectorTheme, localizations: WebViewInspectorLocalizations) {
        self.theme = theme
        self.localizations = localizations
        super.init(frame: .zero)
        setupViews()
        applyTheme()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupViews() {
        containerView.layer.cornerRadius = 7
        containerView.layer.borderWidth = 1
        containerView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(containerView)

        NSLayoutConstraint.activate([
            containerView.topAnchor.constraint(equalTo: topAnchor),
            containerView.leadingAnchor.constraint(equalTo: leadingAnchor),
            containerView.trailingAnchor.constraint(equalTo: trailingAnchor),
            containerView.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])

        promptLabel.text = ">"
        promptLabel.font = .monospacedSystemFont(ofSize: 12, weight: .bold)
        promptLabel.setContentHuggingPriority(.required, for: .horizontal)
        promptLabel.translatesAutoresizingMaskIntoConstraints = false

        textView.font = .monospacedSystemFont(ofSize: 11, weight: .regular)
        textView.backgroundColor = .clear
        textView.autocapitalizationType = .none
        textView.autocorrectionType = .no
        textView.smartQuotesType = .no
        textView.smartDashesType = .no
        textView.textContainerInset = UIEdgeInsets(top: 7, left: 2, bottom: 7, right: 2)
        textView.delegate = self
        textView.translatesAutoresizingMaskIntoConstraints = false

        placeholderLabel.font = .monospacedSystemFont(ofSize: 11, weight: .regular)
        placeholderLabel.translatesAutoresizingMaskIntoConstraints = false
        textView.addSubview(placeholderLabel)

        let iconConfig = UIImage.SymbolConfiguration(pointSize: 12, weight: .medium)
        historyButton.setImage(UIImage(systemName: "clock.arrow.circlepath", withConfiguration: iconConfig), for: .normal)
        historyButton.addTarget(self, action: #selector(historyTapped), for: .touchUpInside)
        historyButton.translatesAutoresizingMaskIntoConstraints = false

        executeButton.titleLabel?.font = .systemFont(ofSize: 10.5, weight: .semibold)
        executeButton.layer.cornerRadius = 5
        executeButton.addTarget(self, action: #selector(executeTapped), for: .touchUpInside)
        executeButton.translatesAutoresizingMaskIntoConstraints = false

        containerView.addSubview(promptLabel)
        containerView.addSubview(textView)
        containerView.addSubview(historyButton)
        containerView.addSubview(executeButton)

        NSLayoutConstraint.activate([
            promptLabel.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 8),
            promptLabel.topAnchor.constraint(equalTo: containerView.topAnchor, constant: 8),

            textView.leadingAnchor.constraint(equalTo: promptLabel.trailingAnchor, constant: 4),
            textView.topAnchor.constraint(equalTo: containerView.topAnchor, constant: 2),
            textView.bottomAnchor.constraint(equalTo: containerView.bottomAnchor, constant: -2),
            textView.heightAnchor.constraint(equalToConstant: 36),

            placeholderLabel.leadingAnchor.constraint(equalTo: textView.leadingAnchor, constant: 6),
            placeholderLabel.centerYAnchor.constraint(equalTo: textView.centerYAnchor),

            historyButton.leadingAnchor.constraint(equalTo: textView.trailingAnchor, constant: 4),
            historyButton.centerYAnchor.constraint(equalTo: containerView.centerYAnchor),
            historyButton.widthAnchor.constraint(equalToConstant: 26),
            historyButton.heightAnchor.constraint(equalToConstant: 26),

            executeButton.leadingAnchor.constraint(equalTo: historyButton.trailingAnchor, constant: 4),
            executeButton.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -6),
            executeButton.centerYAnchor.constraint(equalTo: containerView.centerYAnchor),
            executeButton.widthAnchor.constraint(equalToConstant: 52),
            executeButton.heightAnchor.constraint(equalToConstant: 26)
        ])
    }

    func updateStyle(theme: WebViewInspectorTheme, localizations: WebViewInspectorLocalizations) {
        self.theme = theme
        self.localizations = localizations
        applyTheme()
    }

    func focusInput() {
        textView.becomeFirstResponder()
    }

    func dismissKeyboard() {
        textView.resignFirstResponder()
    }

    private func applyTheme() {
        containerView.backgroundColor = theme.surfaceElevated
        containerView.layer.borderColor = theme.border.cgColor
        promptLabel.textColor = theme.accent
        textView.textColor = theme.textPrimary
        textView.tintColor = theme.accent
        placeholderLabel.text = localizations.javascriptPlaceholder
        placeholderLabel.textColor = theme.textMuted
        historyButton.tintColor = theme.textSecondary
        historyButton.accessibilityLabel = localizations.history
        executeButton.setTitle(localizations.execute, for: .normal)
        executeButton.backgroundColor = theme.accent
        executeButton.setTitleColor(.white, for: .normal)
    }

    // MARK: - UITextViewDelegate

    func textViewDidBeginEditing(_ textView: UITextView) {
        onBeginEditing?()
    }

    func textViewDidEndEditing(_ textView: UITextView) {
        onEndEditing?()
    }

    func textViewDidChange(_ textView: UITextView) {
        placeholderLabel.isHidden = !(textView.text ?? "").isEmpty
    }

    // MARK: - Actions

    @objc private func executeTapped() {
        let script = textView.text ?? ""
        guard !script.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        onExecute?(script)
        textView.text = ""
        placeholderLabel.isHidden = false
        textView.resignFirstResponder()
    }

    @objc private func historyTapped() {
        onHistoryToggle?()
    }
}
#endif
