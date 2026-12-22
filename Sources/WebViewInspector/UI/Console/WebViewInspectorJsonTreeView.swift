//
//  WebViewInspectorJsonTreeView.swift
//  WebViewInspector
//
//  Collapsible, syntax-highlighted JSON tree viewer with Tree/Raw toggle
//  and one-tap path:value clipboard copy.
//

#if canImport(UIKit)
import UIKit

/// Collapsible, syntax-highlighted JSON tree viewer for Console, Network, and Storage tabs.
public final class WebViewInspectorJsonTreeView: UIView {

    // MARK: - Properties

    private var data: Any = [String: Any]()
    private var rawText: String = ""
    private var theme: WebViewInspectorTheme = .dark
    private var localizations: WebViewInspectorLocalizations = .english
    private var initialExpandedDepth: Int = 0
    private var showRaw: Bool = false
    private var expandedPaths: Set<String> = []
    private var initializedDefaultExpansion: Bool = false

    public var onCopied: ((String) -> Void)?
    public var onHeightChanged: (() -> Void)?

    // MARK: - Subviews

    private let rootStack = UIStackView()
    private let modeRow = UIStackView()
    private let treeButton = UIButton(type: .system)
    private let rawButton = UIButton(type: .system)
    private let copyAllButton = UIButton(type: .system)
    private let treeContainerStack = UIStackView()
    private let rawLabel = UILabel()

    // MARK: - Init

    public override init(frame: CGRect) {
        super.init(frame: frame)
        setupView()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Setup

    private func setupView() {
        rootStack.axis = .vertical
        rootStack.spacing = 4
        rootStack.alignment = .fill
        rootStack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(rootStack)

        NSLayoutConstraint.activate([
            rootStack.topAnchor.constraint(equalTo: topAnchor),
            rootStack.leadingAnchor.constraint(equalTo: leadingAnchor),
            rootStack.trailingAnchor.constraint(equalTo: trailingAnchor),
            rootStack.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])

        modeRow.axis = .horizontal
        modeRow.spacing = 4
        modeRow.alignment = .center

        configurePillButton(treeButton, action: #selector(selectTreeMode))
        configurePillButton(rawButton, action: #selector(selectRawMode))
        configurePillButton(copyAllButton, action: #selector(copyRawTapped))

        let spacer = UIView()
        spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)

        modeRow.addArrangedSubview(treeButton)
        modeRow.addArrangedSubview(rawButton)
        modeRow.addArrangedSubview(spacer)
        modeRow.addArrangedSubview(copyAllButton)
        rootStack.addArrangedSubview(modeRow)

        treeContainerStack.axis = .vertical
        treeContainerStack.spacing = 2
        treeContainerStack.alignment = .fill
        rootStack.addArrangedSubview(treeContainerStack)

        rawLabel.numberOfLines = 0
        rawLabel.font = .monospacedSystemFont(ofSize: 10.5, weight: .regular)
        rawLabel.isHidden = true
        rawLabel.isUserInteractionEnabled = true
        let longPress = UILongPressGestureRecognizer(target: self, action: #selector(copyRawTapped))
        rawLabel.addGestureRecognizer(longPress)
        rootStack.addArrangedSubview(rawLabel)
    }

    private func configurePillButton(_ button: UIButton, action: Selector) {
        button.layer.cornerRadius = 4
        button.layer.borderWidth = 0.8
        button.applyInspectorPadding(
            top: 2, leading: 6, bottom: 2, trailing: 6,
            font: .systemFont(ofSize: 9.5, weight: .semibold)
        )
        button.addTarget(self, action: action, for: .touchUpInside)
    }

    // MARK: - Configure

    public func configure(
        data: Any,
        rawText: String? = nil,
        theme: WebViewInspectorTheme,
        localizations: WebViewInspectorLocalizations,
        initialExpandedDepth: Int = 0
    ) {
        self.data = data
        self.rawText = rawText ?? WebViewInspectorJsonParser.prettyPrinted(data) ?? String(describing: data)
        self.theme = theme
        self.localizations = localizations
        self.initialExpandedDepth = initialExpandedDepth
        self.showRaw = false
        self.expandedPaths.removeAll()
        self.initializedDefaultExpansion = false

        treeButton.setTitle(localizations.treeViewLabel, for: .normal)
        rawButton.setTitle(localizations.rawViewLabel, for: .normal)
        copyAllButton.setTitle(localizations.copyTooltip, for: .normal)

        seedInitialExpansion(value: data, path: "", depth: 0)
        rebuildContent()
    }

    private func seedInitialExpansion(value: Any, path: String, depth: Int) {
        guard depth < initialExpandedDepth else { return }
        if let dict = value as? [String: Any] {
            expandedPaths.insert(path)
            for key in dict.keys.sorted() {
                let childPath = path.isEmpty ? key : "\(path).\(key)"
                if let child = dict[key] {
                    seedInitialExpansion(value: child, path: childPath, depth: depth + 1)
                }
            }
        } else if let array = value as? [Any] {
            expandedPaths.insert(path)
            for (idx, item) in array.enumerated() {
                let childPath = "\(path)[\(idx)]"
                seedInitialExpansion(value: item, path: childPath, depth: depth + 1)
            }
        }
    }

    // MARK: - Rendering

    private func rebuildContent() {
        applyPillStyle(treeButton, active: !showRaw)
        applyPillStyle(rawButton, active: showRaw)
        applyPillStyle(copyAllButton, active: false)

        if showRaw {
            treeContainerStack.isHidden = true
            rawLabel.isHidden = false
            rawLabel.text = rawText
            rawLabel.textColor = theme.resultText
        } else {
            rawLabel.isHidden = true
            treeContainerStack.isHidden = false
            for view in treeContainerStack.arrangedSubviews {
                treeContainerStack.removeArrangedSubview(view)
                view.removeFromSuperview()
            }
            appendNodeViews(keyLabel: nil, value: data, path: "", depth: 0)
        }
    }

    private func applyPillStyle(_ button: UIButton, active: Bool) {
        button.backgroundColor = active ? theme.accentSoft : theme.surfaceSubtle
        button.applyInspectorForegroundColor(active ? theme.accent : theme.textSecondary)
        button.layer.borderColor = (active ? theme.accent : theme.border).cgColor
    }

    private func appendNodeViews(keyLabel: String?, value: Any, path: String, depth: Int) {
        let indent = CGFloat(depth) * 12.0

        if let dict = value as? [String: Any] {
            let isExpanded = expandedPaths.contains(path)
            let summary = "{\(dict.count)}"
            let row = makeBranchRow(
                keyLabel: keyLabel,
                summary: summary,
                isExpanded: isExpanded,
                indent: indent,
                path: path,
                value: dict
            )
            treeContainerStack.addArrangedSubview(row)

            if isExpanded {
                for key in dict.keys.sorted() {
                    let childPath = path.isEmpty ? key : "\(path).\(key)"
                    let childVal = dict[key] ?? NSNull()
                    appendNodeViews(keyLabel: key, value: childVal, path: childPath, depth: depth + 1)
                }
            }
        } else if let array = value as? [Any] {
            let isExpanded = expandedPaths.contains(path)
            let summary = "[\(array.count)]"
            let row = makeBranchRow(
                keyLabel: keyLabel,
                summary: summary,
                isExpanded: isExpanded,
                indent: indent,
                path: path,
                value: array
            )
            treeContainerStack.addArrangedSubview(row)

            if isExpanded {
                for (index, item) in array.enumerated() {
                    let childPath = "\(path)[\(index)]"
                    appendNodeViews(keyLabel: "[\(index)]", value: item, path: childPath, depth: depth + 1)
                }
            }
        } else {
            let row = makeLeafRow(keyLabel: keyLabel, value: value, indent: indent, path: path)
            treeContainerStack.addArrangedSubview(row)
        }
    }

    private func makeBranchRow(
        keyLabel: String?,
        summary: String,
        isExpanded: Bool,
        indent: CGFloat,
        path: String,
        value: Any
    ) -> UIView {
        let button = UIButton(type: .system)
        button.contentHorizontalAlignment = .left
        button.applyInspectorPadding(top: 1, leading: indent, bottom: 1, trailing: 4)

        let attributed = NSMutableAttributedString()
        let chevron = isExpanded ? "▾ " : "▸ "
        attributed.append(NSAttributedString(
            string: chevron,
            attributes: [
                .foregroundColor: theme.textMuted,
                .font: UIFont.monospacedSystemFont(ofSize: 10.5, weight: .semibold)
            ]
        ))

        if let key = keyLabel {
            attributed.append(NSAttributedString(
                string: "\"\(key)\": ",
                attributes: [
                    .foregroundColor: theme.jsonKey,
                    .font: UIFont.monospacedSystemFont(ofSize: 10.5, weight: .medium)
                ]
            ))
        }

        attributed.append(NSAttributedString(
            string: summary,
            attributes: [
                .foregroundColor: theme.textSecondary,
                .font: UIFont.monospacedSystemFont(ofSize: 10.5, weight: .regular)
            ]
        ))

        button.setAttributedTitle(attributed, for: .normal)
        button.addAction(UIAction { [weak self] _ in
            guard let self = self else { return }
            if self.expandedPaths.contains(path) {
                self.expandedPaths.remove(path)
            } else {
                self.expandedPaths.insert(path)
            }
            self.rebuildContent()
            self.onHeightChanged?()
        }, for: .touchUpInside)

        let longPress = UILongPressGestureRecognizer(target: self, action: nil)
        longPress.addTarget(self, action: #selector(handleNodeLongPress(_:)))
        button.accessibilityIdentifier = copyPayload(path: path, value: value)
        button.addGestureRecognizer(longPress)
        return button
    }

    private func makeLeafRow(keyLabel: String?, value: Any, indent: CGFloat, path: String) -> UIView {
        let button = UIButton(type: .system)
        button.contentHorizontalAlignment = .left
        button.applyInspectorPadding(top: 1, leading: indent + 10, bottom: 1, trailing: 4)
        button.titleLabel?.numberOfLines = 0
        button.titleLabel?.lineBreakMode = .byWordWrapping

        let attributed = NSMutableAttributedString()
        if let key = keyLabel {
            attributed.append(NSAttributedString(
                string: "\"\(key)\": ",
                attributes: [
                    .foregroundColor: theme.jsonKey,
                    .font: UIFont.monospacedSystemFont(ofSize: 10.5, weight: .medium)
                ]
            ))
        }

        let (formattedVal, valColor) = formatPrimitive(value)
        attributed.append(NSAttributedString(
            string: formattedVal,
            attributes: [
                .foregroundColor: valColor,
                .font: UIFont.monospacedSystemFont(ofSize: 10.5, weight: .regular)
            ]
        ))

        button.setAttributedTitle(attributed, for: .normal)
        let copyText = copyPayload(path: path, value: value)
        button.addAction(UIAction { [weak self] _ in
            self?.copyText(copyText)
        }, for: .touchUpInside)
        return button
    }

    private func formatPrimitive(_ value: Any) -> (String, UIColor) {
        if value is NSNull {
            return ("null", theme.jsonNull)
        }
        if let str = value as? String {
            return ("\"\(str)\"", theme.jsonString)
        }
        if let num = value as? NSNumber {
            if CFGetTypeID(num) == CFBooleanGetTypeID() {
                return (num.boolValue ? "true" : "false", theme.jsonBool)
            }
            return (num.stringValue, theme.jsonNumber)
        }
        return (String(describing: value), theme.textPrimary)
    }

    private func copyPayload(path: String, value: Any) -> String {
        let formatted: String
        if JSONSerialization.isValidJSONObject(value),
           let data = try? JSONSerialization.data(withJSONObject: value, options: []),
           let str = String(data: data, encoding: .utf8) {
            formatted = str
        } else {
            formatted = "\(value)"
        }
        return path.isEmpty ? formatted : "\(path): \(formatted)"
    }

    private func copyText(_ text: String) {
        UIPasteboard.general.string = text
        onCopied?(text)
    }

    // MARK: - Actions

    @objc private func selectTreeMode() {
        guard showRaw else { return }
        showRaw = false
        rebuildContent()
        onHeightChanged?()
    }

    @objc private func selectRawMode() {
        guard !showRaw else { return }
        showRaw = true
        rebuildContent()
        onHeightChanged?()
    }

    @objc private func copyRawTapped() {
        copyText(rawText)
    }

    @objc private func handleNodeLongPress(_ gesture: UILongPressGestureRecognizer) {
        guard gesture.state == .began,
              let text = gesture.view?.accessibilityIdentifier,
              !text.isEmpty else { return }
        copyText(text)
    }
}
#endif
