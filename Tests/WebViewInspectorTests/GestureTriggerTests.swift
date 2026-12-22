//
//  GestureTriggerTests.swift
//  WebViewInspectorTests
//

import XCTest
@testable import WebViewInspector

final class GestureTriggerTests: XCTestCase {

    func test_tapTrigger_firesAfterConfiguredCountWithinWindow() {
        var currentTime = Date(timeIntervalSince1970: 1000)
        var fireCount = 0
        let detector = WebViewInspectorTapTriggerDetector(
            tapCount: 5,
            window: 2.0,
            enabled: true,
            now: { currentTime },
            onTriggered: { fireCount += 1 }
        )

        for i in 0..<4 {
            currentTime = Date(timeIntervalSince1970: 1000 + Double(i) * 0.2)
            XCTAssertFalse(detector.registerTap())
        }
        XCTAssertEqual(fireCount, 0)

        currentTime = Date(timeIntervalSince1970: 1001.0)
        XCTAssertTrue(detector.registerTap())
        XCTAssertEqual(fireCount, 1)
    }

    func test_tapTrigger_expiresOldTapsOutsideWindow() {
        var currentTime = Date(timeIntervalSince1970: 2000)
        var fireCount = 0
        let detector = WebViewInspectorTapTriggerDetector(
            tapCount: 3,
            window: 1.0,
            enabled: true,
            now: { currentTime },
            onTriggered: { fireCount += 1 }
        )

        XCTAssertFalse(detector.registerTap())
        currentTime = Date(timeIntervalSince1970: 2000.4)
        XCTAssertFalse(detector.registerTap())

        // Jump past the 1.0s rolling window
        currentTime = Date(timeIntervalSince1970: 2003.0)
        XCTAssertFalse(detector.registerTap())
        XCTAssertEqual(fireCount, 0)
    }

    func test_tapTrigger_disabledIgnoresTaps() {
        var fireCount = 0
        let detector = WebViewInspectorTapTriggerDetector(
            tapCount: 2,
            window: 2.0,
            enabled: false,
            onTriggered: { fireCount += 1 }
        )

        XCTAssertFalse(detector.registerTap())
        XCTAssertFalse(detector.registerTap())
        XCTAssertEqual(fireCount, 0)
    }
}
