//
//  LocalizationsAndThemeTests.swift
//  WebViewInspectorTests
//

import XCTest
@testable import WebViewInspector

final class LocalizationsAndThemeTests: XCTestCase {

    func test_allEightLocalizationPresets_haveNonEmptyCoreStrings() {
        let presets: [WebViewInspectorLocalizations] = [
            .english, .korean, .japanese, .spanish,
            .french, .german, .chineseSimplified, .portuguese
        ]

        for loc in presets {
            XCTAssertFalse(loc.tabConsole.isEmpty)
            XCTAssertFalse(loc.tabNetwork.isEmpty)
            XCTAssertFalse(loc.tabStorage.isEmpty)
            XCTAssertFalse(loc.tabInfo.isEmpty)
            XCTAssertFalse(loc.startMonitoring.isEmpty)
            XCTAssertFalse(loc.stopMonitoring.isEmpty)
            XCTAssertFalse(loc.autoStartLabel.isEmpty)
            XCTAssertFalse(loc.parseLargeJsonLabel.isEmpty)
            XCTAssertFalse(loc.copyCurlTooltip.isEmpty)
        }
    }

    func test_bcp47LanguageResolution() {
        XCTAssertEqual(WebViewInspectorLocalizations.byLanguageCode("ko-KR"), .korean)
        XCTAssertEqual(WebViewInspectorLocalizations.byLanguageCode("ja_JP"), .japanese)
        XCTAssertEqual(WebViewInspectorLocalizations.byLanguageCode("zh-Hans-CN"), .chineseSimplified)
        XCTAssertEqual(WebViewInspectorLocalizations.byLanguageCode("pt_BR"), .portuguese)
        XCTAssertEqual(WebViewInspectorLocalizations.byLanguageCode("es-MX"), .spanish)
        XCTAssertEqual(WebViewInspectorLocalizations.byLanguageCode("fr-CA"), .french)
        XCTAssertEqual(WebViewInspectorLocalizations.byLanguageCode("de-AT"), .german)
        XCTAssertEqual(WebViewInspectorLocalizations.byLanguageCode("unknown"), .english)
    }

    func test_relativeTimeAndUsageCountFormatting() {
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        XCTAssertEqual(WebViewInspectorLocalizations.korean.formatUsageCount(3), "3회")
        XCTAssertEqual(WebViewInspectorLocalizations.english.formatUsageCount(3), "3x")
        XCTAssertEqual(WebViewInspectorLocalizations.korean.formatTimeAgo(now.addingTimeInterval(-10), now: now), "방금 전")
        XCTAssertEqual(WebViewInspectorLocalizations.korean.formatTimeAgo(now.addingTimeInterval(-300), now: now), "5분 전")
        XCTAssertEqual(WebViewInspectorLocalizations.english.formatTimeAgo(now.addingTimeInterval(-7200), now: now), "2h ago")
        XCTAssertEqual(WebViewInspectorLocalizations.japanese.formatTimeAgo(now.addingTimeInterval(-172_800), now: now), "2日前")
    }

    func test_themePresetsAndCopyWith() {
        let dark = WebViewInspectorTheme.dark
        let light = WebViewInspectorTheme.light
        let system = WebViewInspectorTheme.system

        XCTAssertEqual(dark.borderRadius, 12.0)
        XCTAssertEqual(light.borderRadius, 12.0)
        XCTAssertEqual(system.borderRadius, 12.0)

        let custom = dark.copyWith(borderRadius: 16.0, opacity: 0.9)
        XCTAssertEqual(custom.borderRadius, 16.0)
        XCTAssertEqual(custom.opacity, 0.9)

        for level in WebViewInspectorConsoleLevel.allCases {
            XCTAssertNotNil(dark.color(for: level))
            XCTAssertNotNil(light.color(for: level))
        }
    }
}
