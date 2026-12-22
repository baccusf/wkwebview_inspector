//
//  WebViewInspectorImpl+Element.swift
//  WebViewInspector
//
//  Interactive HTML Element Picker and Live DOM Editing state management
//  for WebViewInspectorImpl.
//

import Foundation
import WebKit

extension WebViewInspectorImpl {

    @discardableResult
    public func startElementPicker(webViewId: String? = nil) async -> Bool {
        let resolution: (targetId: String, wkWebView: WKWebView, previousPickerId: String?)? = withStateLock {
            let candidateId: String?
            if let explicit = webViewId, !explicit.isEmpty {
                candidateId = explicit
            } else {
                candidateId = _activeWebViewId
            }
            guard let targetId = candidateId,
                  let wkWebView = registeredWebViews[targetId]?.wkWebView else {
                return nil
            }
            let prevId = (_isElementPickerActive && _elementPickerWebViewId != targetId)
                ? _elementPickerWebViewId
                : nil
            return (targetId, wkWebView, prevId)
        }

        guard let (targetId, wkWebView, previousPickerId) = resolution else {
            return false
        }

        if previousPickerId != nil {
            _ = await stopElementPicker(clearHighlight: true)
        }

        let started = await WebViewInspectorElementService.startPicker(
            webViewId: targetId,
            webView: wkWebView,
            onElementSelected: { [weak self] info in
                guard let self = self else { return }
                let shouldEmit: Bool = self.withStateLock {
                    guard !self.isDisposed else { return false }
                    self._isElementPickerActive = false
                    self._elementPickerWebViewId = nil
                    self._selectedElement = info
                    return true
                }
                guard shouldEmit else { return }
                self.elementPickerActiveSubject.send(false)
                self.selectedElementSubject.send(info)
                self.delegate?.inspectorDidSelectElement(info)
            }
        )

        if started {
            withStateLock {
                _isElementPickerActive = true
                _elementPickerWebViewId = targetId
            }
            elementPickerActiveSubject.send(true)
        }
        return started
    }

    @discardableResult
    public func stopElementPicker(clearHighlight: Bool = false) async -> Bool {
        let wkWebView: WKWebView? = withStateLock {
            let targetId = _elementPickerWebViewId ?? _activeWebViewId
            _isElementPickerActive = false
            _elementPickerWebViewId = nil
            return targetId.flatMap { registeredWebViews[$0]?.wkWebView }
        }
        elementPickerActiveSubject.send(false)

        guard let wkWebView = wkWebView else {
            return false
        }

        return await WebViewInspectorElementService.stopPicker(
            webView: wkWebView,
            clearHighlight: clearHighlight
        )
    }

    @discardableResult
    public func clearElementHighlight() async -> Bool {
        let wkWebView: WKWebView? = withStateLock {
            let targetId = _selectedElement?.webViewId ?? _activeWebViewId
            return targetId.flatMap { registeredWebViews[$0]?.wkWebView }
        }
        guard let wkWebView = wkWebView else { return false }
        return await WebViewInspectorElementService.clearHighlight(webView: wkWebView)
    }

    // MARK: - DOM Traversal & Live DOM Mutations

    private func runElementMutation(
        _ action: @MainActor (String, WKWebView) async -> WebViewInspectorElementInfo?
    ) async -> WebViewInspectorElementInfo? {
        let target: (id: String, webView: WKWebView)? = withStateLock {
            guard let targetId = _selectedElement?.webViewId ?? _activeWebViewId,
                  let wkWebView = registeredWebViews[targetId]?.wkWebView else {
                return nil
            }
            return (targetId, wkWebView)
        }
        guard let (targetId, wkWebView) = target else { return nil }

        let next = await action(targetId, wkWebView)
        if let next = next {
            let shouldEmit: Bool = withStateLock {
                guard !isDisposed else { return false }
                _selectedElement = next
                return true
            }
            if shouldEmit {
                selectedElementSubject.send(next)
                delegate?.inspectorDidSelectElement(next)
            }
        }
        return next
    }

    @discardableResult
    public func selectRelativeElement(
        _ direction: WebViewInspectorElementDirection,
        childIndex: Int? = nil
    ) async -> WebViewInspectorElementInfo? {
        return await runElementMutation { id, webView in
            await WebViewInspectorElementService.selectRelativeNode(
                webViewId: id,
                webView: webView,
                direction: direction,
                childIndex: childIndex
            )
        }
    }

    @discardableResult
    public func toggleSelectedElementVisibility() async -> WebViewInspectorElementInfo? {
        return await runElementMutation { id, webView in
            await WebViewInspectorElementService.toggleVisibility(webViewId: id, webView: webView)
        }
    }

    @discardableResult
    public func deleteSelectedElement() async -> WebViewInspectorElementInfo? {
        return await runElementMutation { id, webView in
            await WebViewInspectorElementService.deleteElement(webViewId: id, webView: webView)
        }
    }

    @discardableResult
    public func undoElementDelete() async -> WebViewInspectorElementInfo? {
        return await runElementMutation { id, webView in
            await WebViewInspectorElementService.undoDelete(webViewId: id, webView: webView)
        }
    }

    @discardableResult
    public func duplicateSelectedElement() async -> WebViewInspectorElementInfo? {
        return await runElementMutation { id, webView in
            await WebViewInspectorElementService.duplicateElement(webViewId: id, webView: webView)
        }
    }

    @discardableResult
    public func setSelectedElementText(_ text: String) async -> WebViewInspectorElementInfo? {
        return await runElementMutation { id, webView in
            await WebViewInspectorElementService.setText(webViewId: id, webView: webView, text: text)
        }
    }

    @discardableResult
    public func setSelectedElementAttribute(name: String, value: String) async -> WebViewInspectorElementInfo? {
        return await runElementMutation { id, webView in
            await WebViewInspectorElementService.setAttribute(
                webViewId: id,
                webView: webView,
                name: name,
                value: value
            )
        }
    }

    @discardableResult
    public func removeSelectedElementAttribute(name: String) async -> WebViewInspectorElementInfo? {
        return await runElementMutation { id, webView in
            await WebViewInspectorElementService.removeAttribute(
                webViewId: id,
                webView: webView,
                name: name
            )
        }
    }

    @discardableResult
    public func setSelectedElementStyle(property: String, value: String) async -> WebViewInspectorElementInfo? {
        return await runElementMutation { id, webView in
            await WebViewInspectorElementService.setInlineStyle(
                webViewId: id,
                webView: webView,
                property: property,
                value: value
            )
        }
    }

    @discardableResult
    public func insertChildHtmlIntoSelectedElement(_ html: String) async -> WebViewInspectorElementInfo? {
        return await runElementMutation { id, webView in
            await WebViewInspectorElementService.insertChildHtml(
                webViewId: id,
                webView: webView,
                html: html
            )
        }
    }

    // MARK: - Lifecycle Cleanup Helpers

    internal func cleanupElementStateForUnregisteredWebView(_ id: String, removedWebView: WKWebView?) {
        var stoppedPicker = false
        var clearedSelection = false

        withStateLock {
            if _elementPickerWebViewId == id {
                _isElementPickerActive = false
                _elementPickerWebViewId = nil
                stoppedPicker = true
            }
            if _selectedElement?.webViewId == id {
                _selectedElement = nil
                clearedSelection = true
            }
        }

        if stoppedPicker {
            elementPickerActiveSubject.send(false)
        }
        if clearedSelection {
            selectedElementSubject.send(nil)
            delegate?.inspectorDidSelectElement(nil)
        }
        if let removedWebView = removedWebView {
            Task { @MainActor in
                await WebViewInspectorElementService.cleanup(webView: removedWebView)
            }
        }
    }

    internal func clearSelectedElementForNavigation(webViewId: String) {
        var clearedSelection = false
        var stoppedPicker = false
        var targetWebView: WKWebView?

        withStateLock {
            if _selectedElement?.webViewId == webViewId {
                _selectedElement = nil
                clearedSelection = true
                targetWebView = registeredWebViews[webViewId]?.wkWebView
            }
            if _elementPickerWebViewId == webViewId {
                _isElementPickerActive = false
                _elementPickerWebViewId = nil
                stoppedPicker = true
                targetWebView = targetWebView ?? registeredWebViews[webViewId]?.wkWebView
            }
        }

        if stoppedPicker {
            elementPickerActiveSubject.send(false)
        }
        if clearedSelection {
            selectedElementSubject.send(nil)
            delegate?.inspectorDidSelectElement(nil)
        }
        if let targetWebView = targetWebView {
            Task { @MainActor in
                await WebViewInspectorElementService.stopPicker(webView: targetWebView, clearHighlight: true)
            }
        }
    }

    internal func cleanupElementHighlightOnHideOrDispose() {
        let state: (pickerActive: Bool, hasSelection: Bool) = withStateLock {
            (_isElementPickerActive, _selectedElement != nil)
        }
        if state.pickerActive {
            Task { [weak self] in
                await self?.stopElementPicker(clearHighlight: true)
            }
        } else if state.hasSelection {
            Task { [weak self] in
                await self?.clearElementHighlight()
            }
        }
    }
}
