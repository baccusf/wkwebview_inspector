# WebView Inspector

[![Swift](https://img.shields.io/badge/Swift-5.7+-orange.svg)](https://swift.org)
[![Platform](https://img.shields.io/badge/Platform-iOS%2013%2B%20%7C%20macOS%2011%2B-blue.svg)](https://developer.apple.com)
[![SPM Compatible](https://img.shields.io/badge/SPM-Compatible-brightgreen.svg)](https://swift.org/package-manager)
[![CocoaPods Compatible](https://img.shields.io/badge/CocoaPods-Compatible-green.svg)](https://cocoapods.org)
[![Version](https://img.shields.io/badge/Version-0.0.9-red.svg)](https://github.com/baccusf/wkwebview_inspector/releases)
[![License](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Built with Claude](https://img.shields.io/badge/Built%20with-Claude-5A67D8.svg)](https://claude.ai)
[![Built with Codex](https://img.shields.io/badge/Built%20with-Codex-10a37f.svg)](https://openai.com/codex)

**다른 언어로 읽기**: [English](README.md) | [日本語](README_ja.md)

---

### 🎯 iOS를 위한 제로 설정 WebView 디버깅 도구

WebView Inspector는 iOS 애플리케이션의 WKWebView에 대한 실시간 콘솔 모니터링과 JavaScript 실행 기능을 제공하는 강력한 디버깅 도구입니다. 자동 UI 주입과 외부 의존성 없는 구조로 개발 워크플로우에 원활하게 통합됩니다.

### ✨ 주요 기능

- 🚀 **제로 설정 자동 UI 주입** - 수동 설정 불필요
- 📊 **실시간 콘솔 모니터링** - 로그, 경고, 오류를 즉시 확인
- 💻 **향상된 JavaScript 실행** - 지능형 결과 처리와 함께 스크립트 실행
- 📝 **스마트 스크립트 히스토리** - 검색 및 관리 기능을 갖춘 영구 저장
- 🔄 **다중 WebView 지원** - 여러 WebView 간 원활한 전환
- 🎨 **드래그 가능한 오버레이 인터페이스** - 최소, 일반, 전체 화면 모드
- 🏗️ **순수 Swift 구현** - 외부 의존성 없음

### 📦 설치

#### Swift Package Manager

`Package.swift`에 추가:

```swift
dependencies: [
    .package(url: "https://github.com/baccusf/wkwebview_inspector.git", from: "0.0.9")
]
```

또는 Xcode에서:
1. File → Add Package Dependencies
2. 입력: `https://github.com/baccusf/wkwebview_inspector.git`
3. 버전: `0.0.9`
4. Add Package 클릭

#### CocoaPods

`Podfile`에 추가:

```ruby
pod 'WebViewInspector', '~> 0.0.9'
```

그런 다음 실행:
```bash
pod install
```

### 🚀 빠른 시작

```swift
import WebViewInspector
import WebKit

class ViewController: UIViewController {
    @IBOutlet weak var webView: WKWebView!

    override func viewDidLoad() {
        super.viewDidLoad()

        // 개발 모드에서 초기화
        #if DEBUG
        WebViewInspector.quickSetupDevelopment(
            webView: webView,
            id: "main"
        )
        #endif

        // 웹 콘텐츠 로드
        webView.load(URLRequest(url: URL(string: "https://example.com")!))
    }

    deinit {
        #if DEBUG
        WebViewInspector.unregisterWebView("main")
        #endif
    }
}
```

### 🎮 사용법

#### Inspector 표시/숨기기

```swift
// Inspector 오버레이 표시
WebViewInspector.show()

// Inspector 오버레이 숨기기
WebViewInspector.hide()

// 표시 상태 토글
WebViewInspector.toggle()
```

#### JavaScript 실행

```swift
// 동기 실행
if let result = WebViewInspector.executeScript("document.title") {
    print("페이지 제목: \(result)")
}

// 비동기 실행
Task {
    if let result = await WebViewInspector.executeScriptAsync("fetch('/api/data')") {
        print("API 결과: \(result)")
    }
}
```

#### 다중 WebView 관리

```swift
// 여러 WebView 등록
WebViewInspector.registerWebView("tab1", webView: webView1)
WebViewInspector.registerWebView("tab2", webView: webView2)

// 활성 WebView 전환
WebViewInspector.setActiveWebView("tab2")

// 등록된 모든 WebView 가져오기
let webViewIds = WebViewInspector.getRegisteredWebViewIds()
```

### ⚙️ 고급 설정

```swift
let config = WebViewInspectorConfig(
    maxConsoleLogCount: 500,           // 유지할 최대 콘솔 로그 수
    enableScriptHistory: true,         // 영구 스크립트 히스토리 활성화
    enableAutoResultLogging: true,     // 실행 결과 자동 로깅
    enableBase64ScriptEncoding: false, // 스크립트 Base64 인코딩
    debugMode: true                    // 디버그 로깅 활성화
)

WebViewInspector.initialize(config: config)
```

### 🎨 UI 커스터마이징

Inspector 오버레이는 세 가지 표시 모드를 제공합니다:
- **최소 모드**: 필수 정보만 표시하는 컴팩트 뷰
- **일반 모드**: 콘솔과 컨트롤이 균형잡힌 뷰
- **전체 모드**: 최대 가시성을 제공하는 확장 뷰

사용자는 오버레이를 드래그하여 화면의 어디든 재배치할 수 있습니다.

### 📱 요구사항

- iOS 13.0+ / macOS 11.0+
- Swift 5.7+
- Xcode 14.0+

### 🤝 기여하기

기여를 환영합니다! Pull Request를 자유롭게 제출해 주세요.

### 📄 라이센스

MIT 라이센스 - 자세한 내용은 [LICENSE](LICENSE) 파일을 참조하세요.

### 🔗 링크

- [문서](https://github.com/baccusf/wkwebview_inspector/wiki)
- [이슈 보고](https://github.com/baccusf/wkwebview_inspector/issues)
- [예제 프로젝트](https://github.com/baccusf/wkwebview_inspector/tree/main/Example)
