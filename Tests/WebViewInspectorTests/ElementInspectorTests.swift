//
//  ElementInspectorTests.swift
//  WebViewInspectorTests
//
//  Unit tests for v2.0.0 Element Inspector models, CSP-safe JS engine,
//  Live DOM editing scripts, 8-language localizations, and 5-tab enum.
//

import XCTest
@testable import WebViewInspector

final class ElementInspectorTests: XCTestCase {

    // MARK: - Model Parsing Tests

    func test_elementInfo_fromJsPayloadParsesAllFields() {
        let payload: [String: Any] = [
            "tagName": "BUTTON",
            "id": "buy-btn",
            "classes": ["btn", "btn-primary", "shadow-lg", "rounded"],
            "cssSelector": "#buy-btn",
            "xpath": "//*[@id=\"buy-btn\"]",
            "textPreview": "  Primary Button  ",
            "outerHtmlPreview": "<button id=\"buy-btn\">Primary Button</button>",
            "attributes": [
                "id": "buy-btn",
                "data-action": "purchase"
            ],
            "boxModel": [
                "width": 138.4,
                "height": 41.6,
                "top": 120.0,
                "left": 24.0,
                "marginTop": 8,
                "marginRight": 4,
                "marginBottom": 8,
                "marginLeft": 4,
                "borderTop": 1,
                "borderRight": 1,
                "borderBottom": 1,
                "borderLeft": 1,
                "paddingTop": 10,
                "paddingRight": 16,
                "paddingBottom": 10,
                "paddingLeft": 16
            ],
            "computedStyles": [
                "display": "inline-flex",
                "color": "rgb(255, 255, 255)",
                "empty-prop": "   "
            ],
            "parent": [
                "tagName": "DIV",
                "id": "",
                "classes": ["action-row"]
            ],
            "children": [
                [
                    "tagName": "SPAN",
                    "id": "icon",
                    "classes": ["ic"],
                    "childIndex": 0
                ]
            ],
            "hasPrevSibling": false,
            "hasNextSibling": true,
            "isInsideShadowDom": true,
            "isHidden": false,
            "canUndoDelete": true
        ]

        let info = WebViewInspectorElementInfo.fromJsPayload(webViewId: "lab", payload: payload)

        XCTAssertEqual(info.webViewId, "lab")
        XCTAssertEqual(info.tagName, "button")
        XCTAssertEqual(info.displayTag, "button#buy-btn.btn.btn-primary.+2")
        XCTAssertEqual(info.cssSelector, "#buy-btn")
        XCTAssertEqual(info.xpath, "//*[@id=\"buy-btn\"]")
        XCTAssertEqual(info.textPreview, "Primary Button")
        XCTAssertEqual(info.boxModel.dimensionsLabel, "138 × 42")
        XCTAssertEqual(info.boxModel.paddingLeft, 16)
        XCTAssertEqual(info.attributes["data-action"], "purchase")
        XCTAssertEqual(info.computedStyles["display"], "inline-flex")
        XCTAssertNil(info.computedStyles["empty-prop"])
        XCTAssertEqual(info.parent?.displayLabel, "div.action-row")
        XCTAssertEqual(info.children.count, 1)
        XCTAssertEqual(info.children.first?.displayLabel, "span#icon.ic")
        XCTAssertEqual(info.children.first?.childIndex, 0)
        XCTAssertFalse(info.hasPrevSibling)
        XCTAssertTrue(info.hasNextSibling)
        XCTAssertTrue(info.isInsideShadowDom)
        XCTAssertFalse(info.isHidden)
        XCTAssertTrue(info.canUndoDelete)
    }

    func test_elementInfo_handlesMinimalOrEmptyPayloadGracefully() {
        let info = WebViewInspectorElementInfo.fromJsPayload(webViewId: "main", payload: [:])
        XCTAssertEqual(info.tagName, "element")
        XCTAssertEqual(info.displayTag, "element")
        XCTAssertEqual(info.boxModel, .zero)
        XCTAssertNil(info.textPreview)
        XCTAssertNil(info.outerHtmlPreview)
        XCTAssertNil(info.parent)
        XCTAssertTrue(info.children.isEmpty)
    }

    // MARK: - Element Service JS Generator Tests

    func test_startPickerScript_isCspSafeAndSupportsShadowDomAndTwoFingerScroll() {
        let js = WebViewInspectorElementService.buildStartPickerScript()
        XCTAssertTrue(js.contains(WebViewInspectorElementService.overlayRootId))
        XCTAssertTrue(js.contains(WebViewInspectorElementService.jsHandlerName))
        XCTAssertTrue(js.contains("shadowRoot.elementFromPoint"))
        XCTAssertTrue(js.contains("e.touches.length > 1"))
        XCTAssertTrue(js.contains("lastRemoved.parent.isConnected"))
        XCTAssertTrue(js.contains("window.webkit.messageHandlers"))
        // Must never inject <style> tags (CSP style-src safety)
        XCTAssertFalse(js.contains("createElement('style')"))
        XCTAssertFalse(js.contains("createElement(\"style\")"))
    }

    func test_stopAndClearScripts_embedExpectedFlags() {
        XCTAssertTrue(WebViewInspectorElementService.buildStopPickerScript(clearHighlight: true).contains("p.stop(true)"))
        XCTAssertTrue(WebViewInspectorElementService.buildStopPickerScript(clearHighlight: false).contains("p.stop(false)"))
        XCTAssertTrue(WebViewInspectorElementService.buildClearHighlightScript().contains("p.clearHighlight()"))
    }

    func test_selectRelativeScripts_coverAllDirections() {
        XCTAssertTrue(WebViewInspectorElementService.buildSelectRelativeScript(direction: .parent).contains("cur.parentElement"))
        XCTAssertTrue(WebViewInspectorElementService.buildSelectRelativeScript(direction: .prevSibling).contains("cur.previousElementSibling"))
        XCTAssertTrue(WebViewInspectorElementService.buildSelectRelativeScript(direction: .nextSibling).contains("cur.nextElementSibling"))
        XCTAssertTrue(WebViewInspectorElementService.buildSelectRelativeScript(direction: .child, childIndex: 3).contains("cur.children[3]"))
        XCTAssertTrue(WebViewInspectorElementService.buildSelectRelativeScript(direction: .child, childIndex: -5).contains("cur.children[0]"))
    }

    func test_mutationScripts_escapeStringsSafelyAndUseIsConnectedForUndo() {
        let textJs = WebViewInspectorElementService.buildSetTextScript("Hello \"World\"\nLine 2")
        XCTAssertTrue(textJs.contains("el.textContent = \"Hello \\\"World\\\"\\nLine 2\";"))

        let attrJs = WebViewInspectorElementService.buildSetAttributeScript(name: "data-id", value: "a'b\"c")
        XCTAssertTrue(attrJs.contains("el.setAttribute(\"data-id\""))

        let removeAttrJs = WebViewInspectorElementService.buildRemoveAttributeScript("disabled")
        XCTAssertTrue(removeAttrJs.contains("el.removeAttribute(\"disabled\")"))

        let styleJs = WebViewInspectorElementService.buildSetStyleScript(property: "color", value: " red ")
        XCTAssertTrue(styleJs.contains("el.style.setProperty(\"color\", \"red\")"))

        let clearStyleJs = WebViewInspectorElementService.buildSetStyleScript(property: "color", value: "   ")
        XCTAssertTrue(clearStyleJs.contains("el.style.removeProperty(\"color\")"))

        let insertJs = WebViewInspectorElementService.buildInsertChildHtmlScript("<div>Hi</div>")
        XCTAssertTrue(insertJs.contains("insertAdjacentHTML('beforeend'"))

        let undoJs = WebViewInspectorElementService.buildUndoDeleteScript()
        XCTAssertTrue(undoJs.contains("saved.parent.isConnected"))
        XCTAssertFalse(undoJs.contains("document.contains(saved.parent)"))
    }

    func test_decodePayload_handlesDictJsonStringAndInvalidValues() {
        XCTAssertNotNil(WebViewInspectorElementService.decodePayload(["tagName": "div"]))
        XCTAssertNotNil(WebViewInspectorElementService.decodePayload("{\"tagName\":\"span\"}"))
        XCTAssertNil(WebViewInspectorElementService.decodePayload(nil))
        XCTAssertNil(WebViewInspectorElementService.decodePayload("null"))
        XCTAssertNil(WebViewInspectorElementService.decodePayload("undefined"))
        XCTAssertNil(WebViewInspectorElementService.decodePayload("{broken"))
    }

    // MARK: - Tabs & Localizations Tests

    func test_tabsIncludeElementsInSecondPosition() {
        XCTAssertEqual(WebViewInspectorTab.allCases, [.console, .elements, .network, .storage, .info])
    }

    func test_allEightLanguagePresetsHaveElementInspectorStrings() {
        let presets: [WebViewInspectorLocalizations] = [
            .english, .korean, .japanese, .spanish,
            .french, .german, .chineseSimplified, .portuguese
        ]
        for loc in presets {
            XCTAssertFalse(loc.tabElements.isEmpty)
            XCTAssertFalse(loc.pickElement.isEmpty)
            XCTAssertFalse(loc.pickElementBannerText.isEmpty)
            XCTAssertFalse(loc.boxModelTitle.isEmpty)
            XCTAssertFalse(loc.computedStylesTitle.isEmpty)
            XCTAssertFalse(loc.hideElement.isEmpty)
            XCTAssertFalse(loc.showElement.isEmpty)
            XCTAssertFalse(loc.duplicateElement.isEmpty)
            XCTAssertFalse(loc.deleteElement.isEmpty)
            XCTAssertFalse(loc.undoDelete.isEmpty)
            XCTAssertFalse(loc.editText.isEmpty)
            XCTAssertFalse(loc.addChildHtml.isEmpty)
        }
    }

    func test_startPickerWithoutActiveWebViewReturnsFalse() async {
        let impl = WebViewInspectorImpl()
        impl.initialize(config: .development)
        let started = await impl.startElementPicker(webViewId: nil)
        XCTAssertFalse(started)
        XCTAssertFalse(impl.isElementPickerActive)
        XCTAssertNil(impl.selectedElement)
        impl.dispose()
    }
}
