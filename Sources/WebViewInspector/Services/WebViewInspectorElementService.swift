//
//  WebViewInspectorElementService.swift
//  WebViewInspector
//
//  Self-contained, CSP-safe JavaScript engine for interactive DOM Element Picking,
//  Chrome DevTools Box Model highlight overlays, Open Shadow DOM hit-testing,
//  window.$0 / $1 Console binding, DOM traversal, and mobile-friendly Live DOM Editing.
//

import Foundation
import WebKit

/// JavaScript bridge service for inspecting and live-editing DOM elements inside `WKWebView`.
public enum WebViewInspectorElementService {

    /// `WKScriptMessageHandler` name used by the interactive element picker.
    public static let jsHandlerName = "__wkWebViewInspectorElement"

    /// DOM element ID for the injected CSP-safe Box Model highlight overlay root.
    public static let overlayRootId = "__wk_inspector_element_overlay__"

    // MARK: - Weak Script Message Proxy

    private final class WeakElementMessageHandler: NSObject, WKScriptMessageHandler {
        let webViewId: String
        let onElementSelected: (WebViewInspectorElementInfo) -> Void

        init(webViewId: String, onElementSelected: @escaping (WebViewInspectorElementInfo) -> Void) {
            self.webViewId = webViewId
            self.onElementSelected = onElementSelected
            super.init()
        }

        func userContentController(
            _ userContentController: WKUserContentController,
            didReceive message: WKScriptMessage
        ) {
            guard let body = message.body as? [String: Any] else { return }
            let info = WebViewInspectorElementInfo.fromJsPayload(webViewId: webViewId, payload: body)
            onElementSelected(info)
        }
    }

    // MARK: - Picker Lifecycle

    /// Installs the message handler and activates interactive touch/drag DOM picking on `webView`.
    @MainActor
    @discardableResult
    public static func startPicker(
        webViewId: String,
        webView: WKWebView,
        onElementSelected: @escaping (WebViewInspectorElementInfo) -> Void
    ) async -> Bool {
        let controller = webView.configuration.userContentController
        controller.removeScriptMessageHandler(forName: jsHandlerName)
        controller.add(
            WeakElementMessageHandler(webViewId: webViewId, onElementSelected: onElementSelected),
            name: jsHandlerName
        )

        do {
            _ = try await webView.evaluateJavaScript(buildStartPickerScript())
            return true
        } catch {
            return false
        }
    }

    /// Stops picker event listeners and optionally removes the Box Model highlight overlay.
    @MainActor
    @discardableResult
    public static func stopPicker(webView: WKWebView, clearHighlight: Bool = false) async -> Bool {
        do {
            _ = try await webView.evaluateJavaScript(buildStopPickerScript(clearHighlight: clearHighlight))
            return true
        } catch {
            return false
        }
    }

    /// Removes the Box Model highlight overlay from `webView`.
    @MainActor
    @discardableResult
    public static func clearHighlight(webView: WKWebView) async -> Bool {
        do {
            _ = try await webView.evaluateJavaScript(buildClearHighlightScript())
            return true
        } catch {
            return false
        }
    }

    /// Stops picker, removes highlight, and detaches the message handler on WebView unregister/dispose.
    @MainActor
    public static func cleanup(webView: WKWebView) async {
        _ = await stopPicker(webView: webView, clearHighlight: true)
        webView.configuration.userContentController.removeScriptMessageHandler(forName: jsHandlerName)
    }

    // MARK: - Relative Traversal & Live DOM Mutations

    @MainActor
    public static func selectRelativeNode(
        webViewId: String,
        webView: WKWebView,
        direction: WebViewInspectorElementDirection,
        childIndex: Int? = nil
    ) async -> WebViewInspectorElementInfo? {
        return await evaluateAndParse(
            webViewId: webViewId,
            webView: webView,
            script: buildSelectRelativeScript(direction: direction, childIndex: childIndex)
        )
    }

    @MainActor
    public static func toggleVisibility(webViewId: String, webView: WKWebView) async -> WebViewInspectorElementInfo? {
        return await evaluateAndParse(
            webViewId: webViewId,
            webView: webView,
            script: buildToggleVisibilityScript()
        )
    }

    @MainActor
    public static func deleteElement(webViewId: String, webView: WKWebView) async -> WebViewInspectorElementInfo? {
        return await evaluateAndParse(
            webViewId: webViewId,
            webView: webView,
            script: buildDeleteElementScript()
        )
    }

    @MainActor
    public static func undoDelete(webViewId: String, webView: WKWebView) async -> WebViewInspectorElementInfo? {
        return await evaluateAndParse(
            webViewId: webViewId,
            webView: webView,
            script: buildUndoDeleteScript()
        )
    }

    @MainActor
    public static func duplicateElement(webViewId: String, webView: WKWebView) async -> WebViewInspectorElementInfo? {
        return await evaluateAndParse(
            webViewId: webViewId,
            webView: webView,
            script: buildDuplicateElementScript()
        )
    }

    @MainActor
    public static func setText(
        webViewId: String,
        webView: WKWebView,
        text: String
    ) async -> WebViewInspectorElementInfo? {
        return await evaluateAndParse(
            webViewId: webViewId,
            webView: webView,
            script: buildSetTextScript(text)
        )
    }

    @MainActor
    public static func setAttribute(
        webViewId: String,
        webView: WKWebView,
        name: String,
        value: String
    ) async -> WebViewInspectorElementInfo? {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { return nil }
        return await evaluateAndParse(
            webViewId: webViewId,
            webView: webView,
            script: buildSetAttributeScript(name: trimmedName, value: value)
        )
    }

    @MainActor
    public static func removeAttribute(
        webViewId: String,
        webView: WKWebView,
        name: String
    ) async -> WebViewInspectorElementInfo? {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { return nil }
        return await evaluateAndParse(
            webViewId: webViewId,
            webView: webView,
            script: buildRemoveAttributeScript(trimmedName)
        )
    }

    @MainActor
    public static func setInlineStyle(
        webViewId: String,
        webView: WKWebView,
        property: String,
        value: String
    ) async -> WebViewInspectorElementInfo? {
        let trimmedProp = property.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedProp.isEmpty else { return nil }
        return await evaluateAndParse(
            webViewId: webViewId,
            webView: webView,
            script: buildSetStyleScript(property: trimmedProp, value: value)
        )
    }

    @MainActor
    public static func insertChildHtml(
        webViewId: String,
        webView: WKWebView,
        html: String
    ) async -> WebViewInspectorElementInfo? {
        guard !html.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        return await evaluateAndParse(
            webViewId: webViewId,
            webView: webView,
            script: buildInsertChildHtmlScript(html)
        )
    }

    @MainActor
    private static func evaluateAndParse(
        webViewId: String,
        webView: WKWebView,
        script: String
    ) async -> WebViewInspectorElementInfo? {
        do {
            let raw = try await webView.evaluateJavaScript(script)
            guard let map = decodePayload(raw) else { return nil }
            return WebViewInspectorElementInfo.fromJsPayload(webViewId: webViewId, payload: map)
        } catch {
            return nil
        }
    }

    internal static func decodePayload(_ raw: Any?) -> [String: Any]? {
        guard let raw = raw else { return nil }
        if let dict = raw as? [String: Any] {
            return dict
        }
        if let str = raw as? String {
            let trimmed = str.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty, trimmed != "null", trimmed != "undefined",
                  let data = trimmed.data(using: .utf8),
                  let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                return nil
            }
            return obj
        }
        return nil
    }

    // MARK: - JSON String Escaping

    internal static func jsonStringLiteral(_ value: String) -> String {
        if let data = try? JSONSerialization.data(withJSONObject: [value], options: []),
           let arrayJson = String(data: data, encoding: .utf8),
           arrayJson.count >= 2 {
            // Strip surrounding '[' and ']' to obtain a valid JSON string literal.
            return String(arrayJson.dropFirst().dropLast())
        }
        let escaped = value
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
            .replacingOccurrences(of: "\n", with: "\\n")
            .replacingOccurrences(of: "\r", with: "\\r")
        return "\"\(escaped)\""
    }

    // MARK: - JavaScript Generators

    /// Builds the self-contained, CSP-safe Element Picker JavaScript engine.
    ///
    /// Improvements over standard web pickers:
    /// - Zero `<style>` tag injection (100% inline `element.style.*` for strict CSP compatibility)
    /// - Open Shadow DOM recursive hit-testing (`shadowRoot.elementFromPoint`)
    /// - Two-finger touch pass-through so users can scroll/zoom while Pick Mode is active
    /// - Shadow DOM-compatible 1-level undo using `Node.isConnected`
    public static func buildStartPickerScript() -> String {
        return """
        (function() {
          var OVERLAY_ID = '\(overlayRootId)';
          var HANDLER_NAME = '\(jsHandlerName)';

          if (window.__wkWebViewInspectorPicker && window.__wkWebViewInspectorPicker.stop) {
            window.__wkWebViewInspectorPicker.stop(false);
          }

          var state = window.__wkWebViewInspectorPicker || {};
          window.__wkWebViewInspectorPicker = state;

          function px(v) {
            var n = parseFloat(v);
            return isNaN(n) ? 0 : n;
          }

          function isOverlayNode(el) {
            var cur = el;
            while (cur) {
              if (cur.id === OVERLAY_ID) return true;
              cur = cur.parentNode || cur.host || null;
            }
            return false;
          }

          function ensureOverlay() {
            var root = document.getElementById(OVERLAY_ID);
            if (root) return root;

            root = document.createElement('div');
            root.id = OVERLAY_ID;
            root.style.position = 'fixed';
            root.style.top = '0';
            root.style.left = '0';
            root.style.width = '0';
            root.style.height = '0';
            root.style.pointerEvents = 'none';
            root.style.zIndex = '2147483647';

            function makeBox(bg, border) {
              var box = document.createElement('div');
              box.style.position = 'fixed';
              box.style.pointerEvents = 'none';
              box.style.boxSizing = 'border-box';
              box.style.background = bg;
              if (border) box.style.border = border;
              root.appendChild(box);
              return box;
            }

            root.__marginBox = makeBox('rgba(246, 178, 107, 0.34)', '');
            root.__paddingBox = makeBox('rgba(147, 196, 125, 0.34)', '');
            root.__contentBox = makeBox('rgba(59, 130, 246, 0.26)', '1.5px solid #3B82F6');

            var tip = document.createElement('div');
            tip.style.position = 'fixed';
            tip.style.pointerEvents = 'none';
            tip.style.background = 'rgba(15, 23, 42, 0.94)';
            tip.style.color = '#F8FAFC';
            tip.style.fontFamily = 'ui-monospace, SFMono-Regular, Menlo, Monaco, Consolas, monospace';
            tip.style.fontSize = '11px';
            tip.style.fontWeight = '600';
            tip.style.lineHeight = '1.3';
            tip.style.padding = '3px 7px';
            tip.style.borderRadius = '5px';
            tip.style.border = '1px solid rgba(59, 130, 246, 0.65)';
            tip.style.whiteSpace = 'nowrap';
            tip.style.maxWidth = '85vw';
            tip.style.overflow = 'hidden';
            tip.style.textOverflow = 'ellipsis';
            tip.style.boxShadow = '0 4px 12px rgba(0, 0, 0, 0.35)';
            root.appendChild(tip);
            root.__tooltip = tip;

            (document.documentElement || document.body).appendChild(root);
            return root;
          }

          function applyRect(box, left, top, width, height) {
            box.style.left = left + 'px';
            box.style.top = top + 'px';
            box.style.width = Math.max(0, width) + 'px';
            box.style.height = Math.max(0, height) + 'px';
          }

          function formatTagLabel(el) {
            var label = (el.tagName || 'element').toLowerCase();
            if (el.id) label += '#' + el.id;
            if (el.classList && el.classList.length > 0) {
              var max = Math.min(el.classList.length, 2);
              for (var i = 0; i < max; i++) {
                label += '.' + el.classList[i];
              }
              if (el.classList.length > 2) label += '.+' + (el.classList.length - 2);
            }
            return label;
          }

          function highlightElement(el) {
            if (!el || !el.getBoundingClientRect) return;
            state.highlightedElement = el;
            var root = ensureOverlay();
            var rect = el.getBoundingClientRect();
            var cs = window.getComputedStyle(el);

            var mt = px(cs.marginTop), mr = px(cs.marginRight), mb = px(cs.marginBottom), ml = px(cs.marginLeft);
            var bt = px(cs.borderTopWidth), br = px(cs.borderRightWidth), bb = px(cs.borderBottomWidth), bl = px(cs.borderLeftWidth);
            var pt = px(cs.paddingTop), pr = px(cs.paddingRight), pb = px(cs.paddingBottom), pl = px(cs.paddingLeft);

            applyRect(root.__marginBox, rect.left - ml, rect.top - mt, rect.width + ml + mr, rect.height + mt + mb);
            applyRect(root.__paddingBox, rect.left + bl, rect.top + bt, rect.width - bl - br, rect.height - bt - bb);
            applyRect(root.__contentBox, rect.left + bl + pl, rect.top + bt + pt, rect.width - bl - br - pl - pr, rect.height - bt - bb - pt - pb);

            var tip = root.__tooltip;
            tip.textContent = formatTagLabel(el) + '  ' + Math.round(rect.width) + ' × ' + Math.round(rect.height);
            var tipTop = rect.top - 26;
            if (tipTop < 6) {
              tipTop = Math.min(window.innerHeight - 28, rect.bottom + 6);
            }
            var tipLeft = Math.max(6, Math.min(rect.left, window.innerWidth - 220));
            tip.style.top = tipTop + 'px';
            tip.style.left = tipLeft + 'px';

            if (!state.repositionListener) {
              state.repositionListener = function() {
                if (state.highlightedElement && state.highlightedElement.isConnected) {
                  highlightElement(state.highlightedElement);
                }
              };
              window.addEventListener('scroll', state.repositionListener, true);
              window.addEventListener('resize', state.repositionListener, true);
            }
          }

          function clearHighlight() {
            state.highlightedElement = null;
            var root = document.getElementById(OVERLAY_ID);
            if (root && root.parentNode) {
              root.parentNode.removeChild(root);
            }
            if (state.repositionListener) {
              window.removeEventListener('scroll', state.repositionListener, true);
              window.removeEventListener('resize', state.repositionListener, true);
              state.repositionListener = null;
            }
          }

          function resolveDeepElement(x, y) {
            var list = document.elementsFromPoint ? document.elementsFromPoint(x, y) : [document.elementFromPoint(x, y)];
            var el = null;
            for (var i = 0; i < list.length; i++) {
              if (list[i] && !isOverlayNode(list[i])) {
                el = list[i];
                break;
              }
            }
            var depth = 0;
            while (el && el.shadowRoot && typeof el.shadowRoot.elementFromPoint === 'function' && depth < 10) {
              var inner = el.shadowRoot.elementFromPoint(x, y);
              if (!inner || inner === el || isOverlayNode(inner)) break;
              el = inner;
              depth++;
            }
            return el;
          }

          function cssEscapeIdent(str) {
            if (typeof CSS !== 'undefined' && typeof CSS.escape === 'function') {
              return CSS.escape(str);
            }
            return String(str).replace(/([^a-zA-Z0-9_-])/g, '\\\\$1');
          }

          function buildCssSelector(el) {
            if (!el || el.nodeType !== 1) return '';
            if (el.id) return '#' + cssEscapeIdent(el.id);
            var parts = [];
            var cur = el;
            var steps = 0;
            while (cur && cur.nodeType === 1 && steps < 6) {
              var tag = cur.tagName.toLowerCase();
              if (cur.id) {
                parts.unshift(tag + '#' + cssEscapeIdent(cur.id));
                break;
              }
              var cls = '';
              if (cur.classList && cur.classList.length > 0) {
                for (var i = 0; i < Math.min(cur.classList.length, 2); i++) {
                  cls += '.' + cssEscapeIdent(cur.classList[i]);
                }
              }
              var parent = cur.parentElement;
              var nth = '';
              if (parent && !cls) {
                var same = 0, idx = 0;
                for (var j = 0; j < parent.children.length; j++) {
                  if (parent.children[j].tagName === cur.tagName) {
                    same++;
                    if (parent.children[j] === cur) idx = same;
                  }
                }
                if (same > 1) nth = ':nth-of-type(' + idx + ')';
              }
              parts.unshift(tag + cls + nth);
              cur = parent;
              steps++;
            }
            return parts.join(' > ');
          }

          function buildXPath(el) {
            if (!el || el.nodeType !== 1) return '';
            if (el.id) return '//*[@id="' + el.id.replace(/"/g, '\\\\"') + '"]';
            var parts = [];
            var cur = el;
            while (cur && cur.nodeType === 1) {
              var tag = cur.tagName.toLowerCase();
              var idx = 1;
              var sib = cur.previousElementSibling;
              while (sib) {
                if (sib.tagName === cur.tagName) idx++;
                sib = sib.previousElementSibling;
              }
              parts.unshift(tag + '[' + idx + ']');
              cur = cur.parentElement;
            }
            return '/' + parts.join('/');
          }

          function summarizeNode(el, childIndex) {
            if (!el || el.nodeType !== 1) return null;
            var classes = [];
            if (el.classList) {
              for (var i = 0; i < el.classList.length; i++) classes.push(el.classList[i]);
            }
            var obj = {
              tagName: (el.tagName || 'element').toLowerCase(),
              id: el.id || '',
              classes: classes
            };
            if (typeof childIndex === 'number') obj.childIndex = childIndex;
            return obj;
          }

          function serializeElement(el) {
            if (!el || el.nodeType !== 1) return null;
            var rect = el.getBoundingClientRect();
            var cs = window.getComputedStyle(el);

            var classes = [];
            if (el.classList) {
              for (var i = 0; i < el.classList.length; i++) classes.push(el.classList[i]);
            }

            var attrs = {};
            if (el.attributes) {
              for (var a = 0; a < el.attributes.length; a++) {
                var attr = el.attributes[a];
                if (attr && attr.name) attrs[attr.name] = String(attr.value || '').slice(0, 300);
              }
            }

            var styleProps = [
              'display', 'position', 'box-sizing', 'width', 'height',
              'flex-direction', 'justify-content', 'align-items', 'gap',
              'color', 'background-color', 'font-family', 'font-size', 'font-weight', 'line-height', 'text-align',
              'margin', 'padding', 'border', 'border-radius',
              'overflow', 'opacity', 'z-index', 'visibility', 'pointer-events'
            ];
            var styles = {};
            for (var s = 0; s < styleProps.length; s++) {
              var prop = styleProps[s];
              var val = cs.getPropertyValue(prop);
              if (val && val.trim()) styles[prop] = val.trim();
            }

            var children = [];
            if (el.children) {
              var maxChildren = Math.min(el.children.length, 30);
              for (var c = 0; c < maxChildren; c++) {
                if (!isOverlayNode(el.children[c])) {
                  children.push(summarizeNode(el.children[c], c));
                }
              }
            }

            var textPreview = '';
            try {
              textPreview = String(el.innerText || el.textContent || '').replace(/\\s+/g, ' ').trim().slice(0, 200);
            } catch (_) {}

            var htmlPreview = '';
            try {
              htmlPreview = String(el.outerHTML || '').slice(0, 1000);
            } catch (_) {}

            var rootNode = el.getRootNode ? el.getRootNode() : document;
            var inShadow = typeof ShadowRoot !== 'undefined' && rootNode instanceof ShadowRoot;
            var lastRemoved = window.__wkWebViewInspectorLastRemoved;
            var canUndo = !!(lastRemoved && lastRemoved.parent && lastRemoved.parent.isConnected);

            return {
              tagName: (el.tagName || 'element').toLowerCase(),
              id: el.id || '',
              classes: classes,
              cssSelector: buildCssSelector(el),
              xpath: buildXPath(el),
              textPreview: textPreview,
              outerHtmlPreview: htmlPreview,
              attributes: attrs,
              boxModel: {
                width: rect.width,
                height: rect.height,
                top: rect.top,
                left: rect.left,
                marginTop: px(cs.marginTop),
                marginRight: px(cs.marginRight),
                marginBottom: px(cs.marginBottom),
                marginLeft: px(cs.marginLeft),
                borderTop: px(cs.borderTopWidth),
                borderRight: px(cs.borderRightWidth),
                borderBottom: px(cs.borderBottomWidth),
                borderLeft: px(cs.borderLeftWidth),
                paddingTop: px(cs.paddingTop),
                paddingRight: px(cs.paddingRight),
                paddingBottom: px(cs.paddingBottom),
                paddingLeft: px(cs.paddingLeft)
              },
              computedStyles: styles,
              parent: summarizeNode(el.parentElement),
              children: children,
              hasPrevSibling: !!el.previousElementSibling,
              hasNextSibling: !!el.nextElementSibling,
              isInsideShadowDom: inShadow,
              isHidden: cs.display === 'none' || el.style.display === 'none',
              canUndoDelete: canUndo
            };
          }

          function bindAndConfirm(el) {
            if (!el || isOverlayNode(el)) return;
            if (window.$0 && window.$0 !== el) {
              window.$1 = window.$0;
            }
            window.$0 = el;
            highlightElement(el);
            var snapshot = serializeElement(el);
            stopPicker(false);

            var swallowClick = function(ev) {
              ev.preventDefault();
              ev.stopImmediatePropagation();
              ev.stopPropagation();
            };
            document.addEventListener('click', swallowClick, true);
            setTimeout(function() {
              document.removeEventListener('click', swallowClick, true);
            }, 400);

            try {
              if (window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers[HANDLER_NAME]) {
                window.webkit.messageHandlers[HANDLER_NAME].postMessage(snapshot);
              }
            } catch (_) {}
          }

          var lastTouchTarget = null;
          var activeTouch = false;
          var multiTouchScrolling = false;

          function onTouchStart(e) {
            if (!state.active) return;
            if (e.touches && e.touches.length > 1) {
              multiTouchScrolling = true;
              lastTouchTarget = null;
              return;
            }
            multiTouchScrolling = false;
            e.preventDefault();
            e.stopImmediatePropagation();
            e.stopPropagation();
            activeTouch = true;
            var t = e.touches && e.touches[0];
            if (!t) return;
            var el = resolveDeepElement(t.clientX, t.clientY);
            if (el) {
              lastTouchTarget = el;
              highlightElement(el);
            }
          }

          function onTouchMove(e) {
            if (!state.active) return;
            if (multiTouchScrolling || (e.touches && e.touches.length > 1)) {
              multiTouchScrolling = true;
              lastTouchTarget = null;
              return;
            }
            e.preventDefault();
            e.stopImmediatePropagation();
            e.stopPropagation();
            var t = e.touches && e.touches[0];
            if (!t) return;
            var el = resolveDeepElement(t.clientX, t.clientY);
            if (el) {
              lastTouchTarget = el;
              highlightElement(el);
            }
          }

          function onTouchEnd(e) {
            if (!state.active) return;
            if (multiTouchScrolling) {
              if (!e.touches || e.touches.length === 0) {
                multiTouchScrolling = false;
                activeTouch = false;
                lastTouchTarget = null;
              }
              return;
            }
            e.preventDefault();
            e.stopImmediatePropagation();
            e.stopPropagation();
            var target = lastTouchTarget;
            if (!target && e.changedTouches && e.changedTouches[0]) {
              var t = e.changedTouches[0];
              target = resolveDeepElement(t.clientX, t.clientY);
            }
            activeTouch = false;
            lastTouchTarget = null;
            if (target) {
              bindAndConfirm(target);
            }
          }

          function onMouseMove(e) {
            if (!state.active || activeTouch) return;
            var el = resolveDeepElement(e.clientX, e.clientY);
            if (el) highlightElement(el);
          }

          function onMouseDown(e) {
            if (!state.active || activeTouch) return;
            e.preventDefault();
            e.stopImmediatePropagation();
            e.stopPropagation();
          }

          function onClick(e) {
            if (!state.active || activeTouch) return;
            e.preventDefault();
            e.stopImmediatePropagation();
            e.stopPropagation();
            var el = resolveDeepElement(e.clientX, e.clientY);
            if (el) {
              bindAndConfirm(el);
            }
          }

          function stopPicker(shouldClear) {
            state.active = false;
            document.removeEventListener('touchstart', onTouchStart, true);
            document.removeEventListener('touchmove', onTouchMove, true);
            document.removeEventListener('touchend', onTouchEnd, true);
            document.removeEventListener('touchcancel', onTouchEnd, true);
            document.removeEventListener('mousemove', onMouseMove, true);
            document.removeEventListener('mousedown', onMouseDown, true);
            document.removeEventListener('click', onClick, true);
            if (shouldClear) {
              clearHighlight();
            }
          }

          state.active = true;
          state.stop = stopPicker;
          state.clearHighlight = clearHighlight;
          state.highlightElement = highlightElement;
          state.serializeElement = serializeElement;

          document.addEventListener('touchstart', onTouchStart, { capture: true, passive: false });
          document.addEventListener('touchmove', onTouchMove, { capture: true, passive: false });
          document.addEventListener('touchend', onTouchEnd, { capture: true, passive: false });
          document.addEventListener('touchcancel', onTouchEnd, { capture: true, passive: false });
          document.addEventListener('mousemove', onMouseMove, true);
          document.addEventListener('mousedown', onMouseDown, true);
          document.addEventListener('click', onClick, true);
          return 'picker_started';
        })();
        """
    }

    /// Generates JS to stop picker listeners and optionally clear the Box Model highlight.
    public static func buildStopPickerScript(clearHighlight: Bool = false) -> String {
        let clearFlag = clearHighlight ? "true" : "false"
        return """
        (function() {
          var p = window.__wkWebViewInspectorPicker;
          if (p && typeof p.stop === 'function') {
            p.stop(\(clearFlag));
          } else if (\(clearFlag)) {
            var root = document.getElementById('\(overlayRootId)');
            if (root && root.parentNode) root.parentNode.removeChild(root);
          }
          return 'picker_stopped';
        })();
        """
    }

    /// Generates JS to remove the Box Model highlight overlay from the DOM.
    public static func buildClearHighlightScript() -> String {
        return """
        (function() {
          var p = window.__wkWebViewInspectorPicker;
          if (p && typeof p.clearHighlight === 'function') {
            p.clearHighlight();
          } else {
            var root = document.getElementById('\(overlayRootId)');
            if (root && root.parentNode) root.parentNode.removeChild(root);
          }
          return 'highlight_cleared';
        })();
        """
    }

    /// Generates JS to move `window.$0` to a relative DOM node, scroll into view, update highlight,
    /// and return the serialized element snapshot.
    public static func buildSelectRelativeScript(
        direction: WebViewInspectorElementDirection,
        childIndex: Int? = nil
    ) -> String {
        let resolverExpr: String
        switch direction {
        case .parent:
            resolverExpr = "cur.parentElement"
        case .prevSibling:
            resolverExpr = "cur.previousElementSibling"
        case .nextSibling:
            resolverExpr = "cur.nextElementSibling"
        case .child:
            let idx = max(0, childIndex ?? 0)
            resolverExpr = "(cur.children && cur.children[\(idx)]) || null"
        }

        return """
        (function() {
          var p = window.__wkWebViewInspectorPicker;
          var cur = window.$0;
          if (!p || !cur) return null;
          var next = \(resolverExpr);
          if (!next || next.nodeType !== 1 || next.id === '\(overlayRootId)') return null;
          window.$1 = cur;
          window.$0 = next;
          try {
            next.scrollIntoView({ behavior: 'smooth', block: 'nearest', inline: 'nearest' });
          } catch (_) {}
          if (typeof p.highlightElement === 'function') {
            p.highlightElement(next);
          }
          if (typeof p.serializeElement === 'function') {
            return JSON.stringify(p.serializeElement(next));
          }
          return null;
        })();
        """
    }

    private static func wrapElementMutation(_ body: String) -> String {
        return """
        (function() {
          var p = window.__wkWebViewInspectorPicker;
          var el = window.$0;
          if (!p || !el || el.nodeType !== 1) return null;
          try {
            \(body)
          } catch (_) {
            return null;
          }
          if (!window.$0 || window.$0.nodeType !== 1) return null;
          if (typeof p.highlightElement === 'function') {
            p.highlightElement(window.$0);
          }
          if (typeof p.serializeElement === 'function') {
            return JSON.stringify(p.serializeElement(window.$0));
          }
          return null;
        })();
        """
    }

    /// Generates JS to toggle `display: none !important` on `window.$0` preserving original inline `display`.
    public static func buildToggleVisibilityScript() -> String {
        return wrapElementMutation("""
            var cs = window.getComputedStyle(el);
            if (cs.display === 'none' || el.style.display === 'none') {
              var prev = el.__inspectorPrevDisplay;
              if (prev && prev !== 'none') {
                el.style.display = prev;
              } else {
                el.style.removeProperty('display');
              }
              delete el.__inspectorPrevDisplay;
            } else {
              el.__inspectorPrevDisplay = el.style.display || '';
              el.style.setProperty('display', 'none', 'important');
            }
        """)
    }

    /// Generates JS to delete `window.$0`, store 1-level undo info (Shadow DOM safe via `isConnected`),
    /// and select its parent element.
    public static func buildDeleteElementScript() -> String {
        return """
        (function() {
          var p = window.__wkWebViewInspectorPicker;
          var el = window.$0;
          if (!p || !el || el.nodeType !== 1 || el === document.documentElement || el === document.body) {
            return null;
          }
          var parent = el.parentNode;
          var parentEl = el.parentElement;
          if (!parent) return null;
          window.__wkWebViewInspectorLastRemoved = {
            node: el,
            parent: parent,
            nextSibling: el.nextSibling
          };
          parent.removeChild(el);
          if (parentEl && parentEl.nodeType === 1) {
            window.$0 = parentEl;
            if (typeof p.highlightElement === 'function') {
              p.highlightElement(parentEl);
            }
            if (typeof p.serializeElement === 'function') {
              return JSON.stringify(p.serializeElement(parentEl));
            }
          } else if (typeof p.clearHighlight === 'function') {
            p.clearHighlight();
          }
          return null;
        })();
        """
    }

    /// Generates JS to undo the most recent element deletion using `parent.isConnected`.
    public static func buildUndoDeleteScript() -> String {
        return """
        (function() {
          var p = window.__wkWebViewInspectorPicker;
          var saved = window.__wkWebViewInspectorLastRemoved;
          if (!p || !saved || !saved.node || !saved.parent || !saved.parent.isConnected) {
            return null;
          }
          var ref = (saved.nextSibling && saved.nextSibling.parentNode === saved.parent)
              ? saved.nextSibling
              : null;
          saved.parent.insertBefore(saved.node, ref);
          window.__wkWebViewInspectorLastRemoved = null;
          window.$0 = saved.node;
          if (typeof p.highlightElement === 'function') {
            p.highlightElement(saved.node);
          }
          if (typeof p.serializeElement === 'function') {
            return JSON.stringify(p.serializeElement(saved.node));
          }
          return null;
        })();
        """
    }

    /// Generates JS to clone `window.$0` (stripping duplicate `id`) and select the newly inserted clone.
    public static func buildDuplicateElementScript() -> String {
        return wrapElementMutation("""
            if (!el.parentNode || el === document.documentElement || el === document.body) {
              return null;
            }
            var clone = el.cloneNode(true);
            if (clone.id) clone.removeAttribute('id');
            el.parentNode.insertBefore(clone, el.nextSibling);
            window.$1 = el;
            window.$0 = clone;
        """)
    }

    /// Generates JS to update `textContent` on `window.$0`.
    public static func buildSetTextScript(_ text: String) -> String {
        let encoded = jsonStringLiteral(text)
        return wrapElementMutation("el.textContent = \(encoded);")
    }

    /// Generates JS to set an attribute on `window.$0`.
    public static func buildSetAttributeScript(name: String, value: String) -> String {
        let encodedName = jsonStringLiteral(name)
        let encodedValue = jsonStringLiteral(value)
        return wrapElementMutation("el.setAttribute(\(encodedName), \(encodedValue));")
    }

    /// Generates JS to remove an attribute from `window.$0`.
    public static func buildRemoveAttributeScript(_ name: String) -> String {
        let encodedName = jsonStringLiteral(name)
        return wrapElementMutation("el.removeAttribute(\(encodedName));")
    }

    /// Generates JS to set or remove an inline CSS style property on `window.$0`.
    public static func buildSetStyleScript(property: String, value: String) -> String {
        let encodedProp = jsonStringLiteral(property)
        let encodedVal = jsonStringLiteral(value.trimmingCharacters(in: .whitespacesAndNewlines))
        return wrapElementMutation("""
            if (\(encodedVal) === '') {
              el.style.removeProperty(\(encodedProp));
            } else {
              el.style.setProperty(\(encodedProp), \(encodedVal));
            }
        """)
    }

    /// Generates JS to append child HTML inside `window.$0`.
    public static func buildInsertChildHtmlScript(_ html: String) -> String {
        let encodedHtml = jsonStringLiteral(html)
        return wrapElementMutation("el.insertAdjacentHTML('beforeend', \(encodedHtml));")
    }
}
