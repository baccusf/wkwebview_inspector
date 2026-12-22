# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

WebViewInspector is a pure Swift/UIKit (+ optional SwiftUI) in-app DevTools suite for iOS `WKWebView` (iOS 15.0+, Swift 5.7+).

**Key Features**:
- 4-tab DevTools suite (`Console`, `Network`, `Storage`, `Info`) with live error count badges
- Rich Console UX: level filter chips, search, bookmarking, one-tap copy, cached collapsible JSON tree (`WebViewInspectorJsonTreeView` + `WebViewInspectorJsonParser`, lazy `Parse JSON` for >10 KB payloads)
- UTF-8 / DOM / circular-safe JS evaluation (`WebViewInspectorScriptUtils`)
- Opt-in & start-time Network Monitor (`fetch`/`XHR`) with `AT_DOCUMENT_START` capture, `WebViewInspector.prepare(_:webViewId:enableNetworkMonitoring:)`, Stop/Resume, runtime Auto-start, and POSIX `toCurlCommand()`
- Storage & Cookies CRUD combining native `WKHTTPCookieStore` (`HttpOnly`/`Secure`) with `document.cookie`
- Navigation & Page Info diagnostics (`Back`/`Forward`/`Reload`, `https://` URL normalization, viewport/DPR/DOM/load time/UA)
- Zero-wrapper `WKWebView` extension (`registerInspector(id:url:observeURL:enableNetworkMonitoring:)`) with weak `NSMapTable` tracking
- Entry triggers (`UIView.addWebViewInspectorTapTrigger`, `WebViewInspector.showFloatingButton`) & embeddable panels (`WebViewInspectorPanelView`, `WebViewInspectorPanelViewController`, SwiftUI `WebViewInspectorPanel`)
- 8-language localizations (`WebViewInspectorLocalizations`) and `.dark`/`.light`/`.system` themes (`WebViewInspectorTheme`)

## Development Commands

```bash
# Build & run unit tests on macOS
swift build
swift test

# Verify iOS 15.0+ Simulator build (compiles all UIKit + SwiftUI sources)
xcodebuild -scheme WebViewInspector -destination 'generic/platform=iOS Simulator' build

# Validate CocoaPods spec
pod spec lint WebViewInspector.podspec --quick --allow-warnings
```

## Module Structure

```
Sources/WebViewInspector/
├── Core/
│   ├── WebViewInspector.swift                     # Main singleton facade (safe no-op when uninitialized)
│   ├── WebViewInspectorProtocol.swift             # Reactive Combine + Delegate protocol contract
│   ├── WebViewInspectorImpl.swift                 # Core state, per-WebView console/network hooks
│   ├── WebViewInspectorConfig.swift               # Config, ConsoleMessage, ConsoleLevel, weak Instance
│   ├── WebViewInspectorNetworkLog.swift           # Network entry model + POSIX cURL generator
│   └── WKWebView+WebViewInspector.swift           # Zero-wrapper extension, weak registry, optional URL KVO
├── Services/
│   ├── WebViewInspectorScriptHistory.swift        # Cached script history with defaults & cap
│   ├── WebViewInspectorNetworkService.swift       # Opt-in & pre-load fetch/XHR interceptor + safe uninstall
│   ├── WebViewInspectorStorageService.swift       # localStorage/sessionStorage/Cookies(WKHTTPCookieStore)
│   └── WebViewInspectorPageInfoService.swift      # Page metadata snapshot + URL normalization
├── Utils/
│   ├── WebViewInspectorConstants.swift            # Dimensions & legacy color constants
│   ├── WebViewInspectorScriptUtils.swift          # UTF-8 Base64, DOM/circular serialization, diagnostics
│   ├── WebViewInspectorJsonParser.swift           # NSCache-backed JSON parse cache + 10KB threshold
│   └── WebViewInspectorLocalizations.swift        # 8-language presets + BCP-47 resolution
└── UI/ (canImport(UIKit))
    ├── Theme/WebViewInspectorTheme.swift          # .dark / .light / .system + copyWith
    ├── Overlay/                                   # MinimalView, FloatingButton, GestureTrigger
    ├── Panel/                                     # HeaderView, SelectorView, PanelView, PanelVC, SwiftUI
    ├── Console/                                   # Tab, Input, Output, LogCell, HistoryPopup, JsonTree
    ├── Network/                                   # NetworkTabView, NetworkLogCell
    ├── Storage/                                   # StorageTabView, StorageEntryCell
    ├── Info/                                      # InfoTabView
    ├── WebViewInspectorOverlayWindow.swift        # Active UIWindowScene discovery + pass-through hitTest
    ├── WebViewInspectorViewController.swift       # Header-only drag + size-mode & minimal pill manager
    └── WebViewInspectorView.swift                 # Backward-compatible shell wrapping Header + Panel
```

## Architecture Notes

- **No Retain Cycles**: `WebViewInspectorInstance.webView` is `weak`, `WKWebView` ID tracking uses `NSMapTable<WKWebView, NSString>.weakToStrongObjects()`, and `WKScriptMessageHandler` proxies hold weak references to `WebViewInspectorImpl`.
- **Preserving Host `WKUserScript`s**: Inspector console and network `WKUserScript`s carry unique marker comments; uninstall filters only inspector scripts so host app scripts are never lost.
- **Scroll Performance**: Window pan gestures are bound strictly to `WebViewInspectorHeaderView` and `WebViewInspectorMinimalView`; Console/Network/Storage use reusable `UITableView` cells, memoized filter arrays, and cached JSON parsing with 10 KB deferred expansion.
