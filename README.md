# WebView Inspector 🔍

[![Swift](https://img.shields.io/badge/Swift-5.7+%20%7C%206%20Ready-orange.svg)](https://swift.org)
[![Platform](https://img.shields.io/badge/Platform-iOS%2015%2B%20%7C%20macOS%2012%2B-blue.svg)](https://developer.apple.com)
[![SPM Compatible](https://img.shields.io/badge/SPM-Compatible-brightgreen.svg)](https://swift.org/package-manager)
[![CocoaPods Compatible](https://img.shields.io/badge/CocoaPods-Compatible-green.svg)](https://cocoapods.org)
[![Version](https://img.shields.io/badge/Version-2.0.0-blue.svg)](https://github.com/baccusf/wkwebview_inspector/releases)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Built with Claude](https://img.shields.io/badge/Built%20with-Claude-5A67D8.svg)](https://claude.ai)
[![Built with Codex](https://img.shields.io/badge/Built%20with-Codex-10a37f.svg)](https://openai.com/codex)

**Read in other languages**: **English** | [한국어](README_ko.md) | [日本語](README_ja.md)

---

### 🎯 Modern In-App DevTools Suite for iOS `WKWebView`

**WebView Inspector** is a zero-dependency Swift/UIKit (+ SwiftUI) DevTools suite for debugging iOS `WKWebView` instances directly inside your app. It brings a **5-tab DevTools interface** (`Console`, `Elements`, `Network`, `Storage`, `Info`), interactive DOM Element Picker with Box Model & live DOM editing, collapsible JSON Tree viewer, start-time & opt-in network monitoring with POSIX cURL export, `WKHTTPCookieStore` (`HttpOnly`) inspection, reactive runtime theme/locale switching, 8-language localization, and dark/light/system themes into either a draggable floating overlay or an embeddable panel.

---

## ✨ Key Features

### 💻 **Rich Console & Cached JSON Tree Viewer**
- **Real-time Console Capture**: Live monitoring of `console.log`, `warn`, `error`, `info`, and `debug` with circular-safe JS argument serialization and accurate per-WebView attribution.
- **Filter, Search, Bookmark & Copy**: Level filter chips (`All`, `LOG`, `WARN`, `ERR`, `DBG`, `INFO`, `★ Saved`), real-time keyword search, per-log bookmarking, and one-tap clipboard copy with feedback pill.
- **Collapsible JSON Tree (`WebViewInspectorJsonTreeView`)**: Syntax highlighting, `Tree` / `Raw` toggle, `path: value` copy, `NSCache`-backed positive/negative parse caching, and deferred on-demand `Parse JSON` for large (> 10 KB) payloads.
- **Enhanced JavaScript Execution (`WebViewInspectorScriptUtils`)**:
  - Smart quote normalization & UTF-8 safe Base64 decoding (`TextDecoder('utf-8')`) for Korean/Japanese/Emoji scripts.
  - Supports expressions, object literals (`{ a: 1 }`), multi-statement scripts, and top-level `return`.
  - Safe serialization for DOM elements (`querySelector`, `querySelectorAll`, `classList`), functions, and circular objects (`WeakSet`), with helpful error diagnostics.
- **15 Pre-loaded Script Snippets**: Usage-frequency sorted script history with configurable `maxScriptHistoryCount`.

### 🎯 **Interactive Element Inspector & Live DOM Editing (`Elements` Tab)**
- **Touch & Drag Element Picker**: Tap the header target button or `Pick Element` (`WebViewInspector.startElementPicker()`) to collapse the overlay into a compact top `PickBanner`, touch/drag across the `WKWebView` for live Chrome DevTools-style Box Model highlights (Margin/Border/Padding/Content + `tag#id.class W × H` tooltip), and release to select while blocking trailing clicks. Two-finger scrolling/zooming remains active while picking.
- **CSP-Safe & Open Shadow DOM Ready**: Uses 100% inline `element.style.*` overlays (no `<style>` injection) and recursive `shadowRoot.elementFromPoint` hit-testing.
- **DOM Inspection & `$0` Console Integration**: Parent/sibling/child DOM traversal chips, visual Box Model diagram, filterable Computed Styles, Attributes, `outerHTML` preview, CSS Selector / XPath copy, and one-tap **Use `$0` in Console** (`window.$0` / `$1`).
- **Mobile-Friendly Live DOM Editing**: Non-destructive **Hide / Show**, **Delete + 1-Level Undo** (Shadow DOM-safe via `isConnected`), **Duplicate**, inline **Edit Text**, **Attributes** add/edit/remove, **Inline CSS Styles** editing, and **Insert Child HTML** snippets (`<div>`, `<p>`, `<button>`, or custom HTML).

### 🌐 **Network Monitor (`fetch` / `XHR`) — Opt-in & Start-Time Capture**
- **Capture From WebView Start (Even Before Overlay Opens)**:
  - Global config (`enableNetworkMonitoring: true`), per-WebView parameter (`registerInspector(..., enableNetworkMonitoring: true)`), or 0ms pre-creation hook (`WebViewInspector.prepare(configuration, webViewId:enableNetworkMonitoring:)`).
- **One-Tap Start / Stop & Runtime Auto-Start**:
  - **Stop** restores original `window.fetch` / `XMLHttpRequest.prototype` and removes only inspector `WKUserScript`s (preserving host app user scripts and previously captured logs).
  - Toggle **Auto-start** at runtime for new WebViews and navigations.
- **DevTools Inspection & cURL Export**: Method (`GET`/`POST`/`PUT`/`DELETE`), `ERR`, and `SLOW` filters, error summary banner, JSON Tree payload inspection, and one-click POSIX **Copy cURL**.

### 🗄️ **Storage & Cookies (`WKHTTPCookieStore` + `document.cookie`)**
- Inspect, search, copy, add, edit, delete, and clear `localStorage`, `sessionStorage`, and `Cookies`.
- **Native `HttpOnly` & `Secure` Cookie Support**: Combines `WKHTTPCookieStore` with `document.cookie` so iOS `HttpOnly` auth/session cookies are visible (with `HttpOnly` / `Secure` badges) and deletable.
- Automatic inline JSON Tree preview for JSON-encoded values.

### 🧭 **Navigation & Page Info**
- Back / Forward / Reload navigation controls and editable URL bar with automatic `https://` normalization.
- Live tap-to-copy diagnostics cards: `Title`, `URL`, `Ready State`, `Viewport & DPR`, `DOM Nodes`, `Load Time (ms)`, and `User Agent`.

### ⚡ **Zero-Wrapper DX, Entry Triggers & Embeddable Panel**
- **`WKWebView` Extension**: Weak `NSMapTable` tracking, auto-generated IDs (`webview_1`, `webview_2`, …), and parameter-controlled `WKWebView.url` KVO observation (`observeURL: Bool`).
- **Entry Triggers**: Hidden multi-tap trigger on any `UIView` (`addWebViewInspectorTapTrigger`), and draggable edge-snapping floating button (`WebViewInspector.showFloatingButton()`) with live combined Console + Network error badge.
- **Embeddable Panel**: Present as an iOS 15+ resizable sheet (`WebViewInspectorPanelViewController.presentSheet(from:)`), embed in UIKit (`WebViewInspectorPanelView`), or embed directly in SwiftUI (`WebViewInspectorPanel`).
- **Smooth Scroll Performance**: Window pan gestures are bound strictly to the header bar and minimal pill, eliminating gesture conflicts with internal `UITableView` scrolling.

### 🎨 **Themes, Reactive Config & 8-Language Localization**
- Built-in `.dark` (default slate DevTools), `.light`, and iOS-native `.system` dynamic themes with `copyWith(...)`.
- **Reactive Runtime Config Updates**: Switch theme, language, or log limits live via `WebViewInspector.setTheme(_:)`, `WebViewInspector.setLocalizations(_:)`, or `WebViewInspector.updateConfig(_:)` without losing registered WebViews, logs, or selected DOM state.
- 8 complete language presets: English (`en`), Korean (`ko`), Japanese (`ja`), Spanish (`es`), French (`fr`), German (`de`), Chinese Simplified (`zh`), Portuguese (`pt`), plus BCP-47 lookup (`byLanguageCode`) and `.current` system locale detection.

---

## 📸 Screenshots

<table>
  <tr>
    <td align="center"><img src="screenshots/ios_console_dark.png" width="210" alt="Console Tab (Dark)"><br><sub><b>Console (Dark)</b><br>JSON Tree · Filters · Floating Button</sub></td>
    <td align="center"><img src="screenshots/ios_elements_dark.png" width="210" alt="Elements Tab (Dark)"><br><sub><b>Elements (v2.0)</b><br>Pick DOM · Box Model · Live Editing</sub></td>
    <td align="center"><img src="screenshots/ios_network_dark.png" width="210" alt="Network Tab"><br><sub><b>Network</b><br>Live / Stop / Auto-start · SLOW · cURL</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="screenshots/ios_storage_dark.png" width="210" alt="Storage & Cookies Tab"><br><sub><b>Storage &amp; Cookies</b><br>localStorage JSON · WKHTTPCookieStore</sub></td>
    <td align="center"><img src="screenshots/ios_info_dark.png" width="210" alt="Info Tab"><br><sub><b>Navigation &amp; Page Info</b><br>URL Bar · Viewport / DOM / Load Time</sub></td>
    <td align="center"><img src="screenshots/ios_console_light.png" width="210" alt="Light Theme"><br><sub><b>Light Theme</b><br>High-contrast Light / System Theme</sub></td>
  </tr>
</table>

---

## 📦 Installation

### Swift Package Manager

Add to your `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/baccusf/wkwebview_inspector.git", from: "2.0.0")
]
```

Or in Xcode: **File → Add Package Dependencies…** → `https://github.com/baccusf/wkwebview_inspector.git` (`2.0.0`+)

### CocoaPods

Add to your `Podfile`:

```ruby
pod 'WebViewInspector', '~> 2.0.0'
```

```bash
pod install
```

---

## 🚀 Quick Start

### 1. Zero-Wrapper Integration (Recommended)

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
            enableNetworkMonitoring: true, // Capture network from start even while overlay is closed
            localizations: .current,
            theme: .system
        )
        #endif

        let configuration = WKWebViewConfiguration()
        #if DEBUG
        // Optional: arm AT_DOCUMENT_START console & network hooks before WKWebView creation (0ms capture)
        WebViewInspector.prepare(configuration, webViewId: "main", enableNetworkMonitoring: true)
        #endif

        webView = WKWebView(frame: view.bounds, configuration: configuration)
        view.addSubview(webView)

        #if DEBUG
        // Parameter-controlled URL KVO tracking & per-WebView start-time network capture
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

### 2. Controlling Start-Time Network Collection

Collect network requests just like console logs—even before the inspector UI is ever shown:

```swift
// A. Global default for all newly registered WebViews
WebViewInspector.initializeDevelopment(enableNetworkMonitoring: true)

// B. Per-WebView override at registration time
webView.registerInspector(id: "checkout", observeURL: true, enableNetworkMonitoring: true)
WebViewInspector.registerWebView("analytics", webView: otherWebView, enableNetworkMonitoring: false)

// C. Pre-creation 0ms capture before instantiating WKWebView(frame:configuration:)
WebViewInspector.prepare(configuration, webViewId: "checkout", enableNetworkMonitoring: true)

// D. Runtime start / stop / auto-start controls
await WebViewInspector.enableNetworkMonitoring("checkout")
await WebViewInspector.disableNetworkMonitoring("checkout") // Restores fetch/XHR, keeps captured logs
WebViewInspector.setNetworkAutoStart(true)
```

### 3. Entry Triggers & Embeddable Panel (UIKit + SwiftUI)

```swift
// Hidden 5-tap trigger on any small UIView (logo, version label, navigation title)
logoView.addWebViewInspectorTapTrigger(tapCount: 5, window: 2.0, enabled: true)

// Draggable edge-snapping floating button with live Console + Network error badge
WebViewInspector.showFloatingButton(initialAlignment: .bottomRight)
WebViewInspector.hideFloatingButton()

// Present as an iOS 15+ resizable sheet
WebViewInspectorPanelViewController.presentSheet(from: self, initialTab: .network)

// Or embed directly inside SwiftUI
import SwiftUI

struct DebugSheetView: View {
    var body: some View {
        WebViewInspectorPanel(initialTab: .console)
    }
}
```

### 4. Multi-WebView & JavaScript Execution

```swift
// Register multiple WebViews (omit `id` to auto-generate "webview_1", "webview_2", ...)
let firstId = webView1.registerInspector(observeURL: true)
let secondId = webView2.registerInspector(id: "popup", observeURL: true)

// Switch active WebView
WebViewInspector.setActiveWebView(secondId)
let registered = WebViewInspector.getRegisteredWebViews()

// Execute JavaScript (async/await)
Task {
    let title = try await WebViewInspector.executeScript("document.title")
    print("Page title:", title ?? "nil")
}

// Execute JavaScript (completion handler — supports multi-statement & return)
WebViewInspector.executeScript("const links = document.querySelectorAll('a'); return { count: links.length };") { result, error in
    print(result ?? error?.localizedDescription ?? "")
}
```

### 5. Element Inspector, Live DOM Editing & Reactive Config Updates

```swift
// Start / stop interactive DOM element picking programmatically
await WebViewInspector.startElementPicker()
await WebViewInspector.stopElementPicker(clearHighlight: true)

// Mutate the currently selected element (window.$0)
await WebViewInspector.toggleSelectedElementVisibility()
await WebViewInspector.setSelectedElementStyle(property: "border", value: "2px solid #3B82F6")
await WebViewInspector.deleteSelectedElement()
await WebViewInspector.undoElementDelete()

// Switch theme or language at runtime without losing registered WebViews or logs
WebViewInspector.setTheme(.light)
WebViewInspector.setLocalizations(.korean)
WebViewInspector.updateConfig(WebViewInspector.instance.config.copyWith(maxConsoleLogCount: 300))
```

---

## ⚙️ Configuration Options

```swift
let config = WebViewInspectorConfig(
    maxConsoleLogCount: 500,
    enableScriptHistory: true,
    maxScriptHistoryCount: 25,
    enableAutoResultLogging: true,
    enableBase64ScriptEncoding: false,
    enableUnicodeQuoteNormalization: true,
    debugMode: true,
    enableNetworkMonitoring: false, // Set true to capture from start for all WebViews
    maxNetworkLogCount: 200,
    slowRequestThreshold: 3.0,      // Seconds before showing the SLOW badge
    localizations: .english,        // Or .current / .korean / .japanese / .byLanguageCode("ko-KR")
    theme: .dark,                   // Or .light / .system / .dark.copyWith(accent: .systemIndigo)
    onScriptExecuted: { script, webViewId in
        print("[\(webViewId)] Executed: \(script)")
    },
    onConsoleLog: { log in
        if log.level == .error { print("JS Error:", log.message) }
    },
    onNetworkLog: { log in
        if log.isError { print("HTTP Error:", log.method, log.url, log.statusCode ?? -1) }
    },
    onError: { error, webViewId in
        print("[\(webViewId)] Error:", error.localizedDescription)
    }
)

WebViewInspector.initialize(config: config)
```

> **Release Safety**: When `WebViewInspector.initialize*` is not called (e.g., wrapped in `#if DEBUG`), all static convenience methods are safe no-ops with zero runtime side effects.

---

## 🔄 Migration Guide (v0.0.9 → v1.0.0)

1. **Minimum Deployment Target**: Updated from `iOS 13.0` to **`iOS 15.0`** (and `macOS 12.0` for SwiftPM unit tests).
2. **Optional Zero-Wrapper Adoption**: Replace manual `registerWebView`/`updateWebViewUrl` boilerplate with `webView.registerInspector(id:observeURL:enableNetworkMonitoring:)`.
3. **Start-Time Network Capture**: Pass `enableNetworkMonitoring: true` to `initializeDevelopment`, `registerInspector`, or `WebViewInspector.prepare(configuration, webViewId:enableNetworkMonitoring:)` if you want network traffic recorded before opening the inspector.
4. **Custom `WebViewInspectorProtocol` Conformers**: Added Combine publishers, `config`, `isEnabled`, `dispose()`, `prepareConfiguration`, batch `addConsoleLogs`, and network monitoring methods. Standard `WebViewInspector` singleton callers remain source-compatible.

---

## 📱 Requirements

- **iOS 15.0+** (`macOS 12.0+` for SwiftPM unit tests)
- **Swift 5.7+ / Swift 6 Strict Concurrency (`Sendable`) Ready**
- **Xcode 14.0+**

## 🤝 Contributing

Contributions are welcome! Run tests and iOS Simulator verification before opening a PR:

```bash
swift test
xcodebuild -scheme WebViewInspector -destination 'generic/platform=iOS Simulator' build
```

## 📄 License

MIT License — see [LICENSE](LICENSE) for details.

## 🔗 Links

- [Example App Guide](Example/WebViewInspectorExample/README.md)
- [Architecture & Developer Guide (CLAUDE.md)](CLAUDE.md)
- [Changelog](CHANGELOG.md)
- [Issues](https://github.com/baccusf/wkwebview_inspector/issues)
