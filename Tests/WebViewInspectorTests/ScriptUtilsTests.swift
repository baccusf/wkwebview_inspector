//
//  ScriptUtilsTests.swift
//  WebViewInspectorTests
//

import XCTest
@testable import WebViewInspector

final class ScriptUtilsTests: XCTestCase {

    func test_normalizeUnicodeQuotes() {
        let input = "console.log(\u{201C}Hello\u{201D}, \u{2018}World\u{2019});"
        let normalized = WebViewInspectorScriptUtils.normalizeUnicodeQuotes(input)
        XCTAssertEqual(normalized, "console.log(\"Hello\", 'World');")
    }

    func test_encodeScriptAsBase64Wrapper_preservesUTF8() {
        let script = "console.log('안녕하세요 こんにちは 🚀');"
        let wrapped = WebViewInspectorScriptUtils.encodeScriptAsBase64Wrapper(script)

        XCTAssertTrue(wrapped.contains("TextDecoder('utf-8')"))
        XCTAssertTrue(wrapped.contains("Uint8Array"))

        // Verify the embedded base64 decodes back to the exact original UTF-8 string
        let expectedBase64 = Data(script.utf8).base64EncodedString()
        XCTAssertTrue(wrapped.contains(expectedBase64))
    }

    func test_wrapScriptForSafeSerialization_handlesQuerySelectorAll() {
        let wrapped = WebViewInspectorScriptUtils.wrapScriptForSafeSerialization("document.querySelectorAll('div');")
        XCTAssertTrue(wrapped.contains("Array.from(nodeList)"))
        XCTAssertTrue(wrapped.contains("tagName"))
    }

    func test_wrapScriptForSafeSerialization_handlesSingleElement() {
        let wrapped = WebViewInspectorScriptUtils.wrapScriptForSafeSerialization("document.getElementById('app')")
        XCTAssertTrue(wrapped.contains("type: 'DOM_ELEMENT'"))
    }

    func test_wrapScriptForSafeSerialization_handlesClassList() {
        let wrapped = WebViewInspectorScriptUtils.wrapScriptForSafeSerialization("document.body.classList")
        XCTAssertTrue(wrapped.contains("Array.from(classList)"))
    }

    func test_wrapScriptForSafeSerialization_supportsMultiStatementReturnAndCircularObjects() {
        let script = "const a = { name: '한글' }; a.self = a; return a;"
        let wrapped = WebViewInspectorScriptUtils.wrapScriptForSafeSerialization(script)

        XCTAssertTrue(wrapped.contains("new WeakSet()"))
        XCTAssertTrue(wrapped.contains("'[Circular]'"))
        XCTAssertTrue(wrapped.contains("new Function(__source)"))
        XCTAssertTrue(wrapped.contains("(0, eval)"))
    }

    func test_detectUnsupportedType_andEnhancedErrorMessage() {
        XCTAssertEqual(
            WebViewInspectorScriptUtils.detectUnsupportedType("document.querySelectorAll('.item')"),
            "NodeList"
        )
        XCTAssertEqual(
            WebViewInspectorScriptUtils.detectUnsupportedType("document.getElementById('root')"),
            "HTMLElement"
        )
        XCTAssertEqual(
            WebViewInspectorScriptUtils.detectUnsupportedType("new Promise(r => r(1))"),
            "Promise"
        )

        let errorMessage = WebViewInspectorScriptUtils.createEnhancedErrorMessage(
            originalError: "unsupported type",
            script: "document.querySelectorAll('a')"
        )
        XCTAssertTrue(errorMessage.contains("NodeList"))
        XCTAssertTrue(errorMessage.contains("Array.from"))
    }

    func test_formatEvaluationResult_formatsStructuredTypes() {
        let domResult: [String: Any] = [
            "type": "DOM_ELEMENT",
            "tagName": "DIV",
            "id": "hero",
            "className": "banner",
            "textContent": "Welcome"
        ]
        let formattedDom = WebViewInspectorScriptUtils.formatEvaluationResult(domResult)
        XCTAssertTrue(formattedDom.contains("<DIV>"))
        XCTAssertTrue(formattedDom.contains("id=\"hero\""))
        XCTAssertTrue(formattedDom.contains("Welcome"))

        let jsonDict: [String: Any] = ["count": 3, "ok": true]
        let formattedJson = WebViewInspectorScriptUtils.formatEvaluationResult(jsonDict)
        XCTAssertEqual(formattedJson, "{\"count\":3,\"ok\":true}")

        XCTAssertEqual(WebViewInspectorScriptUtils.formatEvaluationResult(nil), "null")
        XCTAssertEqual(WebViewInspectorScriptUtils.formatEvaluationResult(NSNull()), "null")
        XCTAssertEqual(WebViewInspectorScriptUtils.formatEvaluationResult(NSNumber(value: true)), "true")
    }
}
