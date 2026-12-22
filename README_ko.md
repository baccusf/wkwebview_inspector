# WebView Inspector 🔍

[![Swift](https://img.shields.io/badge/Swift-5.7+%20%7C%206%20Ready-orange.svg)](https://swift.org)
[![Platform](https://img.shields.io/badge/Platform-iOS%2015%2B%20%7C%20macOS%2012%2B-blue.svg)](https://developer.apple.com)
[![SPM Compatible](https://img.shields.io/badge/SPM-Compatible-brightgreen.svg)](https://swift.org/package-manager)
[![CocoaPods Compatible](https://img.shields.io/badge/CocoaPods-Compatible-green.svg)](https://cocoapods.org)
[![Version](https://img.shields.io/badge/Version-2.0.0-blue.svg)](https://github.com/baccusf/wkwebview_inspector/releases)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Built with Claude](https://img.shields.io/badge/Built%20with-Claude-5A67D8.svg)](https://claude.ai)
[![Built with Codex](https://img.shields.io/badge/Built%20with-Codex-10a37f.svg)](https://openai.com/codex)

**다른 언어로 읽기**: [English](README.md) | **한국어** | [日本語](README_ja.md)

---

### 🎯 iOS `WKWebView`를 위한 모던 인앱 DevTools 스위트

**WebView Inspector**는 외부 의존성 없는 순수 Swift/UIKit (+ SwiftUI) 기반 `WKWebView` 디버깅 스위트입니다. **5탭 DevTools 인터페이스**(`콘솔`, `요소`, `네트워크`, `스토리지`, `정보`), Box Model 및 실시간 DOM 편집을 지원하는 인터랙티브 요소 인스펙터, 접이식 JSON 트리 뷰어, 웹뷰 시작 시점부터 수집 가능한 Opt-in 네트워크 모니터(cURL 복사), `WKHTTPCookieStore` 기반 `HttpOnly` 쿠키 조회·편집, 런타임 실시간 테마/언어 전환, 8개 언어 다국어 및 다크/라이트/시스템 테마를 드래그 가능한 플로팅 오버레이 또는 임베드 패널로 제공합니다.

---

## ✨ 주요 기능

### 💻 **리치 콘솔 & 캐시 기반 JSON 트리 뷰어**
- **실시간 콘솔 모니터링**: `console.log`, `warn`, `error`, `info`, `debug` 실시간 캡처, 순환 참조 안전 직렬화 및 WebView별 정확한 ID 매핑.
- **필터·검색·북마크·복사**: 레벨 필터 칩(`전체`, `LOG`, `WARN`, `ERR`, `DBG`, `INFO`, `★ 북마크`), 실시간 키워드 검색, 로그 북마크, 원탭 클립보드 복사 및 피드백 배지.
- **접이식 JSON 트리 (`WebViewInspectorJsonTreeView`)**: 구문 강조, `트리`/`원본` 전환, `path: value` 복사, `NSCache` 기반 양성/음성 파싱 캐시 및 10KB 초과 대용량 페이로드 온디맨드 `JSON 펼치기`.
- **향상된 JavaScript 실행 엔진 (`WebViewInspectorScriptUtils`)**:
  - 유니코드 스마트 따옴표 정규화 및 한글·일본어·이모지를 완벽 보존하는 UTF-8 Base64 디코딩(`TextDecoder('utf-8')`).
  - 표현식, 객체 리터럴(`{ a: 1 }`), 다중문 스크립트, top-level `return` 실행 지원.
  - DOM 객체(`querySelector`, `querySelectorAll`, `classList`), 함수, 순환 참조(`WeakSet`) 안전 직렬화 및 에러 원인별 대안 제안.
- **15개 기본 유틸리티 스니펫**: 사용 빈도순 정렬 스크립트 히스토리(`maxScriptHistoryCount` 설정 지원).

### 🎯 **인터랙티브 요소 인스펙터 & 실시간 DOM 편집 (`요소` 탭)**
- **터치 & 드래그 요소 선택(Pick Mode)**: 헤더 타깃 버튼 또는 `요소 선택`(`WebViewInspector.startElementPicker()`)을 누르면 오버레이가 상단 컴팩트 `PickBanner`로 축소되며, `WKWebView`를 터치·드래그하는 동안 Chrome DevTools 스타일 Box Model 하이라이트(Margin/Border/Padding/Content + `tag#id.class W × H` 툴팁)를 실시간 표시합니다. Pick Mode 중에도 두 손가락 스크롤/줌을 지원합니다.
- **CSP 안전 & Open Shadow DOM 지원**: `<style>` 태그 주입 없이 인라인 `element.style.*`만 사용하며, `shadowRoot.elementFromPoint` 재귀 탐색으로 Open Shadow DOM 내부 요소까지 검사합니다.
- **DOM 분석 & `$0` 콘솔 연동**: 부모/형제/자식 노드 상대 탐색 칩, Box Model 다이어그램, 검색 가능한 계산된 스타일, 속성, `outerHTML` 미리보기, CSS Selector / XPath 복사, 원탭 **콘솔에서 `$0` 사용**(`window.$0` / `$1`).
- **모바일 친화적 실시간 DOM 편집**: 비파괴적 **숨기기/보이기**, **삭제 + 1단계 되돌리기**(Shadow DOM 호환 `isConnected`), **복제**, 인라인 **텍스트 편집**, **속성** 추가/수정/삭제, **인라인 CSS 스타일** 편집, **자식 HTML 스니펫 삽입**(`<div>`, `<p>`, `<button>` 등).

### 🌐 **네트워크 모니터 (`fetch` / `XHR`) — Opt-in & 웹뷰 시작 시점 수집**
- **오버레이가 닫혀 있어도 웹뷰 시작부터 수집**:
  - 전역 설정(`enableNetworkMonitoring: true`), 개별 WebView 파라미터(`registerInspector(..., enableNetworkMonitoring: true)`), 또는 `WKWebView` 생성 전 0ms 사전 장착(`WebViewInspector.prepare(configuration, webViewId:enableNetworkMonitoring:)`)으로 최초 페이지 로드 요청까지 누락 없이 캡처.
- **원탭 시작 / 정지 & 런타임 자동 시작**:
  - **정지** 시 원본 `window.fetch` / `XMLHttpRequest.prototype`을 복원하고 인스펙터 `WKUserScript`만 안전하게 제거(호스트 앱 스크립트 및 기존 수집 로그 보존).
  - 네트워크 탭 또는 API에서 런타임 **자동 시작** 토글 가능.
- **필터 & cURL 복사**: 메서드(`GET`/`POST`/`PUT`/`DELETE`), `ERR`, `SLOW` 필터, 실패 요청 요약 배너, 요청/응답 헤더·바디 JSON 트리 검사, 원클릭 POSIX **cURL 복사**.

### 🗄️ **스토리지 & 쿠키 (`WKHTTPCookieStore` + `document.cookie`)**
- `localStorage`, `sessionStorage`, `Cookies` 조회·검색·복사·추가·수정·삭제·전체 삭제 지원.
- **iOS 네이티브 `HttpOnly` / `Secure` 쿠키 지원**: `WKHTTPCookieStore`와 `document.cookie`를 통합 조회해 JS로 접근할 수 없는 `HttpOnly` 인증 쿠키까지 배지(`HttpOnly`, `Secure`)와 함께 확인 및 삭제 가능.
- JSON 문자열 값은 자동으로 인라인 JSON 트리 프리뷰 제공.

### 🧭 **네비게이션 & 페이지 정보**
- 뒤로 / 앞으로 / 새로고침 버튼과 `https://` 자동 보정 편집 가능 URL 바.
- 탭하여 복사 가능한 페이지·환경 진단 카드: `제목`, `URL`, `로드 상태`, `뷰포트 & DPR`, `DOM 노드`, `로드 시간(ms)`, `User Agent`.

### ⚡ **Zero-Wrapper DX, 진입 트리거 & 임베드 패널**
- **`WKWebView` 확장**: `NSMapTable` 약한 참조 추적(메모리 누수 방지), 자동 ID 생성(`webview_1`, `webview_2`, …), 파라미터로 제어하는 `WKWebView.url` KVO 자동 추적(`observeURL: Bool`).
- **진입 트리거**: 로고·타이틀 등 임의 `UIView`에 부착하는 숨김 5탭 제스처(`addWebViewInspectorTapTrigger`), 콘솔+네트워크 합산 에러 뱃지가 표시되는 엣지 스냅 플로팅 버튼(`WebViewInspector.showFloatingButton()`).
- **임베드 패널**: iOS 15+ 바텀시트(`WebViewInspectorPanelViewController.presentSheet(from:)`), UIKit 뷰(`WebViewInspectorPanelView`), SwiftUI 뷰(`WebViewInspectorPanel`)로 자유롭게 임베드.
- **부드러운 스크롤 성능**: 윈도우 드래그 제스처를 헤더와 미니멀 필에만 바인딩해 탭 내부 `UITableView` 스크롤과의 충돌 제거.

### 🎨 **테마, 리액티브 설정 & 8개 언어 다국어**
- `.dark`(기본 슬레이트 DevTools), `.light`, iOS 동적 `.system` 테마 및 `copyWith(...)` 커스터마이징.
- **런타임 실시간 설정 변경**: 등록된 WebView·로그·선택 요소를 잃지 않고 `WebViewInspector.setTheme(_:)`, `WebViewInspector.setLocalizations(_:)`, `WebViewInspector.updateConfig(_:)`로 테마·언어·로그 한도를 즉시 반영.
- 8개 언어 프리셋(`en`, `ko`, `ja`, `es`, `fr`, `de`, `zh`, `pt`), BCP-47 파싱(`byLanguageCode("ko-KR")`), `.current` 시스템 언어 자동 매칭.

---

## 📸 스크린샷

<table>
  <tr>
    <td align="center"><img src="screenshots/ios_console_dark.png" width="210" alt="Console 탭 (Dark)"><br><sub><b>콘솔 (Dark)</b><br>JSON 트리 · 필터 · 플로팅 버튼</sub></td>
    <td align="center"><img src="screenshots/ios_elements_dark.png" width="210" alt="Elements 탭 (Dark)"><br><sub><b>요소 인스펙터 (v2.0)</b><br>DOM 선택 · Box Model · 실시간 편집</sub></td>
    <td align="center"><img src="screenshots/ios_network_dark.png" width="210" alt="Network 탭"><br><sub><b>네트워크</b><br>수집 중 · 정지/자동 시작 · SLOW · cURL</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="screenshots/ios_storage_dark.png" width="210" alt="Storage & Cookies 탭"><br><sub><b>스토리지 &amp; 쿠키</b><br>localStorage JSON · WKHTTPCookieStore</sub></td>
    <td align="center"><img src="screenshots/ios_info_dark.png" width="210" alt="Info 탭"><br><sub><b>네비게이션 &amp; 페이지 정보</b><br>URL 바 · 뷰포트 / DOM / 로드 시간</sub></td>
    <td align="center"><img src="screenshots/ios_console_light.png" width="210" alt="Light 테마"><br><sub><b>라이트 테마</b><br>고대비 라이트 / 시스템 테마</sub></td>
  </tr>
</table>

---

## 📦 설치

### Swift Package Manager

`Package.swift`에 추가:

```swift
dependencies: [
    .package(url: "https://github.com/baccusf/wkwebview_inspector.git", from: "2.0.0")
]
```

또는 Xcode에서 **File → Add Package Dependencies…** → `https://github.com/baccusf/wkwebview_inspector.git` (`2.0.0`+)

### CocoaPods

`Podfile`에 추가:

```ruby
pod 'WebViewInspector', '~> 2.0.0'
```

```bash
pod install
```

---

## 🚀 빠른 시작

### 1. Zero-Wrapper 통합 (권장)

```swift
import UIKit
import WebKit
import WebViewInspector

final class WebViewController: UIViewController {
    private var webView: WKWebView!

    override func viewDidLoad() {
        super.viewDidLoad()

        #if DEBUG
        WebViewInspector.initializeDevelopment(
            enableNetworkMonitoring: true, // 오버레이가 닫혀 있어도 웹뷰 시작부터 네트워크 수집
            localizations: .current,
            theme: .system
        )
        #endif

        let configuration = WKWebViewConfiguration()
        #if DEBUG
        // 선택: WKWebView 생성 전에 호출하면 첫 페이지 로드의 0ms 요청/콘솔까지 누락 없이 수집
        WebViewInspector.prepare(configuration, webViewId: "main", enableNetworkMonitoring: true)
        #endif

        webView = WKWebView(frame: view.bounds, configuration: configuration)
        view.addSubview(webView)

        #if DEBUG
        // observeURL / enableNetworkMonitoring 파라미터로 세밀하게 제어
        webView.registerInspector(
            id: "main",
            observeURL: true,
            enableNetworkMonitoring: true
        )
        WebViewInspector.showFloatingButton()
        #endif

        webView.load(URLRequest(url: URL(string: "https://apple.com")!))
    }

    deinit {
        #if DEBUG
        webView?.unregisterInspector()
        #endif
    }
}
```

### 2. 웹뷰 시작 시점 네트워크 수집 제어

인스펙터 오버레이를 열기 전에도 콘솔 로그처럼 네트워크 요청을 수집할 수 있습니다:

```swift
// A. 전역 기본값 설정 (등록되는 모든 WebView에 적용)
WebViewInspector.initializeDevelopment(enableNetworkMonitoring: true)

// B. 개별 WebView 등록 시 파라미터로 제어
webView.registerInspector(id: "checkout", observeURL: true, enableNetworkMonitoring: true)
WebViewInspector.registerWebView("analytics", webView: otherWebView, enableNetworkMonitoring: false)

// C. WKWebView 생성 전 사전 장착 (최초 로드 0ms부터 캡처)
WebViewInspector.prepare(configuration, webViewId: "checkout", enableNetworkMonitoring: true)

// D. 런타임 시작 / 정지 / 자동 시작 토글
await WebViewInspector.enableNetworkMonitoring("checkout")
await WebViewInspector.disableNetworkMonitoring("checkout") // 원본 fetch/XHR 복원, 기존 로그 유지
WebViewInspector.setNetworkAutoStart(true)
```

### 3. 진입 트리거 & 임베드 패널 (UIKit + SwiftUI)

```swift
// 임의 UIView(앱 로고, 버전 라벨, 네비게이션 타이틀 등)에 숨김 5탭 트리거 부착
logoView.addWebViewInspectorTapTrigger(tapCount: 5, window: 2.0, enabled: true)

// 콘솔+네트워크 합산 에러 뱃지가 표시되는 엣지 스냅 플로팅 버튼
WebViewInspector.showFloatingButton(initialAlignment: .bottomRight)
WebViewInspector.hideFloatingButton()

// iOS 15+ 리사이즈 가능한 바텀시트로 바로 표시
WebViewInspectorPanelViewController.presentSheet(from: self, initialTab: .network)

// SwiftUI에서 직접 임베드
import SwiftUI

struct DebugSheetView: View {
    var body: some View {
        WebViewInspectorPanel(initialTab: .console)
    }
}
```

### 4. 다중 WebView & JavaScript 실행

```swift
// 여러 WebView 등록 (id 생략 시 "webview_1", "webview_2" ... 자동 생성)
let firstId = webView1.registerInspector(observeURL: true)
let secondId = webView2.registerInspector(id: "popup", observeURL: true)

// 활성 WebView 전환
WebViewInspector.setActiveWebView(secondId)
let registered = WebViewInspector.getRegisteredWebViews()

// JavaScript 실행 (async/await)
Task {
    let title = try await WebViewInspector.executeScript("document.title")
    print("페이지 제목:", title ?? "nil")
}

// JavaScript 실행 (completion handler — 다중문 및 return 지원)
WebViewInspector.executeScript("const links = document.querySelectorAll('a'); return { count: links.length };") { result, error in
    print(result ?? error?.localizedDescription ?? "")
}
```

---

## ⚙️ 구성 옵션

```swift
let config = WebViewInspectorConfig(
    maxConsoleLogCount: 500,
    enableScriptHistory: true,
    maxScriptHistoryCount: 25,
    enableAutoResultLogging: true,
    enableBase64ScriptEncoding: false,
    enableUnicodeQuoteNormalization: true,
    debugMode: true,
    enableNetworkMonitoring: false, // true 설정 시 모든 WebView에서 시작부터 네트워크 수집
    maxNetworkLogCount: 200,
    slowRequestThreshold: 3.0,      // SLOW 뱃지 표시 임계값(초)
    localizations: .korean,         // 또는 .current / .english / .byLanguageCode("ko-KR")
    theme: .dark,                   // 또는 .light / .system / .dark.copyWith(accent: .systemIndigo)
    onScriptExecuted: { script, webViewId in
        print("[\(webViewId)] 실행됨: \(script)")
    },
    onConsoleLog: { log in
        if log.level == .error { print("JS 에러:", log.message) }
    },
    onNetworkLog: { log in
        if log.isError { print("HTTP 에러:", log.method, log.url, log.statusCode ?? -1) }
    },
    onError: { error, webViewId in
        print("[\(webViewId)] 오류:", error.localizedDescription)
    }
)

WebViewInspector.initialize(config: config)
```

> **Release 빌드 안전성**: `#if DEBUG` 블록 밖에서 `WebViewInspector.initialize*`가 호출되지 않은 경우, 모든 정적 편의 메서드는 부작용 없이 안전한 no-op으로 동작합니다.

---

## 🔄 마이그레이션 가이드 (v0.0.9 → v1.0.0)

1. **최소 지원 버전 상향**: `iOS 13.0` → **`iOS 15.0`** (SwiftPM 단위 테스트용 `macOS 12.0`).
2. **Zero-Wrapper 확장 도입 (선택)**: 수동 `registerWebView`/`updateWebViewUrl` 대신 `webView.registerInspector(id:observeURL:enableNetworkMonitoring:)` 사용을 권장합니다.
3. **웹뷰 시작 시점 네트워크 수집**: 오버레이 노출 전부터 네트워크 요청을 기록하려면 `initializeDevelopment(enableNetworkMonitoring: true)`, `registerInspector(..., enableNetworkMonitoring: true)` 또는 `WebViewInspector.prepare(configuration, webViewId:enableNetworkMonitoring: true)`를 사용하세요.
4. **커스텀 `WebViewInspectorProtocol` 구현체 (해당 시)**: Combine publisher, `config`, `isEnabled`, `dispose()`, `prepareConfiguration`, 배치 `addConsoleLogs`, 네트워크 메서드가 추가되었습니다. 일반 `WebViewInspector` 싱글톤 사용자는 기존 코드와 호환됩니다.

---

## 📱 요구사항

- **iOS 15.0+** (SwiftPM 단위 테스트용 `macOS 12.0+`)
- **Swift 5.7+ / Swift 6 Strict Concurrency (`Sendable`) 완전 대응**
- **Xcode 14.0+**

## 🤝 기여하기

기여를 환영합니다! PR 전 아래 테스트와 iOS 시뮬레이터 빌드를 확인해 주세요:

```bash
swift test
xcodebuild -scheme WebViewInspector -destination 'generic/platform=iOS Simulator' build
```

## 📄 라이선스

MIT 라이선스 — 자세한 내용은 [LICENSE](LICENSE) 파일을 참조하세요.

## 🔗 링크

- [예제 앱 가이드](Example/WebViewInspectorExample/README.md)
- [아키텍처 및 개발 가이드 (CLAUDE.md)](CLAUDE.md)
- [변경 이력 (CHANGELOG.md)](CHANGELOG.md)
- [이슈 보고](https://github.com/baccusf/wkwebview_inspector/issues)
