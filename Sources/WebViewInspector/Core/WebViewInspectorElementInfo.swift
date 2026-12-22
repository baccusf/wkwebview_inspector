//
//  WebViewInspectorElementInfo.swift
//  WebViewInspector
//
//  Sendable data models for interactive HTML element inspection, Box Model
//  measurements, DOM traversal summaries, and live DOM editing state.
//

import Foundation

// MARK: - Traversal Direction

/// Relative DOM traversal directions from the currently selected element (`window.$0`).
public enum WebViewInspectorElementDirection: String, CaseIterable, Sendable {
    case parent
    case prevSibling
    case nextSibling
    case child
}

// MARK: - Box Model

/// Chrome DevTools-style Box Model measurements for an inspected DOM element.
public struct WebViewInspectorBoxModel: Equatable, Sendable {
    public let width: Double
    public let height: Double
    public let top: Double
    public let left: Double
    public let marginTop: Double
    public let marginRight: Double
    public let marginBottom: Double
    public let marginLeft: Double
    public let borderTop: Double
    public let borderRight: Double
    public let borderBottom: Double
    public let borderLeft: Double
    public let paddingTop: Double
    public let paddingRight: Double
    public let paddingBottom: Double
    public let paddingLeft: Double

    public static let zero = WebViewInspectorBoxModel()

    public init(
        width: Double = 0,
        height: Double = 0,
        top: Double = 0,
        left: Double = 0,
        marginTop: Double = 0,
        marginRight: Double = 0,
        marginBottom: Double = 0,
        marginLeft: Double = 0,
        borderTop: Double = 0,
        borderRight: Double = 0,
        borderBottom: Double = 0,
        borderLeft: Double = 0,
        paddingTop: Double = 0,
        paddingRight: Double = 0,
        paddingBottom: Double = 0,
        paddingLeft: Double = 0
    ) {
        self.width = width
        self.height = height
        self.top = top
        self.left = left
        self.marginTop = marginTop
        self.marginRight = marginRight
        self.marginBottom = marginBottom
        self.marginLeft = marginLeft
        self.borderTop = borderTop
        self.borderRight = borderRight
        self.borderBottom = borderBottom
        self.borderLeft = borderLeft
        self.paddingTop = paddingTop
        self.paddingRight = paddingRight
        self.paddingBottom = paddingBottom
        self.paddingLeft = paddingLeft
    }

    /// Rounded `W × H` label (e.g. `138 × 42`).
    public var dimensionsLabel: String {
        return "\(Int(width.rounded())) × \(Int(height.rounded()))"
    }

    /// Parses a JS dictionary into a Box Model snapshot.
    public static func fromJsMap(_ map: [String: Any]?) -> WebViewInspectorBoxModel {
        guard let map = map else { return .zero }

        func parseDouble(_ key: String) -> Double {
            if let num = map[key] as? NSNumber {
                return num.doubleValue
            }
            if let str = map[key] as? String, let val = Double(str) {
                return val
            }
            return 0
        }

        return WebViewInspectorBoxModel(
            width: parseDouble("width"),
            height: parseDouble("height"),
            top: parseDouble("top"),
            left: parseDouble("left"),
            marginTop: parseDouble("marginTop"),
            marginRight: parseDouble("marginRight"),
            marginBottom: parseDouble("marginBottom"),
            marginLeft: parseDouble("marginLeft"),
            borderTop: parseDouble("borderTop"),
            borderRight: parseDouble("borderRight"),
            borderBottom: parseDouble("borderBottom"),
            borderLeft: parseDouble("borderLeft"),
            paddingTop: parseDouble("paddingTop"),
            paddingRight: parseDouble("paddingRight"),
            paddingBottom: parseDouble("paddingBottom"),
            paddingLeft: parseDouble("paddingLeft")
        )
    }
}

// MARK: - Node Summary

/// Compact descriptor for a parent or child DOM node used in relative navigation chips.
public struct WebViewInspectorNodeSummary: Equatable, Sendable {
    public let tagName: String
    public let id: String
    public let classes: [String]
    public let childIndex: Int?

    public init(
        tagName: String,
        id: String = "",
        classes: [String] = [],
        childIndex: Int? = nil
    ) {
        self.tagName = tagName
        self.id = id
        self.classes = classes
        self.childIndex = childIndex
    }

    /// Short selector label such as `div#hero.card`.
    public var displayLabel: String {
        var label = tagName.lowercased()
        if !id.isEmpty {
            label += "#\(id)"
        }
        if let firstClass = classes.first, !firstClass.isEmpty {
            label += ".\(firstClass)"
        }
        return label
    }

    /// Parses a JS node summary dictionary.
    public static func fromJsMap(_ map: [String: Any]?) -> WebViewInspectorNodeSummary? {
        guard let map = map else { return nil }
        let tag = (map["tagName"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !tag.isEmpty else { return nil }
        let id = map["id"] as? String ?? ""
        let classes = (map["classes"] as? [Any])?.compactMap { item -> String? in
            let str = String(describing: item).trimmingCharacters(in: .whitespacesAndNewlines)
            return str.isEmpty ? nil : str
        } ?? []
        let childIndex: Int?
        if let idx = map["childIndex"] as? NSNumber {
            childIndex = idx.intValue
        } else {
            childIndex = nil
        }
        return WebViewInspectorNodeSummary(
            tagName: tag.lowercased(),
            id: id,
            classes: classes,
            childIndex: childIndex
        )
    }
}

// MARK: - Element Info

/// Full immutable snapshot of an inspected DOM element in a `WKWebView`.
public struct WebViewInspectorElementInfo: Equatable, Sendable {
    public let webViewId: String
    public let tagName: String
    public let id: String
    public let classes: [String]
    public let cssSelector: String
    public let xpath: String
    public let textPreview: String?
    public let outerHtmlPreview: String?
    public let attributes: [String: String]
    public let boxModel: WebViewInspectorBoxModel
    public let computedStyles: [String: String]
    public let parent: WebViewInspectorNodeSummary?
    public let children: [WebViewInspectorNodeSummary]
    public let hasPrevSibling: Bool
    public let hasNextSibling: Bool
    public let isInsideShadowDom: Bool
    public let isHidden: Bool
    public let canUndoDelete: Bool
    public let capturedAt: Date

    public init(
        webViewId: String,
        tagName: String,
        id: String = "",
        classes: [String] = [],
        cssSelector: String = "",
        xpath: String = "",
        textPreview: String? = nil,
        outerHtmlPreview: String? = nil,
        attributes: [String: String] = [:],
        boxModel: WebViewInspectorBoxModel = .zero,
        computedStyles: [String: String] = [:],
        parent: WebViewInspectorNodeSummary? = nil,
        children: [WebViewInspectorNodeSummary] = [],
        hasPrevSibling: Bool = false,
        hasNextSibling: Bool = false,
        isInsideShadowDom: Bool = false,
        isHidden: Bool = false,
        canUndoDelete: Bool = false,
        capturedAt: Date = Date()
    ) {
        self.webViewId = webViewId
        self.tagName = tagName
        self.id = id
        self.classes = classes
        self.cssSelector = cssSelector
        self.xpath = xpath
        self.textPreview = textPreview
        self.outerHtmlPreview = outerHtmlPreview
        self.attributes = attributes
        self.boxModel = boxModel
        self.computedStyles = computedStyles
        self.parent = parent
        self.children = children
        self.hasPrevSibling = hasPrevSibling
        self.hasNextSibling = hasNextSibling
        self.isInsideShadowDom = isInsideShadowDom
        self.isHidden = isHidden
        self.canUndoDelete = canUndoDelete
        self.capturedAt = capturedAt
    }

    /// Compact selector heading such as `button#buy-btn.btn.btn-primary`.
    public var displayTag: String {
        var label = tagName.lowercased()
        if !id.isEmpty {
            label += "#\(id)"
        }
        if !classes.isEmpty {
            let visibleClasses = classes.prefix(2).joined(separator: ".")
            label += ".\(visibleClasses)"
            if classes.count > 2 {
                label += ".+\(classes.count - 2)"
            }
        }
        return label
    }

    /// Parses a serialized JS element snapshot payload into a typed `WebViewInspectorElementInfo`.
    public static func fromJsPayload(
        webViewId: String,
        payload: [String: Any],
        capturedAt: Date = Date()
    ) -> WebViewInspectorElementInfo {
        let rawTag = (payload["tagName"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "element"
        let tagName = rawTag.isEmpty ? "element" : rawTag.lowercased()
        let id = payload["id"] as? String ?? ""

        let classes = (payload["classes"] as? [Any])?.compactMap { item -> String? in
            let str = String(describing: item).trimmingCharacters(in: .whitespacesAndNewlines)
            return str.isEmpty ? nil : str
        } ?? []

        var attributes: [String: String] = [:]
        if let rawAttrs = payload["attributes"] as? [String: Any] {
            for (k, v) in rawAttrs {
                attributes[k] = String(describing: v)
            }
        }

        var computedStyles: [String: String] = [:]
        if let rawStyles = payload["computedStyles"] as? [String: Any] {
            for (k, v) in rawStyles {
                let val = String(describing: v).trimmingCharacters(in: .whitespacesAndNewlines)
                if !val.isEmpty {
                    computedStyles[k] = val
                }
            }
        }

        let children: [WebViewInspectorNodeSummary] = (payload["children"] as? [Any])?.compactMap { item in
            WebViewInspectorNodeSummary.fromJsMap(item as? [String: Any])
        } ?? []

        let rawText = (payload["textPreview"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
        let textPreview = (rawText?.isEmpty == false) ? rawText : nil

        let rawHtml = (payload["outerHtmlPreview"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
        let outerHtmlPreview = (rawHtml?.isEmpty == false) ? rawHtml : nil

        let cssSelector = payload["cssSelector"] as? String ?? tagName
        let xpath = payload["xpath"] as? String ?? ""

        return WebViewInspectorElementInfo(
            webViewId: webViewId,
            tagName: tagName,
            id: id,
            classes: classes,
            cssSelector: cssSelector,
            xpath: xpath,
            textPreview: textPreview,
            outerHtmlPreview: outerHtmlPreview,
            attributes: attributes,
            boxModel: WebViewInspectorBoxModel.fromJsMap(payload["boxModel"] as? [String: Any]),
            computedStyles: computedStyles,
            parent: WebViewInspectorNodeSummary.fromJsMap(payload["parent"] as? [String: Any]),
            children: children,
            hasPrevSibling: (payload["hasPrevSibling"] as? Bool) ?? false,
            hasNextSibling: (payload["hasNextSibling"] as? Bool) ?? false,
            isInsideShadowDom: (payload["isInsideShadowDom"] as? Bool) ?? false,
            isHidden: (payload["isHidden"] as? Bool) ?? false,
            canUndoDelete: (payload["canUndoDelete"] as? Bool) ?? false,
            capturedAt: capturedAt
        )
    }
}
