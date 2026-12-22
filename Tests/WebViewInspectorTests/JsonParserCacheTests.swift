//
//  JsonParserCacheTests.swift
//  WebViewInspectorTests
//

import XCTest
@testable import WebViewInspector

final class JsonParserCacheTests: XCTestCase {

    func test_looksLikeJsonPayload_fastStructuralCheck() {
        XCTAssertTrue(WebViewInspectorJsonParser.looksLikeJsonPayload("{\"a\":1}"))
        XCTAssertTrue(WebViewInspectorJsonParser.looksLikeJsonPayload(">> [1, 2, 3]"))
        XCTAssertFalse(WebViewInspectorJsonParser.looksLikeJsonPayload("plain text"))
        XCTAssertFalse(WebViewInspectorJsonParser.looksLikeJsonPayload("{unclosed"))
    }

    func test_cachedParsing_avoidsDuplicateDecodingForPositiveAndNegativeResults() {
        let parser = WebViewInspectorJsonParser()
        parser.resetDebugDecodeCount()

        let jsonMsg = ">> {\"user\":\"seungho\",\"roles\":[\"admin\"]}"
        let first = parser.tryParseJsonPayload(forKey: "k1", message: jsonMsg)
        let second = parser.tryParseJsonPayload(forKey: "k1", message: jsonMsg)

        XCTAssertNotNil(first as? [String: Any])
        XCTAssertNotNil(second as? [String: Any])
        XCTAssertEqual(parser.debugDecodeCount, 1)

        // Negative result is also cached
        let invalidMsg = "{not valid json}"
        XCTAssertNil(parser.tryParseJsonPayload(forKey: "k2", message: invalidMsg))
        XCTAssertNil(parser.tryParseJsonPayload(forKey: "k2", message: invalidMsg))
        XCTAssertEqual(parser.debugDecodeCount, 2)
    }

    func test_largeJsonPayload_defersParsingUntilMaxLengthRemoved() {
        let parser = WebViewInspectorJsonParser()
        parser.resetDebugDecodeCount()

        let bigValue = String(repeating: "x", count: 12_000)
        let bigJson = "{\"data\":\"\(bigValue)\"}"

        XCTAssertTrue(WebViewInspectorJsonParser.isLargeJsonPayload(bigJson))

        // Skipped when maxLength cap is applied
        let skipped = parser.tryParseJsonPayload(
            forKey: "big1",
            message: bigJson,
            maxLength: WebViewInspectorJsonParser.defaultAutoParseMaxLength
        )
        XCTAssertNil(skipped)
        XCTAssertEqual(parser.debugDecodeCount, 0)

        // Parsed on demand when maxLength is nil
        let parsed = parser.tryParseJsonPayload(forKey: "big1", message: bigJson, maxLength: nil)
        XCTAssertNotNil(parsed as? [String: Any])
        XCTAssertEqual(parser.debugDecodeCount, 1)

        // Subsequent cached call hits cache even with maxLength cap
        let cached = parser.tryParseJsonPayload(
            forKey: "big1",
            message: bigJson,
            maxLength: WebViewInspectorJsonParser.defaultAutoParseMaxLength
        )
        XCTAssertNotNil(cached as? [String: Any])
        XCTAssertEqual(parser.debugDecodeCount, 1)
    }
}
