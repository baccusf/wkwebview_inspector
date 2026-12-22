# Changelog

All notable changes to the WebView Inspector library will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [2.0.0] - 2026-12-22

### ✨ Major Features — Interactive Element Inspector, Live DOM Editing & Reactive Config

- **Interactive HTML Element Inspector (`Elements` 5th Tab + Pick Mode)**:
  - Added `WebViewInspectorTab.elements`, `WebViewInspectorElementInfo` (`BoxModel`, `NodeSummary`, `ElementDirection`), `WebViewInspectorElementService`, `WebViewInspectorElementsTabView`, `WebViewInspectorBoxModelView`, and `WebViewInspectorPickBannerView`.
  - Tap the header target button (`scope`) or `Pick Element` (or call `WebViewInspector.startElementPicker()`) to collapse the floating overlay into a non-blocking top `PickBanner`, touch/drag across the `WKWebView` for live Chrome DevTools-style Box Model highlights (Margin/Border/Padding/Content + `tag#id.class W × H` tooltip), and release to select while suppressing trailing clicks.
  - CSP-safe inline `element.style.*` overlay (zero `<style>` tag injection), recursive Open Shadow DOM hit-testing (`shadowRoot.elementFromPoint`), two-finger scroll/zoom pass-through while picking, parent/sibling/child DOM traversal, filterable Computed Styles, Attributes, `outerHTML` preview, CSS Selector / XPath copy, and automatic `window.$0` / `$1` Console integration (`Use $0 in Console`).
- **Mobile-Friendly Live DOM Editing**:
  - Non-destructive **Hide / Show** (`display: none !important` preserving original inline `display`), **Delete + 1-Level Undo** (Shadow DOM-safe via `Node.isConnected`), **Duplicate** (`cloneNode(true)` stripping duplicate `id`), inline **Edit Text** (with child-node replacement notice), **Attributes** add/edit/remove, **Inline CSS Styles** add/edit/remove, and **Insert Child HTML** (`<div>`, `<p>`, `<button>`, or custom snippets).
- **Reactive Runtime Config Updates**:
  - Added `WebViewInspectorConfig.copyWith(...)`, `configPublisher`, `WebViewInspector.updateConfig(_:)`, `WebViewInspector.setTheme(_:)`, and `WebViewInspector.setLocalizations(_:)` so mounted overlays, panels, sheets, and floating buttons update themes/localizations/log limits live without losing registered WebViews, logs, or selected DOM state.
- **8-Language Localization & Example Lab**:
  - Added Element Inspector & Live DOM Editing strings across all 8 language presets (`en`, `ko`, `ja`, `es`, `fr`, `de`, `zh`, `pt`).
  - Added **Element Inspector Lab** (with an Open Shadow DOM custom component) and live `setTheme` / `setLocalizations` switching to the Example app.

### 🧱 Architecture & Reliability Improvements

- Modularized `WebViewInspectorImpl` into domain-specific extensions (`+Console`, `+Network`, `+Element`) and extracted reusable UI primitives into `UI/Common/WebViewInspectorSharedViews.swift`.
- Hardened thread safety across `WebViewInspectorImpl` using `NSRecursiveLock` (`withStateLock`) while emitting Combine/Delegate notifications outside the lock.
- Removed redundant legacy `DispatchQueue.main.async` overlay refresh dispatches in favor of pure Combine subscriptions.
- Provided default implementations on `extension WebViewInspectorProtocol` for all v2.0.0 APIs so existing custom conformers and test mocks remain source-compatible.
- Automatically clears stale `selectedElement` state when a registered WebView navigates to a different page URL (ignoring in-page `#fragment` changes).

---

## [1.0.0] - 2026-12-22

### ✨ Major Features — Modern iOS WKWebView DevTools Suite

- **4-Tab DevTools Suite & Embeddable Panel**:
  - Modularized the legacy monolithic `WebViewInspectorView` into a 4-tab DevTools panel (`Console`, `Network`, `Storage`, `Info`) with live error badges.
  - Added `WebViewInspectorPanelView`, `WebViewInspectorPanelViewController` (with iOS 15+ `presentSheet(from:)` helper), and SwiftUI `WebViewInspectorPanel` (`UIViewRepresentable`) for standalone embedding.
- **DevTools Theme System & 8-Language Localization**:
  - Added `WebViewInspectorTheme` with `.dark` (default slate DevTools), `.light`, and iOS-native `.system` dynamic presets plus `copyWith(...)`.
  - Added `WebViewInspectorLocalizations` covering 8 languages (`en`, `ko`, `ja`, `es`, `fr`, `de`, `zh`, `pt`), BCP-47 resolution (`byLanguageCode`), and `.current` system locale detection.
- **Rich Console UX, Collapsible JSON Tree & Scroll Performance**:
  - Replaced single-`UITextView` log concatenation with reusable `UITableView` cells, level filter chips (`All`, `LOG`, `WARN`, `ERR`, `DBG`, `INFO`, `★ Saved`), real-time search, bookmarking, and one-tap copy feedback.
  - Added `WebViewInspectorJsonTreeView` and `WebViewInspectorJsonParser` with `NSCache`-backed positive/negative parse caching, `Tree`/`Raw` toggle, `path: value` copy, and deferred `Parse JSON` for payloads > 10 KB.
  - Restricted window drag gestures strictly to `WebViewInspectorHeaderView` and `WebViewInspectorMinimalView`, eliminating scroll contention inside tabs.
  - Added `addConsoleLogs(_:messages:)` batch ingestion API and cached static `DateFormatter`.
- **Opt-in & Start-Time Network Monitor (`fetch` / `XHR`)**:
  - Added `WebViewInspectorNetworkLog` (with POSIX `toCurlCommand()`), `WebViewInspectorNetworkService`, and `WebViewInspectorNetworkTabView`.
  - Supports **Start-Time Capture** independent of overlay visibility via:
    - `WebViewInspectorConfig(enableNetworkMonitoring: true)` / `initializeDevelopment(enableNetworkMonitoring: true)`
    - Per-WebView parameter `registerWebView(_:webView:url:enableNetworkMonitoring:)` / `webView.registerInspector(..., enableNetworkMonitoring: true)`
    - Pre-creation `WebViewInspector.prepare(_ configuration: WKWebViewConfiguration, webViewId:enableNetworkMonitoring:)` for 0ms capture of initial page-load requests.
  - Supports one-tap **Stop** (restoring original `fetch`/`XHR` and removing only inspector `WKUserScript`s while preserving host scripts and captured logs), **Resume**, and runtime **Auto-start** toggle.
- **Storage & Cookies Tab (with `WKHTTPCookieStore` `HttpOnly` Support)**:
  - Added `WebViewInspectorStorageService` and `WebViewInspectorStorageTabView` for searching, copying, adding, editing, deleting, and clearing `localStorage`, `sessionStorage`, and `Cookies` (combining native `WKHTTPCookieStore` for `HttpOnly`/`Secure` cookies with `document.cookie`), with inline JSON tree preview.
- **Navigation & Page Info Tab**:
  - Added `WebViewInspectorPageInfoService` and `WebViewInspectorInfoTabView` with Back/Forward/Reload controls, editable URL bar (`https://` auto-normalization), and copyable page/environment cards (`Title`, `URL`, `Ready State`, `Viewport/DPR`, `DOM Nodes`, `Load Time`, `User Agent`).
- **Zero-Wrapper `WKWebView` Extension & Entry Triggers**:
  - Added `WKWebView.registerInspector(id:url:observeURL:enableNetworkMonitoring:)` with weak `NSMapTable` tracking, auto-generated IDs (`webview_1`, ...), and optional parameter-controlled `WKWebView.url` KVO observation.
  - Added `UIView.addWebViewInspectorTapTrigger(tapCount:window:enabled:)` (default: 5 taps within 2s) and `WebViewInspector.showFloatingButton()` / `hideFloatingButton()` with edge snapping and combined console + network error badge.
- **Swift 6 Strict Concurrency (`Sendable`) Support**:
  - Added `Sendable` / `@unchecked Sendable` conformance across all public models, presets (`WebViewInspectorLocalizations`, `WebViewInspectorTheme`, `WebViewInspectorConfig`, `WebViewInspectorConsoleMessage`, `WebViewInspectorNetworkLog`, `WebViewInspectorStorageEntry`, `WebViewInspectorPageInfo`), protocol, and thread-safe registries with zero `-strict-concurrency=complete` warnings.
- **Reactive Combine Publishers**:
  - Exposed Combine `AnyPublisher` streams and `config` directly on `WebViewInspectorProtocol` while maintaining backward compatibility with `WebViewInspectorDelegate`.

### 🐛 Critical Bug Fixes

- Fixed `ConsoleMessageHandler` hardcoding `webViewId: "unknown"` for all WebView console logs.
- Fixed `WKScriptMessageHandler` duplicate registration crash and missing cleanup on `unregisterWebView`; added `console.debug` capture and circular-safe JS argument serialization.
- Changed `WebViewInspectorInstance.webView` to a `weak` reference to prevent `WKWebView` retain cycles.
- Replaced broken `atob()` Base64 decoding with UTF-8 safe `TextDecoder('utf-8')`, added multi-statement / object literal / top-level `return` / DOM / circular-object safe serialization in `WebViewInspectorScriptUtils`, and ensured `> script` input is always logged before `>> result`.
- Made all static `WebViewInspector` convenience APIs safe no-ops when uninitialized and added idempotent `dispose()`.
- Improved `WebViewInspectorOverlayWindow` to prefer `foregroundActive` `UIWindowScene` and avoid stealing host app focus until touched.

### ⚠️ Breaking / Platform Notes

- **Minimum iOS Deployment Target**: Updated from `iOS 13.0` to **`iOS 15.0`** (and `macOS 12.0` for SPM tests).
- **Custom `WebViewInspectorProtocol` Conformers**: Added Combine publishers, `config`, `isEnabled`, network monitoring methods, and `prepareConfiguration`. Standard `WebViewInspector` singleton callers remain source-compatible.

---

## [0.0.9] - 2025-10-09

### Added
- Multi-language README documentation (Korean, Japanese, English)
- Comprehensive project documentation with CLAUDE.md for AI-assisted development

### Changed
- Refactored WebView Inspector UI for improved maintainability
- Enhanced UI with improved minimal mode and better styling
- Improved component organization in WebViewInspectorView

### Fixed
- UI layout improvements for better user experience
- Enhanced readability with updated color scheme

## [0.0.8] - Previous Release

### Added
- Complete WebView Inspector Swift library implementation
- Real-time console monitoring (log, warn, error, info)
- JavaScript execution with result display
- Script history management with persistence
- Multi-WebView support with switching interface
- Draggable overlay interface with size modes
- Zero external dependencies (Pure Swift + WebKit)

[2.0.0]: https://github.com/baccusf/wkwebview_inspector/compare/1.0.0...2.0.0
[1.0.0]: https://github.com/baccusf/wkwebview_inspector/compare/0.0.9...1.0.0
[0.0.9]: https://github.com/baccusf/wkwebview_inspector/compare/v0.0.8...v0.0.9
[0.0.8]: https://github.com/baccusf/wkwebview_inspector/releases/tag/v0.0.8
