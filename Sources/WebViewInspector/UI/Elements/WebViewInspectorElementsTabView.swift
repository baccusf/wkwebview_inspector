//
//  WebViewInspectorElementsTabView.swift
//  WebViewInspector
//
//  DevTools Elements inspector tab showing the selected HTML element's
//  selector/XPath, quick mobile-friendly live DOM mutations (Hide/Show,
//  Delete+Undo, Duplicate, Edit Text, Attributes, Inline Styles, +HTML),
//  DOM traversal chips, Chrome-style Box Model diagram, Computed Styles
//  filter, outerHTML preview, and `window.$0` Console integration.
//

#if canImport(UIKit)
import UIKit

/// DevTools Elements tab for inspecting and live-editing DOM elements.
final class WebViewInspectorElementsTabView: UIView {

    // MARK: - Composer Mode

    private enum ComposerMode {
        case text
        case attribute
        case style
        case childHtml
    }

    // MARK: - Callbacks

    var onStartPicker: (() -> Void)?
    var onClearHighlight: (() -> Void)?
    var onNavigateNode: ((WebViewInspectorElementDirection, Int?) -> Void)?
    var onUseInConsole: (() -> Void)?
    var onToggleVisibility: (() -> Void)?
    var onDeleteElement: (() -> Void)?
    var onUndoDelete: (() -> Void)?
    var onDuplicateElement: (() -> Void)?
    var onSetText: ((String) -> Void)?
    var onSetAttribute: ((String, String) -> Void)?
    var onRemoveAttribute: ((String) -> Void)?
    var onSetStyle: ((String, String) -> Void)?
    var onInsertChildHtml: ((String) -> Void)?

    // MARK: - State

    private var theme: WebViewInspectorTheme
    private var localizations: WebViewInspectorLocalizations
    private var activeWebView: WebViewInspectorInstance?
    private var selectedElement: WebViewInspectorElementInfo?
    private var styleQuery: String = ""
    private var composerMode: ComposerMode?
    private var copiedWorkItem: DispatchWorkItem?

    // MARK: - Layout Views

    private let outerCard = UIView()
    private let toolbarView = UIView()
    private let pickButton = UIButton(type: .system)
    private let undoButton = UIButton(type: .system)
    private let copiedBadge: WebViewInspectorCopiedBadge
    private let consoleRefButton = UIButton(type: .system)
    private let clearHighlightButton = UIButton(type: .system)

    private let composerContainer = UIView()
    private let composerPrimaryField: WebViewInspectorCompactTextField
    private let composerSecondaryField: WebViewInspectorCompactTextField
    private let composerNoteLabel = UILabel()
    private let composerSnippetsRow = WebViewInspectorWrapView(horizontalSpacing: 4, verticalSpacing: 4)
    private let composerCancelButton = UIButton(type: .system)
    private let composerSaveButton = UIButton(type: .system)

    private let bodyContainer = UIView()
    private let emptyStateView: WebViewInspectorEmptyStateView
    private let scrollView = UIScrollView()
    private let detailsStack = UIStackView()

    // Reusable cards inside detailsStack
    private let summaryCard: WebViewInspectorSectionCard
    private let navCard: WebViewInspectorSectionCard
    private let boxModelView: WebViewInspectorBoxModelView
    private let attributesCard: WebViewInspectorSectionCard
    private let stylesCard: WebViewInspectorSectionCard
    private let outerHtmlCard: WebViewInspectorSectionCard
    private let styleSearchField: WebViewInspectorCompactTextField
    private let stylesListStack = UIStackView()

    // MARK: - Init

    init(theme: WebViewInspectorTheme, localizations: WebViewInspectorLocalizations) {
        self.theme = theme
        self.localizations = localizations
        self.copiedBadge = WebViewInspectorCopiedBadge(theme: theme)
        self.composerPrimaryField = WebViewInspectorCompactTextField(placeholder: "", theme: theme)
        self.composerSecondaryField = WebViewInspectorCompactTextField(placeholder: "", theme: theme)
        self.emptyStateView = WebViewInspectorEmptyStateView(
            icon: "scope",
            message: localizations.noElementSelected,
            accentIcon: true,
            theme: theme
        )
        self.summaryCard = WebViewInspectorSectionCard(theme: theme)
        self.navCard = WebViewInspectorSectionCard(theme: theme)
        self.boxModelView = WebViewInspectorBoxModelView(title: localizations.boxModelTitle, theme: theme)
        self.attributesCard = WebViewInspectorSectionCard(theme: theme)
        self.stylesCard = WebViewInspectorSectionCard(theme: theme)
        self.outerHtmlCard = WebViewInspectorSectionCard(theme: theme)
        self.styleSearchField = WebViewInspectorCompactTextField(
            placeholder: localizations.styleSearchPlaceholder,
            theme: theme,
            height: 26
        )
        super.init(frame: .zero)
        setupViews()
        applyTheme()
        render()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Setup

    private func setupViews() {
        outerCard.layer.cornerRadius = 8
        outerCard.layer.borderWidth = 1
        outerCard.clipsToBounds = true
        outerCard.translatesAutoresizingMaskIntoConstraints = false
        addSubview(outerCard)

        NSLayoutConstraint.activate([
            outerCard.topAnchor.constraint(equalTo: topAnchor, constant: 4),
            outerCard.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 8),
            outerCard.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -8),
            outerCard.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -8)
        ])

        let mainColumn = UIStackView(arrangedSubviews: [toolbarView, composerContainer, bodyContainer])
        mainColumn.axis = .vertical
        mainColumn.spacing = 0
        mainColumn.translatesAutoresizingMaskIntoConstraints = false
        outerCard.addSubview(mainColumn)

        NSLayoutConstraint.activate([
            mainColumn.topAnchor.constraint(equalTo: outerCard.topAnchor),
            mainColumn.leadingAnchor.constraint(equalTo: outerCard.leadingAnchor),
            mainColumn.trailingAnchor.constraint(equalTo: outerCard.trailingAnchor),
            mainColumn.bottomAnchor.constraint(equalTo: outerCard.bottomAnchor)
        ])

        setupToolbar()
        setupComposer()
        setupBody()
    }

    private func setupToolbar() {
        toolbarView.layer.borderWidth = 0

        let symCfg = UIImage.SymbolConfiguration(pointSize: 10.5, weight: .semibold)
        var pickCfg = UIButton.Configuration.plain()
        pickCfg.contentInsets = NSDirectionalEdgeInsets(top: 4, leading: 8, bottom: 4, trailing: 8)
        pickCfg.imagePadding = 4
        pickCfg.image = UIImage(systemName: "scope", withConfiguration: symCfg)
        pickButton.configuration = pickCfg
        pickButton.layer.cornerRadius = 5
        pickButton.addAction(UIAction { [weak self] _ in
            self?.onStartPicker?()
        }, for: .touchUpInside)

        var undoCfg = UIButton.Configuration.plain()
        undoCfg.contentInsets = NSDirectionalEdgeInsets(top: 4, leading: 7, bottom: 4, trailing: 7)
        undoCfg.imagePadding = 3
        undoCfg.image = UIImage(systemName: "arrow.uturn.backward", withConfiguration: symCfg)
        undoButton.configuration = undoCfg
        undoButton.layer.cornerRadius = 5
        undoButton.layer.borderWidth = 0.7
        undoButton.isHidden = true
        undoButton.addAction(UIAction { [weak self] _ in
            self?.onUndoDelete?()
        }, for: .touchUpInside)

        var refCfg = UIButton.Configuration.plain()
        refCfg.contentInsets = NSDirectionalEdgeInsets(top: 3, leading: 6, bottom: 3, trailing: 6)
        refCfg.attributedTitle = AttributedString(
            "$0",
            attributes: AttributeContainer([.font: UIFont.monospacedSystemFont(ofSize: 10, weight: .bold)])
        )
        consoleRefButton.configuration = refCfg
        consoleRefButton.layer.cornerRadius = 4
        consoleRefButton.layer.borderWidth = 0.7
        consoleRefButton.addAction(UIAction { [weak self] _ in
            self?.onUseInConsole?()
        }, for: .touchUpInside)

        var clearCfg = UIButton.Configuration.plain()
        clearCfg.contentInsets = NSDirectionalEdgeInsets(top: 4, leading: 5, bottom: 4, trailing: 5)
        clearCfg.image = UIImage(systemName: "square.stack.3d.up.slash", withConfiguration: symCfg)
        clearHighlightButton.configuration = clearCfg
        clearHighlightButton.layer.cornerRadius = 4
        clearHighlightButton.layer.borderWidth = 0.7
        clearHighlightButton.addAction(UIAction { [weak self] _ in
            self?.onClearHighlight?()
        }, for: .touchUpInside)

        let spacer = UIView()
        spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)

        let row = UIStackView(arrangedSubviews: [
            pickButton, undoButton, copiedBadge, spacer, consoleRefButton, clearHighlightButton
        ])
        row.axis = .horizontal
        row.spacing = 6
        row.alignment = .center
        row.translatesAutoresizingMaskIntoConstraints = false
        toolbarView.addSubview(row)

        let borderLine = UIView()
        borderLine.tag = 9901
        borderLine.translatesAutoresizingMaskIntoConstraints = false
        toolbarView.addSubview(borderLine)

        NSLayoutConstraint.activate([
            row.topAnchor.constraint(equalTo: toolbarView.topAnchor, constant: 6),
            row.bottomAnchor.constraint(equalTo: toolbarView.bottomAnchor, constant: -6),
            row.leadingAnchor.constraint(equalTo: toolbarView.leadingAnchor, constant: 8),
            row.trailingAnchor.constraint(equalTo: toolbarView.trailingAnchor, constant: -8),

            borderLine.leadingAnchor.constraint(equalTo: toolbarView.leadingAnchor),
            borderLine.trailingAnchor.constraint(equalTo: toolbarView.trailingAnchor),
            borderLine.bottomAnchor.constraint(equalTo: toolbarView.bottomAnchor),
            borderLine.heightAnchor.constraint(equalToConstant: 0.8)
        ])
    }

    private func setupComposer() {
        composerContainer.isHidden = true

        composerNoteLabel.font = .systemFont(ofSize: 9.5, weight: .medium)
        composerNoteLabel.numberOfLines = 1
        composerNoteLabel.isHidden = true

        let fieldsRow = UIStackView(arrangedSubviews: [composerPrimaryField, composerSecondaryField])
        fieldsRow.axis = .horizontal
        fieldsRow.spacing = 6
        fieldsRow.distribution = .fillEqually

        var cancelCfg = UIButton.Configuration.plain()
        cancelCfg.contentInsets = NSDirectionalEdgeInsets(top: 4, leading: 10, bottom: 4, trailing: 10)
        composerCancelButton.configuration = cancelCfg
        composerCancelButton.layer.cornerRadius = 5
        composerCancelButton.layer.borderWidth = 0.8
        composerCancelButton.addAction(UIAction { [weak self] _ in
            self?.closeComposer()
        }, for: .touchUpInside)

        var saveCfg = UIButton.Configuration.plain()
        saveCfg.contentInsets = NSDirectionalEdgeInsets(top: 4, leading: 12, bottom: 4, trailing: 12)
        composerSaveButton.configuration = saveCfg
        composerSaveButton.layer.cornerRadius = 5
        composerSaveButton.addAction(UIAction { [weak self] _ in
            self?.submitComposer()
        }, for: .touchUpInside)

        let spacer = UIView()
        spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)

        let buttonsRow = UIStackView(arrangedSubviews: [spacer, composerCancelButton, composerSaveButton])
        buttonsRow.axis = .horizontal
        buttonsRow.spacing = 6

        let col = UIStackView(arrangedSubviews: [fieldsRow, composerNoteLabel, composerSnippetsRow, buttonsRow])
        col.axis = .vertical
        col.spacing = 6
        col.translatesAutoresizingMaskIntoConstraints = false
        composerContainer.addSubview(col)

        let borderLine = UIView()
        borderLine.tag = 9902
        borderLine.translatesAutoresizingMaskIntoConstraints = false
        composerContainer.addSubview(borderLine)

        NSLayoutConstraint.activate([
            col.topAnchor.constraint(equalTo: composerContainer.topAnchor, constant: 8),
            col.bottomAnchor.constraint(equalTo: composerContainer.bottomAnchor, constant: -8),
            col.leadingAnchor.constraint(equalTo: composerContainer.leadingAnchor, constant: 8),
            col.trailingAnchor.constraint(equalTo: composerContainer.trailingAnchor, constant: -8),

            borderLine.leadingAnchor.constraint(equalTo: composerContainer.leadingAnchor),
            borderLine.trailingAnchor.constraint(equalTo: composerContainer.trailingAnchor),
            borderLine.bottomAnchor.constraint(equalTo: composerContainer.bottomAnchor),
            borderLine.heightAnchor.constraint(equalToConstant: 0.8)
        ])
    }

    private func setupBody() {
        emptyStateView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.alwaysBounceVertical = true
        scrollView.keyboardDismissMode = .interactive

        bodyContainer.addSubview(emptyStateView)
        bodyContainer.addSubview(scrollView)

        NSLayoutConstraint.activate([
            emptyStateView.topAnchor.constraint(equalTo: bodyContainer.topAnchor),
            emptyStateView.leadingAnchor.constraint(equalTo: bodyContainer.leadingAnchor),
            emptyStateView.trailingAnchor.constraint(equalTo: bodyContainer.trailingAnchor),
            emptyStateView.bottomAnchor.constraint(equalTo: bodyContainer.bottomAnchor),

            scrollView.topAnchor.constraint(equalTo: bodyContainer.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: bodyContainer.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: bodyContainer.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: bodyContainer.bottomAnchor)
        ])

        detailsStack.axis = .vertical
        detailsStack.spacing = 8
        detailsStack.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(detailsStack)

        NSLayoutConstraint.activate([
            detailsStack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: 8),
            detailsStack.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor, constant: 8),
            detailsStack.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor, constant: -8),
            detailsStack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -8),
            detailsStack.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor, constant: -16)
        ])

        styleSearchField.addTarget(self, action: #selector(styleSearchChanged), for: .editingChanged)
        stylesListStack.axis = .vertical
        stylesListStack.spacing = 4

        detailsStack.addArrangedSubview(summaryCard)
        detailsStack.addArrangedSubview(navCard)
        detailsStack.addArrangedSubview(boxModelView)
        detailsStack.addArrangedSubview(attributesCard)
        detailsStack.addArrangedSubview(stylesCard)
        detailsStack.addArrangedSubview(outerHtmlCard)
    }

    // MARK: - Public Updates

    func update(
        activeWebView: WebViewInspectorInstance?,
        selectedElement: WebViewInspectorElementInfo?
    ) {
        self.activeWebView = activeWebView
        let previousTag = self.selectedElement?.displayTag
        self.selectedElement = selectedElement
        if selectedElement == nil || previousTag != selectedElement?.displayTag {
            closeComposer()
        }
        render()
    }

    func updateStyle(theme: WebViewInspectorTheme, localizations: WebViewInspectorLocalizations) {
        self.theme = theme
        self.localizations = localizations
        applyTheme()
        render()
    }

    func dismissKeyboard() {
        endEditing(true)
    }

    // MARK: - Composer Logic

    private func openComposer(mode: ComposerMode, primary: String = "", secondary: String = "") {
        composerMode = mode
        composerPrimaryField.text = primary
        composerSecondaryField.text = secondary

        let isTwoField = (mode == .attribute || mode == .style)
        composerSecondaryField.isHidden = !isTwoField

        let primaryHint: String
        let secondaryHint: String
        switch mode {
        case .text:
            primaryHint = "New textContent..."
            secondaryHint = ""
        case .attribute:
            primaryHint = "Attribute (e.g. class, disabled)"
            secondaryHint = "Value"
        case .style:
            primaryHint = "Property (e.g. color, padding)"
            secondaryHint = "Value (empty to remove)"
        case .childHtml:
            primaryHint = "HTML (e.g. <div>Hello</div>)"
            secondaryHint = ""
        }

        composerPrimaryField.applyTheme(theme, placeholder: primaryHint)
        composerSecondaryField.applyTheme(theme, placeholder: secondaryHint)

        let showChildWarning = (mode == .text && (selectedElement?.children.isEmpty == false))
        composerNoteLabel.isHidden = !showChildWarning
        composerNoteLabel.text = localizations.editTextReplacesChildrenNote

        composerSnippetsRow.isHidden = (mode != .childHtml)
        if mode == .childHtml {
            let divChip = WebViewInspectorActionChip(icon: "chevron.left.forwardslash.chevron.right", title: "<div>", theme: theme) { [weak self] in
                self?.composerPrimaryField.text = "<div style=\"padding:8px;background:#dbeafe;border-radius:6px;\">Inserted div</div>"
            }
            let pChip = WebViewInspectorActionChip(icon: "chevron.left.forwardslash.chevron.right", title: "<p>", theme: theme) { [weak self] in
                self?.composerPrimaryField.text = "<p style=\"margin:6px 0;\">Inserted paragraph</p>"
            }
            let btnChip = WebViewInspectorActionChip(icon: "chevron.left.forwardslash.chevron.right", title: "<button>", theme: theme) { [weak self] in
                self?.composerPrimaryField.text = "<button style=\"padding:6px 12px;border-radius:6px;\">Test Button</button>"
            }
            composerSnippetsRow.setItems([divChip, pChip, btnChip])
        }

        composerContainer.isHidden = false
        composerPrimaryField.becomeFirstResponder()
    }

    private func closeComposer() {
        composerMode = nil
        composerPrimaryField.text = ""
        composerSecondaryField.text = ""
        composerContainer.isHidden = true
        endEditing(true)
    }

    private func submitComposer() {
        guard let mode = composerMode else { return }
        let rawPrimary = composerPrimaryField.text ?? ""
        let trimmedPrimary = rawPrimary.trimmingCharacters(in: .whitespacesAndNewlines)
        let secondary = composerSecondaryField.text ?? ""

        switch mode {
        case .text:
            onSetText?(rawPrimary)
        case .attribute:
            guard !trimmedPrimary.isEmpty else { return }
            onSetAttribute?(trimmedPrimary, secondary)
        case .style:
            guard !trimmedPrimary.isEmpty else { return }
            onSetStyle?(trimmedPrimary, secondary.trimmingCharacters(in: .whitespacesAndNewlines))
        case .childHtml:
            guard !trimmedPrimary.isEmpty else { return }
            onInsertChildHtml?(rawPrimary)
        }
        closeComposer()
    }

    // MARK: - Rendering

    private func render() {
        let hasWebView = (activeWebView != nil)
        let element = selectedElement

        pickButton.isEnabled = hasWebView
        pickButton.alpha = hasWebView ? 1.0 : 0.45

        let hasSelection = (element != nil)
        undoButton.isHidden = !(element?.canUndoDelete ?? false)
        consoleRefButton.isHidden = !hasSelection
        clearHighlightButton.isHidden = !hasSelection

        if !hasWebView {
            emptyStateView.update(
                icon: "safari",
                message: localizations.noWebViewAvailable,
                accentIcon: false,
                theme: theme
            )
            emptyStateView.isHidden = false
            scrollView.isHidden = true
            return
        }

        guard let el = element else {
            emptyStateView.update(
                icon: "scope",
                message: localizations.noElementSelected,
                accentIcon: true,
                theme: theme
            )
            emptyStateView.isHidden = false
            scrollView.isHidden = true
            return
        }

        emptyStateView.isHidden = true
        scrollView.isHidden = false

        renderSummaryCard(el)
        renderNavCard(el)
        boxModelView.update(box: el.boxModel, title: localizations.boxModelTitle, theme: theme)
        renderAttributesCard(el)
        renderComputedStylesCard(el)
        renderOuterHtmlCard(el)
    }

    private func clearStack(_ stack: UIStackView) {
        for sub in stack.arrangedSubviews {
            stack.removeArrangedSubview(sub)
            sub.removeFromSuperview()
        }
    }

    private func renderSummaryCard(_ el: WebViewInspectorElementInfo) {
        clearStack(summaryCard.contentStack)
        summaryCard.applyTheme(theme)

        // Header row: displayTag + HIDDEN + dimensions
        let tagLabel = UILabel()
        tagLabel.text = el.displayTag
        tagLabel.font = .monospacedSystemFont(ofSize: 11.5, weight: .bold)
        tagLabel.textColor = theme.jsonKey
        tagLabel.lineBreakMode = .byTruncatingTail
        tagLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        let dimPill = makeBadge(text: el.boxModel.dimensionsLabel, textColor: theme.textSecondary, bgColor: theme.surfaceSubtle)

        var topViews: [UIView] = [tagLabel]
        if el.isHidden {
            topViews.append(makeBadge(text: "HIDDEN", textColor: theme.warnColor, bgColor: theme.warnColor.withAlphaComponent(0.16)))
        }
        topViews.append(dimPill)

        let topRow = UIStackView(arrangedSubviews: topViews)
        topRow.axis = .horizontal
        topRow.spacing = 4
        topRow.alignment = .center
        summaryCard.contentStack.addArrangedSubview(topRow)

        if el.isInsideShadowDom {
            let shadowRow = UIStackView(arrangedSubviews: [
                makeBadge(text: "Shadow DOM", textColor: theme.warnColor, bgColor: theme.warnColor.withAlphaComponent(0.16)),
                UIView()
            ])
            shadowRow.axis = .horizontal
            summaryCard.contentStack.addArrangedSubview(shadowRow)
        }

        let selectorLabel = UILabel()
        selectorLabel.text = el.cssSelector
        selectorLabel.font = .monospacedSystemFont(ofSize: 9.5, weight: .regular)
        selectorLabel.textColor = theme.textSecondary
        selectorLabel.numberOfLines = 2
        summaryCard.contentStack.addArrangedSubview(selectorLabel)

        if let preview = el.textPreview, !preview.isEmpty {
            let textLabel = UILabel()
            textLabel.text = "\"\(preview)\""
            textLabel.font = .monospacedSystemFont(ofSize: 9.5, weight: .regular)
            textLabel.textColor = theme.jsonString
            textLabel.numberOfLines = 2
            summaryCard.contentStack.addArrangedSubview(textLabel)
        }

        // Live DOM editing chips
        let editWrap = WebViewInspectorWrapView(horizontalSpacing: 5, verticalSpacing: 5)
        let hideChip = WebViewInspectorActionChip(
            icon: el.isHidden ? "eye" : "eye.slash",
            title: el.isHidden ? localizations.showElement : localizations.hideElement,
            style: el.isHidden ? .highlight : .normal,
            theme: theme
        ) { [weak self] in
            self?.onToggleVisibility?()
        }
        let textChip = WebViewInspectorActionChip(
            icon: "textformat",
            title: localizations.editText,
            theme: theme
        ) { [weak self] in
            self?.openComposer(mode: .text, primary: el.textPreview ?? "")
        }
        let dupChip = WebViewInspectorActionChip(
            icon: "plus.square.on.square",
            title: localizations.duplicateElement,
            theme: theme
        ) { [weak self] in
            self?.onDuplicateElement?()
        }
        let htmlChip = WebViewInspectorActionChip(
            icon: "plus.rectangle.on.rectangle",
            title: localizations.addChildHtml,
            theme: theme
        ) { [weak self] in
            self?.openComposer(mode: .childHtml)
        }
        let delChip = WebViewInspectorActionChip(
            icon: "trash",
            title: localizations.deleteElement,
            style: .danger,
            theme: theme
        ) { [weak self] in
            self?.onDeleteElement?()
        }
        editWrap.setItems([hideChip, textChip, dupChip, htmlChip, delChip])
        summaryCard.contentStack.addArrangedSubview(editWrap)

        // Copy & Console chips
        let copyWrap = WebViewInspectorWrapView(horizontalSpacing: 5, verticalSpacing: 5)
        var copyChips: [UIView] = [
            WebViewInspectorActionChip(icon: "doc.on.doc", title: "CSS Selector", theme: theme) { [weak self] in
                self?.copyText(el.cssSelector)
            }
        ]
        if !el.xpath.isEmpty {
            copyChips.append(
                WebViewInspectorActionChip(icon: "doc.on.doc", title: "XPath", theme: theme) { [weak self] in
                    self?.copyText(el.xpath)
                }
            )
        }
        copyChips.append(
            WebViewInspectorActionChip(
                icon: "terminal",
                title: localizations.useInConsoleLabel,
                style: .highlight,
                theme: theme
            ) { [weak self] in
                self?.onUseInConsole?()
            }
        )
        copyWrap.setItems(copyChips)
        summaryCard.contentStack.addArrangedSubview(copyWrap)
    }

    private func renderNavCard(_ el: WebViewInspectorElementInfo) {
        clearStack(navCard.contentStack)
        navCard.applyTheme(theme)

        var navChips: [UIView] = []
        if let parent = el.parent {
            navChips.append(
                WebViewInspectorActionChip(
                    icon: "arrow.up",
                    title: "\(localizations.parentNodeLabel): \(parent.displayLabel)",
                    theme: theme
                ) { [weak self] in
                    self?.onNavigateNode?(.parent, nil)
                }
            )
        }
        if el.hasPrevSibling {
            navChips.append(
                WebViewInspectorActionChip(icon: "arrow.left", title: "Prev", theme: theme) { [weak self] in
                    self?.onNavigateNode?(.prevSibling, nil)
                }
            )
        }
        if el.hasNextSibling {
            navChips.append(
                WebViewInspectorActionChip(icon: "arrow.right", title: "Next", theme: theme) { [weak self] in
                    self?.onNavigateNode?(.nextSibling, nil)
                }
            )
        }

        if navChips.isEmpty && el.children.isEmpty {
            navCard.isHidden = true
            return
        }
        navCard.isHidden = false

        if !navChips.isEmpty {
            let navWrap = WebViewInspectorWrapView(horizontalSpacing: 5, verticalSpacing: 5)
            navWrap.setItems(navChips)
            navCard.contentStack.addArrangedSubview(navWrap)
        }

        if !el.children.isEmpty {
            let childHeader = UILabel()
            childHeader.text = "\(localizations.childrenNodesLabel) (\(el.children.count))"
            childHeader.font = .systemFont(ofSize: 9.5, weight: .semibold)
            childHeader.textColor = theme.textMuted
            navCard.contentStack.addArrangedSubview(childHeader)

            let childWrap = WebViewInspectorWrapView(horizontalSpacing: 4, verticalSpacing: 4)
            let childChips: [UIView] = el.children.prefix(12).map { child in
                WebViewInspectorActionChip(
                    icon: "arrow.turn.down.right",
                    title: child.displayLabel,
                    theme: theme
                ) { [weak self] in
                    self?.onNavigateNode?(.child, child.childIndex ?? 0)
                }
            }
            childWrap.setItems(childChips)
            navCard.contentStack.addArrangedSubview(childWrap)
        }
    }

    private func renderAttributesCard(_ el: WebViewInspectorElementInfo) {
        clearStack(attributesCard.contentStack)
        attributesCard.applyTheme(theme)

        let sortedKeys = el.attributes.keys.sorted()
        let headerRow = makeCardHeader(
            title: "\(localizations.attributesTitle) (\(sortedKeys.count))",
            actionIcon: "plus",
            actionTint: theme.accent
        ) { [weak self] in
            self?.openComposer(mode: .attribute)
        }
        attributesCard.contentStack.addArrangedSubview(headerRow)

        for key in sortedKeys {
            let value = el.attributes[key] ?? ""
            let row = makeEditableKeyValueRow(
                key: key,
                value: value,
                keyColor: theme.jsonKey,
                valueColor: theme.jsonString,
                onTapRow: { [weak self] in
                    self?.openComposer(mode: .attribute, primary: key, secondary: value)
                },
                trailingIcon: "xmark",
                trailingTint: theme.errorColor.withAlphaComponent(0.85),
                onTapTrailing: { [weak self] in
                    self?.onRemoveAttribute?(key)
                }
            )
            attributesCard.contentStack.addArrangedSubview(row)
        }
    }

    private func renderComputedStylesCard(_ el: WebViewInspectorElementInfo) {
        stylesCard.applyTheme(theme)
        stylesCard.isHidden = el.computedStyles.isEmpty
        guard !el.computedStyles.isEmpty else { return }

        if stylesCard.contentStack.arrangedSubviews.isEmpty {
            let headerRow = makeCardHeader(
                title: "\(localizations.computedStylesTitle) (\(el.computedStyles.count))",
                actionIcon: "plus",
                actionTint: theme.accent
            ) { [weak self] in
                self?.openComposer(mode: .style)
            }
            headerRow.tag = 9910
            stylesCard.contentStack.addArrangedSubview(headerRow)
            stylesCard.contentStack.addArrangedSubview(styleSearchField)
            stylesCard.contentStack.addArrangedSubview(stylesListStack)
        }

        styleSearchField.applyTheme(theme, placeholder: localizations.styleSearchPlaceholder)
        renderFilteredStyles(el)
    }

    private func renderFilteredStyles(_ el: WebViewInspectorElementInfo) {
        let query = styleQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let filtered = el.computedStyles
            .sorted(by: { $0.key < $1.key })
            .filter { pair in
                query.isEmpty
                    || pair.key.lowercased().contains(query)
                    || pair.value.lowercased().contains(query)
            }

        if let header = stylesCard.contentStack.arrangedSubviews.first as? UIStackView,
           let titleLabel = header.arrangedSubviews.first as? UILabel {
            titleLabel.text = "\(localizations.computedStylesTitle) (\(filtered.count))"
            titleLabel.textColor = theme.textSecondary
        }

        clearStack(stylesListStack)
        for (prop, val) in filtered {
            let row = makeEditableKeyValueRow(
                key: prop,
                value: val,
                keyColor: theme.textSecondary,
                valueColor: theme.textPrimary,
                onTapRow: { [weak self] in
                    self?.openComposer(mode: .style, primary: prop, secondary: val)
                },
                trailingIcon: "pencil",
                trailingTint: theme.textMuted.withAlphaComponent(0.75),
                onTapTrailing: { [weak self] in
                    self?.openComposer(mode: .style, primary: prop, secondary: val)
                }
            )
            stylesListStack.addArrangedSubview(row)
        }
    }

    private func renderOuterHtmlCard(_ el: WebViewInspectorElementInfo) {
        clearStack(outerHtmlCard.contentStack)
        outerHtmlCard.applyTheme(theme)

        guard let html = el.outerHtmlPreview, !html.isEmpty else {
            outerHtmlCard.isHidden = true
            return
        }
        outerHtmlCard.isHidden = false

        let headerRow = makeCardHeader(
            title: "outerHTML",
            actionIcon: "doc.on.doc",
            actionTint: theme.textMuted
        ) { [weak self] in
            self?.copyText(html)
        }
        outerHtmlCard.contentStack.addArrangedSubview(headerRow)

        let codeLabel = UILabel()
        codeLabel.text = html
        codeLabel.font = .monospacedSystemFont(ofSize: 9.5, weight: .regular)
        codeLabel.textColor = theme.textMuted
        codeLabel.numberOfLines = 6
        codeLabel.lineBreakMode = .byTruncatingTail
        outerHtmlCard.contentStack.addArrangedSubview(codeLabel)
    }

    // MARK: - Helpers

    private func makeBadge(text: String, textColor: UIColor, bgColor: UIColor) -> UIView {
        let pill = UIView()
        pill.backgroundColor = bgColor
        pill.layer.cornerRadius = 4

        let lbl = UILabel()
        lbl.text = text
        lbl.font = .monospacedSystemFont(ofSize: 9, weight: .bold)
        lbl.textColor = textColor
        lbl.setContentHuggingPriority(.required, for: .horizontal)
        lbl.setContentCompressionResistancePriority(.required, for: .horizontal)
        lbl.translatesAutoresizingMaskIntoConstraints = false
        pill.addSubview(lbl)

        NSLayoutConstraint.activate([
            lbl.topAnchor.constraint(equalTo: pill.topAnchor, constant: 2),
            lbl.bottomAnchor.constraint(equalTo: pill.bottomAnchor, constant: -2),
            lbl.leadingAnchor.constraint(equalTo: pill.leadingAnchor, constant: 5),
            lbl.trailingAnchor.constraint(equalTo: pill.trailingAnchor, constant: -5)
        ])
        return pill
    }

    private func makeCardHeader(
        title: String,
        actionIcon: String,
        actionTint: UIColor,
        onTap: @escaping () -> Void
    ) -> UIStackView {
        let titleLabel = UILabel()
        titleLabel.text = title
        titleLabel.font = .systemFont(ofSize: 10, weight: .bold)
        titleLabel.textColor = theme.textSecondary

        let spacer = UIView()
        spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)

        let btn = UIButton(type: .system)
        let symCfg = UIImage.SymbolConfiguration(pointSize: 11, weight: .semibold)
        btn.setImage(UIImage(systemName: actionIcon, withConfiguration: symCfg), for: .normal)
        btn.tintColor = actionTint
        btn.addAction(UIAction { _ in onTap() }, for: .touchUpInside)

        let row = UIStackView(arrangedSubviews: [titleLabel, spacer, btn])
        row.axis = .horizontal
        row.alignment = .center
        return row
    }

    private func makeEditableKeyValueRow(
        key: String,
        value: String,
        keyColor: UIColor,
        valueColor: UIColor,
        onTapRow: @escaping () -> Void,
        trailingIcon: String,
        trailingTint: UIColor,
        onTapTrailing: @escaping () -> Void
    ) -> UIView {
        let textBtn = UIButton(type: .system)
        textBtn.contentHorizontalAlignment = .leading
        textBtn.titleLabel?.numberOfLines = 2
        textBtn.titleLabel?.lineBreakMode = .byTruncatingTail

        let attr = NSMutableAttributedString(
            string: "\(key): ",
            attributes: [
                .font: UIFont.monospacedSystemFont(ofSize: 10, weight: .semibold),
                .foregroundColor: keyColor
            ]
        )
        attr.append(
            NSAttributedString(
                string: value,
                attributes: [
                    .font: UIFont.monospacedSystemFont(ofSize: 10, weight: .regular),
                    .foregroundColor: valueColor
                ]
            )
        )
        textBtn.setAttributedTitle(attr, for: .normal)
        textBtn.addAction(UIAction { _ in onTapRow() }, for: .touchUpInside)

        let trailingBtn = UIButton(type: .system)
        let symCfg = UIImage.SymbolConfiguration(pointSize: 10, weight: .semibold)
        trailingBtn.setImage(UIImage(systemName: trailingIcon, withConfiguration: symCfg), for: .normal)
        trailingBtn.tintColor = trailingTint
        trailingBtn.setContentHuggingPriority(.required, for: .horizontal)
        trailingBtn.setContentCompressionResistancePriority(.required, for: .horizontal)
        trailingBtn.addAction(UIAction { _ in onTapTrailing() }, for: .touchUpInside)

        let row = UIStackView(arrangedSubviews: [textBtn, trailingBtn])
        row.axis = .horizontal
        row.spacing = 4
        row.alignment = .center
        return row
    }

    private func copyText(_ text: String) {
        UIPasteboard.general.string = text
        copiedWorkItem?.cancel()
        copiedBadge.show(text: localizations.copied)
        let item = DispatchWorkItem { [weak self] in
            self?.copiedBadge.hide()
        }
        copiedWorkItem = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.4, execute: item)
    }

    @objc private func styleSearchChanged() {
        styleQuery = styleSearchField.text ?? ""
        if let el = selectedElement {
            renderFilteredStyles(el)
        }
    }

    // MARK: - Styling

    private func applyTheme() {
        outerCard.backgroundColor = theme.consoleBackground
        outerCard.layer.borderColor = theme.border.cgColor

        toolbarView.backgroundColor = theme.surfaceElevated
        toolbarView.viewWithTag(9901)?.backgroundColor = theme.border

        pickButton.configuration?.attributedTitle = AttributedString(
            localizations.pickElement,
            attributes: AttributeContainer([.font: UIFont.systemFont(ofSize: 10.5, weight: .semibold)])
        )
        pickButton.configuration?.baseForegroundColor = .white
        pickButton.backgroundColor = theme.accent

        undoButton.configuration?.attributedTitle = AttributedString(
            localizations.undoDelete,
            attributes: AttributeContainer([.font: UIFont.systemFont(ofSize: 10, weight: .semibold)])
        )
        undoButton.configuration?.baseForegroundColor = theme.accent
        undoButton.backgroundColor = theme.accentSoft
        undoButton.layer.borderColor = theme.accent.withAlphaComponent(0.45).cgColor

        copiedBadge.applyTheme(theme)

        consoleRefButton.configuration?.baseForegroundColor = theme.accent
        consoleRefButton.backgroundColor = theme.accentSoft
        consoleRefButton.layer.borderColor = theme.accent.withAlphaComponent(0.45).cgColor

        clearHighlightButton.configuration?.baseForegroundColor = theme.textSecondary
        clearHighlightButton.backgroundColor = theme.surfaceSubtle
        clearHighlightButton.layer.borderColor = theme.border.cgColor
        clearHighlightButton.accessibilityLabel = localizations.clearHighlightTooltip

        composerContainer.backgroundColor = theme.surfaceSubtle
        composerContainer.viewWithTag(9902)?.backgroundColor = theme.border
        composerNoteLabel.textColor = theme.warnColor

        composerCancelButton.configuration?.attributedTitle = AttributedString(
            localizations.cancel,
            attributes: AttributeContainer([.font: UIFont.systemFont(ofSize: 10, weight: .semibold)])
        )
        composerCancelButton.configuration?.baseForegroundColor = theme.textSecondary
        composerCancelButton.backgroundColor = theme.surfaceElevated
        composerCancelButton.layer.borderColor = theme.border.cgColor

        composerSaveButton.configuration?.attributedTitle = AttributedString(
            localizations.save,
            attributes: AttributeContainer([.font: UIFont.systemFont(ofSize: 10, weight: .bold)])
        )
        composerSaveButton.configuration?.baseForegroundColor = .white
        composerSaveButton.backgroundColor = theme.accent

        styleSearchField.applyTheme(theme, placeholder: localizations.styleSearchPlaceholder)
    }
}
#endif
